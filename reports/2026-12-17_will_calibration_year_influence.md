# Same-country 2017 rankings after dropping a calibration year

Linear weather led harmonics in all 16 empirical comparisons after omitting one target calibration year at a time. The ranking reversals from blind to fully calibrated transfer persisted in Okinawa and HHS Region 1. Both Region 1 models still scored lower than their blind versions for every omission. In Region 1 the weather model lost 17.41–47.35 log units, and harmonics lost 45.52–88.28. [Full calibration and blind scores](https://github.com/will-s-hart/rsv-seasonality/pull/448) · [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108)

| 2017 target | Blind | All 2013–2016 | Omit 2013 | Omit 2014 | Omit 2015 | Omit 2016 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | +274.40 | +334.59 | +337.27 | +324.54 | +310.64 | +359.74 |
| Okinawa | −109.59 | +141.26 | +112.79 | +137.30 | +158.14 | +159.11 |
| HHS Region 1 | −18.72 | +15.26 | +9.39 | +15.45 | +13.77 | +22.21 |
| HHS Region 5 | +88.15 | +58.28 | +71.33 | +51.65 | +53.36 | +62.25 |

Each gain is the sum of the paired log scores for linear weather minus harmonics. All variants score the same 52 complete native weeks in 2017 at a target. An omission removes every complete native training week that touches the named calendar year, including weeks spanning its endpoints. This leaves 154–155 calibration weeks per Japan target and 155–156 per US target. The daily trajectories, each role's dispersion and the retained weather reference stay fixed at the prior fold fit. Only each role’s multiplier is re-estimated. The multiplier scales expected NB2 reports in Japan and beta-binomial positive-to-background PCR odds in the US. [Candidate fit pairs](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [Calibration rule](https://github.com/will-s-hart/rsv-seasonality/pull/411)

| Target | Harmonic full | Harmonic range after omission | Linear full | Linear range after omission |
| --- | ---: | ---: | ---: | ---: |
| Hokkaido | 1.02136 | 0.91925–1.09801 | 0.24347 | 0.21943–0.26085 |
| Okinawa | 10.42183 | 9.43519–11.62314 | 19.46944 | 17.49225–21.92819 |
| HHS Region 1 | 0.42122 | 0.35612–0.52264 | 0.39051 | 0.33202–0.50593 |
| HHS Region 5 | 2.05921 | 1.82625–2.56362 | 2.40063 | 2.11529–2.70368 |

All 40 optimizations found interior multipliers within the log bounds `[-4, 4]`. The largest US objective bound gap was `8.98e-7` log units. All eight saved fits met the gradient criterion, with largest maximum absolute gradient `2.69e-7`. The all-years scores and multipliers reproduce #448 at its published precision. These overlapping calibration subsets measure sensitivity to one calendar year at a time using the same 2017 tuning year. The result informs M4’s calibrated-fold interpretation and stops at tuning.

## Reproduction

Use Julia 1.12.6 on repository commit `6e95e31`. Set `DEMOGRAPHY` and `WEATHER` to the pinned daily inputs and `TRAINING` and `TUNING` to the isolated all-location baseline exports for 2013–2016 and 2017. Their observation SHA-256 values are `5492a9dfd3a95920f1c30e285c700fe51eb44b30e9d5b6d6aa5638540ecabdae` and `582eff6c2df2f93f0093fad6c29592219becc75138f24b5763725aca6c3407e9`. Set `FITS` to the configured #432 fit root with `harmonic/` and `linear/` records in each `hold-*/` directory. Set `OUTPUT` to a new output directory. The command writes `scores.csv` and `run.toml`. The `omitted_year=0` rows reproduce the all-years comparison. Subtract the harmonics row from the linear row for each target and omission to obtain paired gains. [Producing code](https://github.com/will-s-hart/rsv-seasonality/tree/6e95e31518a4534535db093591b65af12aad0b23) · [Configured fits](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [Isolated exports](../notes/pilot/pilot-geographic-holdouts.md#observation-files-for-fitting-and-tuning)

<details>
<summary>Julia command</summary>

```sh
OPENBLAS_NUM_THREADS=1 julia --startup-file=no --threads=1 --project=environments/pilot-profile - \
    "$DEMOGRAPHY" "$TRAINING" "$TUNING" "$WEATHER" "$FITS" "$OUTPUT" <<'JULIA'
include(joinpath(pwd(), "scripts/pilot_blind_predictions.jl"))
include(joinpath(pwd(), "scripts/pilot_target_calibration.jl"))
const Cal = PilotTargetCalibration
BLAS.set_num_threads(1)

function target_observation(japan, row)
    count = parse(Int, row["count"])
    exposure = parse(Int, row["denominator"])
    return japan ? JapanObservation(count, SentinelSites(exposure, ReportingUnknown)) :
                   USObservation(PCR, count, ReportedTests(PCR, exposure))
end

function keep_week(row, omitted_year)
    omitted_year == 0 && return true
    start, stop = Date(row["week_start"]), Date(row["week_end"])
    return stop < Date(omitted_year, 1, 1) || start > Date(omitted_year, 12, 31)
end

function score_target(rows, target, donor, row, reference, fitdir, config_path, calibration)
    config = read_training_fit_configuration(config_path)
    (; fit_record, parameters) = read_pilot_tuning_fit(fitdir; expected_config=config)
    role = blind_fit_role(fit_record, Geo.retained_locations(target))
    @assert fit_record["run_configuration_sha256"] == config.sha256
    @assert fit_record["weather_sha256"] == Geo.REGIONAL_SHA
    @assert vec(reference.centre) ≈ fit_record["weather_mean"]
    @assert vec(reference.scale) ≈ fit_record["weather_sd"]
    model_row = only(training_fit_panel([row], fit_record["variant"]))
    exposure = [parse(Int, week["denominator"]) for week in rows]
    prediction = fixed_fit_predictions(model_row, parameters, fit_record;
                                       site_counts=exposure, fitted_location=donor)
    @assert population_balance_error(prediction.trajectory, model_row.demo) < 1e-10
    japan = Geo.is_japan(target)
    observations = [target_observation(japan, week) for week in rows]
    training = findall(week -> week["strict_period"] == "train", rows)
    tuning = findall(week -> week["strict_period"] == "tune", rows)
    @assert length(training) == (japan ? 207 : 208) && length(tuning) == 52
    if japan
        dispersion = parameters["japan_nb2_shape"]
        models = NB2.(prediction.means, dispersion)
        adjust = (model, logm) -> scale_observation(model, exp(logm))
    else
        dispersion = parameters["pcr_concentration"]
        models = BetaBinomialPositivity.(conditional_test_positivity.(prediction.means, exposure),
                                        dispersion)
        adjust = scale_beta_binomial_odds
    end
    bounds = Tuple(calibration["log_bounds"])
    atol = calibration["score_atol"]
    blind = total_loglikelihood(observations[tuning], models[tuning])
    comparisons = map((0, 2013, 2014, 2015, 2016)) do year
        kept = filter(i -> keep_week(rows[i], year), training)
        @assert year == 0 || 153 <= length(kept) <= 156
        fit = Cal.fit_multiplier(observations[kept], models[kept]; log_bounds=bounds, score_atol=atol)
        logm = fit.log_multiplier
        train_blind = total_loglikelihood(observations[kept], models[kept])
        @assert fit.log_likelihood >= train_blind
        gap = get(fit, :log_likelihood_upper_bound, fit.log_likelihood) - fit.log_likelihood
        @assert 0 <= gap <= atol
        adjusted = adjust.(models[tuning], logm)
        calibrated = total_loglikelihood(observations[tuning], adjusted)
        return (; target, donor, role, omitted_year=year, calibration_weeks=length(kept),
                tuning_weeks=length(tuning), dispersion, multiplier=exp(logm), log_multiplier=logm,
                at_bound=logm in bounds, train_blind, train_calibrated=fit.log_likelihood,
                calibration_bound_gap=gap, blind, calibrated)
    end
    pins = Dict(key => fit_record[key] for key in
                ("commit", "variant", "locations", "seed", "starts", "selected_fit", "start_diagnostics"))
    pins["configuration_sha256"] = config.sha256
    pins["run_sha256"] = digest(joinpath(fitdir, "run.toml"))
    pins["parameters_sha256"] = digest(joinpath(fitdir, "parameters.toml"))
    return (; role, comparisons, pins)
end

demography, training_csv, tuning_csv, weather_csv, fits, output = ARGS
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
    rows = filter(week -> week["location_id"] == target, obs.rows)
    weeks = [parse(Int, week["first_model_day"]):parse(Int, week["last_model_day"]) for week in rows]
    days = Geo.opening(target):Day(1):Date(last(rows)["week_end"])
    @assert last(days) <= last(TUNING_PERIOD)
    reference = Geo.weather_reference(weather, retained)
    row = pilot_predictor_row(target, days, weeks, weather, reference, 0, demography)
    @assert row.demography_sha256 == inventory["pilot_demography"]["sha256"][target]
    calibration_path = joinpath(ROOT, "configs", "frozen", "calibration-$name.toml")
    calibration = TOML.parsefile(calibration_path)
    @assert calibration["target"] == target && calibration["screen"] == "baseline"
    results = map(("harmonic", "linear")) do model
        fitdir = joinpath(fits, "hold-$name", model)
        config_path = joinpath(ROOT, "configs", "frozen", "$model-hold-$name.toml")
        score_target(rows, target, donor, row, reference, fitdir, config_path, calibration)
    end
    @assert map(result -> result.role, results) == ("baseline", "comparison")
    return (; target, donor, results, calibration, demography_pin=row.demography_sha256,
            calibration_pin=digest(calibration_path))
end

mkpath(output)
tables = [entry for record in records for result in record.results for entry in result.comparisons]
scores = joinpath(output, "scores.csv")
open(scores, "w") do io
    csv(io, keys(first(tables))...)
    foreach(entry -> csv(io, values(entry)...), tables)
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
    "omitted_year_rule" => "Drop each complete native training week touching the omitted calendar year.",
    "scores_sha256" => digest(scores),
    "folds" => [Dict("target" => record.target, "donor" => record.donor,
                     "demography_sha256" => record.demography_pin,
                     "calibration_configuration" => record.calibration,
                     "calibration_configuration_sha256" => record.calibration_pin,
                     "roles" => [Dict("role" => result.role, "fit" => result.pins,
                                      "scores" => [Dict(pairs(entry)) for entry in result.comparisons])
                                 for result in record.results]) for record in records],
)
open(io -> TOML.print(io, run; sorted=true), joinpath(output, "run.toml"), "w")
JULIA
```

</details>

The aggregate score rows have SHA-256 `53f126b62e9c6eebe76a3f33343b7d2988343a8e20a168212561506419309c3c`.
