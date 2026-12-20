# Same-country reporting calibration on 2017 targets

One reporting multiplier fitted on complete target 2013–2016 weeks reversed the empirical 2017 ranking in Okinawa and HHS Region 1. The fixed linear-weather fit led in all four targets after calibration. Both absolute scores fell in Region 1, where harmonics lost more. This measures the effect of the proposed calibration on the four same-country renewal comparisons for M4. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Candidate fit pairs](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [Approved calibration rule](https://github.com/will-s-hart/rsv-seasonality/pull/411)

| 2017 target | Same-country donor | Linear minus harmonics, blind | Linear minus harmonics, calibrated |
| --- | --- | ---: | ---: |
| Hokkaido | Okinawa | +274.40 | +334.59 |
| Okinawa | Hokkaido | −109.59 | +141.26 |
| HHS Region 1 | HHS Region 5 | −18.72 | +15.26 |
| HHS Region 5 | HHS Region 1 | +88.15 | +58.28 |

Each target contributes 52 common complete 2017 weeks. Calibration uses 207 complete weeks per Japan prefecture and 208 per US region. The target uses its own weather, demography, native calendar and reported exposure. The donor supplies the dynamics, opening state, reporting scale and fitted dispersion. Weather scaling uses each fold’s three retained locations. Calibration changes expected NB2 reports for Japan and beta-binomial positive-to-background PCR odds for the US. All eight donor fits meet the `1e-4` gradient criterion.

| 2017 target | Fit | Multiplier | Log multiplier | Blind score | Calibrated score | Change |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | Harmonics | 1.02136 | +0.02113 | −680.59 | −685.72 | −5.13 |
| Hokkaido | Linear | 0.24347 | −1.41276 | −406.19 | −351.13 | +55.05 |
| Okinawa | Harmonics | 10.42183 | +2.34390 | −2587.75 | −625.64 | +1962.11 |
| Okinawa | Linear | 19.46944 | +2.96885 | −2697.34 | −484.37 | +2212.96 |
| HHS Region 1 | Harmonics | 0.42122 | −0.86459 | −172.84 | −241.84 | −69.00 |
| HHS Region 1 | Linear | 0.39051 | −0.94031 | −191.56 | −226.58 | −35.01 |
| HHS Region 5 | Harmonics | 2.05921 | +0.72232 | −425.71 | −330.30 | +95.41 |
| HHS Region 5 | Linear | 2.40063 | +0.87573 | −337.56 | −272.02 | +65.55 |

All eight multipliers were interior to the log bounds `[-4, 4]`. Each Japan fit had an interior NB2 score root. For the four US fits, the largest gap to the beta-binomial training log-likelihood upper bound was `8.99e-7` log units. Each multiplier corrects its role’s predicted observation scale under the fixed donor dynamics and dispersion. The result stops at the single 2017 tuning year.

## Reproduce the comparison

Run from `3a87bf0` with Julia 1.12.6. Set `DEMOGRAPHY` and `WEATHER` to the pinned daily inputs. Set `TRAINING` and `TUNING` to the separate baseline exports for `--target none` from the pilot observation exporter. The staged training and tuning CSV SHA-256 values were `5492a9dfd3a95920f1c30e285c700fe51eb44b30e9d5b6d6aa5638540ecabdae` and `582eff6c2df2f93f0093fad6c29592219becc75138f24b5763725aca6c3407e9`. Set `FITS` to the #432 output containing the `harmonic/` and `linear/` records within each `hold-*/` directory. Set `OUTPUT` to a new directory. The command writes `scores.csv` and a `run.toml` with the calibration and training settings, selected and per-start fit diagnostics, input and fit digests and score totals. [Producing commit](https://github.com/will-s-hart/rsv-seasonality/tree/3a87bf0d8ae8b3ed62ff678be2222985c7adb06c) · [Configured fit recipe](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [Isolated observation exports](../notes/pilot/pilot-geographic-holdouts.md#observation-files-for-fitting-and-tuning)

<details>
<summary>Julia command</summary>

```sh
OPENBLAS_NUM_THREADS=1 julia --startup-file=no --threads=1 --project=environments/pilot-profile - \
    "$DEMOGRAPHY" "$TRAINING" "$TUNING" "$WEATHER" "$FITS" "$OUTPUT" <<'JULIA'
include(joinpath(pwd(), "scripts/pilot_blind_predictions.jl"))
include(joinpath(pwd(), "scripts/pilot_target_calibration.jl"))
const Cal = PilotTargetCalibration
BLAS.set_num_threads(1)

function target_observation(id, row)
    count = parse(Int, row["count"])
    exposure = parse(Int, row["denominator"])
    return Geo.is_japan(id) ? JapanObservation(count, SentinelSites(exposure, ReportingUnknown)) :
                              USObservation(PCR, count, ReportedTests(PCR, exposure))
end

function score_target(rows, target, donor, predictor, fitdir, config_path, calibration)
    configuration = read_training_fit_configuration(config_path)
    (; fit_record, parameters) = read_pilot_tuning_fit(fitdir; expected_config=configuration)
    role = blind_fit_role(fit_record, Geo.retained_locations(target))
    @assert fit_record["run_configuration_sha256"] == configuration.sha256
    @assert fit_record["weather_sha256"] == Geo.REGIONAL_SHA
    reference = predictor.reference
    @assert vec(reference.centre) ≈ fit_record["weather_mean"] && vec(reference.scale) ≈ fit_record["weather_sd"]
    @assert fit_record["history_max"] == HISTORY_MAX
    model_row = only(training_fit_panel([predictor.row], fit_record["variant"]))
    exposure = [parse(Int, row["denominator"]) for row in rows]
    prediction = fixed_fit_predictions(model_row, parameters, fit_record;
                                       site_counts=exposure, fitted_location=donor)
    @assert population_balance_error(prediction.trajectory, model_row.demo) < 1e-10
    observations = [target_observation(target, row) for row in rows]
    training = findall(row -> row["strict_period"] == "train", rows)
    tuning = findall(row -> row["strict_period"] == "tune", rows)
    @assert length(training) == (Geo.is_japan(target) ? 207 : 208) && length(tuning) == 52
    if Geo.is_japan(target)
        dispersion = parameters["japan_nb2_shape"]
        models = NB2.(prediction.means, dispersion)
        adjusted_model = (model, logm) -> scale_observation(model, exp(logm))
    else
        dispersion = parameters["pcr_concentration"]
        probabilities = conditional_test_positivity.(prediction.means, exposure)
        models = BetaBinomialPositivity.(probabilities, dispersion)
        adjusted_model = scale_beta_binomial_odds
    end
    bounds = Tuple(calibration["log_bounds"])
    tolerance = calibration["score_atol"]
    fit = Cal.fit_multiplier(observations[training], models[training]; log_bounds=bounds, score_atol=tolerance)
    logm = fit.log_multiplier
    adjusted = adjusted_model.(models, logm)
    train_blind = total_loglikelihood(observations[training], models[training])
    train_calibrated = total_loglikelihood(observations[training], adjusted[training])
    @assert train_calibrated >= train_blind
    @assert isapprox(train_calibrated, fit.log_likelihood; atol=tolerance, rtol=0)
    @assert (!hasproperty(fit, :log_likelihood_upper_bound) ||
             0 <= fit.log_likelihood_upper_bound - fit.log_likelihood <= tolerance)
    at_bound = logm in bounds
    @assert !Geo.is_japan(target) || !at_bound
    blind = total_loglikelihood(observations[tuning], models[tuning])
    calibrated = total_loglikelihood(observations[tuning], adjusted[tuning])
    table = (; target, donor, role, training_weeks=length(training), tuning_weeks=length(tuning),
             dispersion, log_multiplier=logm, multiplier=exp(logm), at_bound,
             train_blind, train_calibrated, blind, calibrated, change=calibrated-blind)
    fit_pins = Dict(key => fit_record[key] for key in
        ("commit", "variant", "locations", "seed", "starts", "selected_fit", "start_diagnostics"))
    fit_pins["run_sha256"] = digest(joinpath(fitdir, "run.toml"))
    fit_pins["parameters_sha256"] = digest(joinpath(fitdir, "parameters.toml"))
    fit_pins["configuration_sha256"] = configuration.sha256
    return (; table, fit_pins, calibration_fit=fit)
end

demography, training_csv, tuning_csv, weather_csv, saved_fits, output = ARGS
@assert !ispath(output)
started = now(UTC)
obs = fit_observations(RetainedObservationFiles(demography, training_csv, tuning_csv), "baseline", IDS;
                       tuning=true)
weather = Geo.read_weather(weather_csv)
inventory = TOML.parsefile(joinpath(ROOT, "data", "analysis-inputs.toml"))
folds = (("JP-01", "hokkaido"), ("JP-47", "okinawa"), ("hhs1", "hhs1"), ("hhs5", "hhs5"))
records = map(folds) do (target, name)
    retained = Geo.retained_locations(target)
    donor = only(filter(id -> Geo.is_japan(id) == Geo.is_japan(target), retained))
    rows = filter(row -> row["location_id"] == target, obs.rows)
    weeks = [parse(Int, row["first_model_day"]):parse(Int, row["last_model_day"]) for row in rows]
    days = Geo.opening(target):Day(1):Date(last(rows)["week_end"])
    @assert last(days) <= last(TUNING_PERIOD)
    reference = Geo.weather_reference(weather, retained)
    row = pilot_predictor_row(target, days, weeks, weather, reference, 0, demography)
    @assert row.demography_sha256 == inventory["pilot_demography"]["sha256"][target]
    calibration_file = joinpath(ROOT, "configs", "frozen", "calibration-$name.toml")
    calibration = TOML.parsefile(calibration_file)
    @assert calibration["target"] == target && calibration["screen"] == "baseline"
    scores = map(("harmonic", "linear")) do model
        fitdir = joinpath(saved_fits, "hold-$name", model)
        config_path = joinpath(ROOT, "configs", "frozen", "$model-hold-$name.toml")
        score_target(rows, target, donor, (; row, reference), fitdir, config_path, calibration)
    end
    @assert [score.table.role for score in scores] == ["baseline", "comparison"]
    return (; scores, target, donor, demography_sha256=row.demography_sha256, calibration,
            calibration_sha256=digest(calibration_file))
end

mkpath(output)
tables = [score.table for record in records for score in record.scores]
open(joinpath(output, "scores.csv"), "w") do io
    csv(io, keys(first(tables))...)
    for row in tables
        csv(io, values(row)...)
    end
end
run = Dict(
    "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
    "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
    "julia" => string(VERSION), "blas_threads" => BLAS.get_num_threads(), "synthetic" => false,
    "environment_sha256" => digest(joinpath(ROOT, "environments", "pilot-profile", "Manifest.toml")),
    "weather_sha256" => Geo.REGIONAL_SHA, obs.digests...,
    "started_at_utc" => started, "finished_at_utc" => now(UTC), "screen" => "baseline",
    "training_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
    "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
    "scores_sha256" => digest(joinpath(output, "scores.csv")),
    "folds" => [Dict("target" => record.target, "donor" => record.donor,
                     "demography_sha256" => record.demography_sha256,
                     "calibration_configuration" => record.calibration,
                     "calibration_configuration_sha256" => record.calibration_sha256,
                     "roles" => [Dict("scores" => Dict(pairs(score.table)), "fit" => score.fit_pins,
                                      "calibration_fit" => Dict(pairs(score.calibration_fit)))
                                 for score in record.scores]) for record in records],
)
open(io -> TOML.print(io, run; sorted=true), joinpath(output, "run.toml"), "w")
JULIA
```

</details>

The paired score rows have SHA-256 `7a9cca04472481c1cd1b067e8a4df54959a17fab55b8ed38215cf592d4c3403e`.

Run: 2026-12-17 16:00
