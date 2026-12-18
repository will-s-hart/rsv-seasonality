# Same-country calibration under shared reporting dispersion

Empirical. Both shared NB2 shapes remove Okinawa's 2017 reversal from harmonics to linear weather. HHS Region 1 reverses only at the shared linear concentration, where the calibrated linear advantage falls from 15.26 to 0.21 log units. This sensitivity informs the score and calibration items in the M4 freeze proposal. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Original geographic comparison](2026-12-17_will_same_country_calibration_tuning.md) · [Temporal dispersion comparison](https://github.com/will-s-hart/rsv-seasonality/pull/451)

| 2017 target | Dispersion rule | Blind harmonics | Blind linear | Blind gain | Calibrated harmonics | Calibrated linear | Calibrated gain |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Okinawa | Each fit's own shape | −2,587.75 | −2,697.34 | −109.59 | −625.64 | −484.37 | +141.26 |
| Okinawa | Both use harmonic shape | −2,587.75 | −3,314.03 | −726.29 | −625.64 | −650.21 | −24.58 |
| Okinawa | Both use linear shape | −2,045.17 | −2,697.34 | −652.17 | −470.21 | −484.37 | −14.16 |
| HHS Region 1 | Each fit's own concentration | −172.84 | −191.56 | −18.72 | −241.84 | −226.58 | +15.26 |
| HHS Region 1 | Both use harmonic concentration | −172.84 | −199.20 | −26.36 | −241.84 | −244.24 | −2.40 |
| HHS Region 1 | Both use linear concentration | −172.40 | −191.56 | −19.17 | −226.79 | −226.58 | +0.21 |

Each gain is linear minus harmonics, summed over the same 52 complete 2017 target weeks within a location. The original gains reproduced to published precision. In Okinawa, calibration improved both scores under either common shape, with harmonics still ahead. In Region 1, calibration lowered both scores under either common concentration, preserving a small linear advantage only at concentration 91.67.

The saved Hokkaido and HHS Region 5 donor fits provide the original blind expected reports and PCR probabilities, respectively. Those forecasts, target exposure, weather reference, and native-week keys stay fixed across all three dispersion rules. The change applies to the observation law on both the 2013–2016 calibration weeks and the 2017 scoring weeks. Each model refits one reporting multiplier on the same 207 Okinawa or 208 Region 1 calibration weeks. [Saved fits](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [Calibration rule](https://github.com/will-s-hart/rsv-seasonality/pull/411)

| 2017 target | Dispersion rule | Harmonic dispersion | Linear dispersion | Harmonic multiplier | Linear multiplier |
| --- | --- | ---: | ---: | ---: | ---: |
| Okinawa | Each fit's own shape | 7.82488 | 4.66377 | 10.42183 | 19.46944 |
| Okinawa | Both use harmonic shape | 7.82488 | 7.82488 | 10.42183 | 18.49300 |
| Okinawa | Both use linear shape | 4.66377 | 4.66377 | 10.87924 | 19.46944 |
| HHS Region 1 | Each fit's own concentration | 134.61088 | 91.67035 | 0.42122 | 0.39051 |
| HHS Region 1 | Both use harmonic concentration | 134.61088 | 134.61088 | 0.42122 | 0.39409 |
| HHS Region 1 | Both use linear concentration | 91.67035 | 91.67035 | 0.42070 | 0.39051 |

Every multiplier satisfies the approved bounds. The six Japan adjustments have interior roots. The six US adjustments are also interior, with a maximum gap of `5.88e-7` log units to the certified training likelihood upper bound. Reaggregating the weekly masses reproduced all 24 score totals on identical dates in each target. The result concerns two donor-fitted dispersion choices, two target folds, and one tuning year. It measures scoring and calibration sensitivity with the saved forecast trajectories fixed. Choosing a shared observation law for a new training fit would be a separate experiment.

## Reproduction

Use Julia 1.12.6 in the pinned profile environment from the repository root. Set `DEMOGRAPHY` and `WEATHER` to the pinned daily inputs, `TRAINING` and `TUNING` to the separate all-location baseline exports, and `FITS` to the configured output with the `hold-okinawa` and `hold-hhs1` fit pairs. Set `OUTPUT` to a new directory whose parent exists. [Original input and fit conventions](2026-12-17_will_same_country_calibration_tuning.md#reproduce-the-comparison)

<details>
<summary>Reproduction command</summary>

```sh
OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02 \
  julia --startup-file=no --threads=1 --project=environments/pilot-profile - \
  "$DEMOGRAPHY" "$TRAINING" "$TUNING" "$WEATHER" "$FITS" "$OUTPUT" <<'JULIA'
include(joinpath(pwd(), "scripts", "pilot_blind_predictions.jl"))
include(joinpath(pwd(), "scripts", "pilot_target_calibration.jl"))
const Cal = PilotTargetCalibration
const MODELS = ("harmonic", "linear")
BLAS.set_num_threads(1)

function fixed_target_forecast(target, donor, model, name, predictor, exposure, fits)
    fitdir = joinpath(fits, "hold-$name", model)
    config_path = joinpath(ROOT, "configs", "frozen", "$model-hold-$name.toml")
    config = read_training_fit_configuration(config_path)
    (; fit_record, parameters) = read_pilot_tuning_fit(fitdir; expected_config=config)
    role = blind_fit_role(fit_record, Geo.retained_locations(target))
    @assert role == (model == "harmonic" ? "baseline" : "comparison")
    @assert fit_record["run_configuration_sha256"] == config.sha256
    @assert fit_record["weather_sha256"] == Geo.REGIONAL_SHA
    @assert vec(predictor.reference.centre) ≈ fit_record["weather_mean"]
    @assert vec(predictor.reference.scale) ≈ fit_record["weather_sd"]
    @assert fit_record["history_max"] == HISTORY_MAX
    model_row = only(training_fit_panel([predictor.row], fit_record["variant"]))
    prediction = fixed_fit_predictions(model_row, parameters, fit_record;
                                       site_counts=exposure, fitted_location=donor)
    @assert population_balance_error(prediction.trajectory, model_row.demo) < 1e-10
    if Geo.is_japan(target)
        forecast = prediction.means
        dispersion = parameters["japan_nb2_shape"]
    else
        forecast = conditional_test_positivity.(prediction.means, exposure)
        dispersion = parameters["pcr_concentration"]
    end
    pins = Dict(key => fit_record[key] for key in
        ("commit", "variant", "locations", "seed", "starts", "selected_fit", "start_diagnostics"))
    pins["run_sha256"] = digest(joinpath(fitdir, "run.toml"))
    pins["parameters_sha256"] = digest(joinpath(fitdir, "parameters.toml"))
    return (; forecast, dispersion, pins)
end

function score_at_dispersion(target, observations, train, tune, forecast, dispersion, calibration)
    if Geo.is_japan(target)
        laws = NB2.(forecast, dispersion)
        adjust = (law, logm) -> scale_observation(law, exp(logm))
    else
        laws = BetaBinomialPositivity.(forecast, dispersion)
        adjust = scale_beta_binomial_odds
    end
    bounds = Tuple(calibration["log_bounds"])
    tolerance = calibration["score_atol"]
    blind = observation_loglikelihood.(observations[tune], laws[tune])
    train_blind = total_loglikelihood(observations[train], laws[train])
    fit = try
        Cal.fit_multiplier(observations[train], laws[train]; log_bounds=bounds, score_atol=tolerance)
    catch error
        Geo.is_japan(target) && error isa ArgumentError &&
            error.msg == "the calibration score root lies outside the open log-scale bounds" || rethrow()
        nothing
    end
    if fit === nothing
        diagnostics = Dict("available" => false, "reason" => "NB2 calibration root outside open log bounds")
        return (; dispersion, blind, adjusted=fill("", length(tune)), logm="", multiplier="",
                train_blind, train_adjusted="", diagnostics)
    end
    logm = fit.log_multiplier
    adjusted_laws = adjust.(laws, logm)
    train_adjusted = total_loglikelihood(observations[train], adjusted_laws[train])
    @assert train_adjusted >= train_blind
    @assert isapprox(train_adjusted, fit.log_likelihood; atol=tolerance, rtol=0)
    @assert !Geo.is_japan(target) || !(logm in bounds)
    @assert !hasproperty(fit, :log_likelihood_upper_bound) ||
            0 <= fit.log_likelihood_upper_bound - fit.log_likelihood <= tolerance
    adjusted = observation_loglikelihood.(observations[tune], adjusted_laws[tune])
    diagnostics = merge(Dict{String,Any}("available" => true, "at_bound" => logm in bounds),
                        Dict(string(k) => v for (k, v) in pairs(fit)))
    return (; dispersion, blind, adjusted, logm, multiplier=exp(logm), train_blind,
            train_adjusted, diagnostics)
end

function target_rows(target, name, input, weather, demography, fits)
    retained = Geo.retained_locations(target)
    donor = only(filter(id -> Geo.is_japan(id) == Geo.is_japan(target), retained))
    rows = filter(row -> row["location_id"] == target, input.rows)
    weeks = [parse(Int, row["first_model_day"]):parse(Int, row["last_model_day"]) for row in rows]
    days = Geo.opening(target):Day(1):Date(last(rows)["week_end"])
    reference = Geo.weather_reference(weather, retained)
    row = pilot_predictor_row(target, days, weeks, weather, reference, 0, demography)
    exposure = [parse(Int, row["denominator"]) for row in rows]
    count = [parse(Int, row["count"]) for row in rows]
    observations = if Geo.is_japan(target)
        [JapanObservation(c, SentinelSites(n, ReportingUnknown)) for (c, n) in zip(count, exposure)]
    else
        [USObservation(PCR, c, ReportedTests(PCR, n)) for (c, n) in zip(count, exposure)]
    end
    train = findall(r -> r["strict_period"] == "train", rows)
    tune = findall(r -> r["strict_period"] == "tune", rows)
    @assert length(train) == (Geo.is_japan(target) ? 207 : 208) && length(tune) == 52
    config_path = joinpath(ROOT, "configs", "frozen", "calibration-$name.toml")
    calibration = TOML.parsefile(config_path)
    @assert calibration["target"] == target && calibration["screen"] == "baseline"
    forecasts = [fixed_target_forecast(target, donor, model, name, (; row, reference), exposure, fits)
                 for model in MODELS]
    fitted_dispersions = [forecast.dispersion for forecast in forecasts]
    scenarios = (("own", fitted_dispersions), ("shared_harmonic", fill(first(fitted_dispersions), 2)),
                 ("shared_linear", fill(last(fitted_dispersions), 2)))
    scores = map(scenarios) do (scenario, dispersions)
        roles = [score_at_dispersion(target, observations, train, tune, fit.forecast, dispersion, calibration)
                 for (fit, dispersion) in zip(forecasts, dispersions)]
        available = all(role -> role.diagnostics["available"], roles)
        records = map(zip(MODELS, roles)) do (model, role)
            score = (; target, donor, scenario, model, train_weeks=length(train), score_weeks=length(tune),
                     role.dispersion, role.logm, role.multiplier, role.train_blind, role.train_adjusted,
                     blind=sum(role.blind), calibrated=role.diagnostics["available"] ? sum(role.adjusted) : "",
                     at_bound=get(role.diagnostics, "at_bound", ""), calibrated_pair_available=available)
            return (; score, role.blind, role.adjusted, role.diagnostics)
        end
        return records
    end
    published = Geo.is_japan(target) ? (-109.59, 141.26) : (-18.72, 15.26)
    harmonic, linear = first(scores)
    @assert (round(linear.score.blind - harmonic.score.blind; digits=2),
             round(linear.score.calibrated - harmonic.score.calibrated; digits=2)) == published
    return (; target, donor, weeks=rows[tune], scores, row.demography_sha256,
            calibration, calibration_sha256=digest(config_path), fit_pins=[f.pins for f in forecasts])
end

demography, training, tuning, weather_path, fits, output = ARGS
@assert !ispath(output) && HISTORY_MAX == 0.02
started = now(UTC)
input = fit_observations(RetainedObservationFiles(demography, training, tuning), "baseline", IDS; tuning=true)
weather = Geo.read_weather(weather_path)
results = [target_rows(target, name, input, weather, demography, fits)
           for (target, name) in (("JP-47", "okinawa"), ("hhs1", "hhs1"))]
mkdir(output)
open(joinpath(output, "scores.csv"), "w") do io
    csv(io, keys(first(first(first(results).scores)).score)...)
    for target in results, scenario in target.scores, row in scenario
        csv(io, values(row.score)...)
    end
end
open(joinpath(output, "weeks.csv"), "w") do io
    csv(io, "target", "scenario", "model", "week_start", "week_end", "blind", "calibrated")
    for target in results, scenario in target.scores, row in scenario,
        (week, blind, calibrated) in zip(target.weeks, row.blind, row.adjusted)
        csv(io, target.target, row.score.scenario, row.score.model,
            week["week_start"], week["week_end"], blind, calibrated)
    end
end
record = Dict(
    "commit" => readchomp(`git rev-parse HEAD`), "julia" => string(VERSION),
    "started_at_utc" => started, "finished_at_utc" => now(UTC), "synthetic" => false,
    "environment_sha256" => digest("environments/pilot-profile/Manifest.toml"),
    "weather_sha256" => Geo.REGIONAL_SHA, input.digests..., "screen" => "baseline",
    "calibration_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
    "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
    "scores_sha256" => digest(joinpath(output, "scores.csv")),
    "weekly_scores_sha256" => digest(joinpath(output, "weeks.csv")),
    "targets" => [Dict("target" => target.target, "donor" => target.donor,
                       "demography_sha256" => target.demography_sha256,
                       "calibration" => target.calibration, "calibration_sha256" => target.calibration_sha256,
                       "fits" => target.fit_pins,
                       "scenarios" => [Dict("score" => Dict(pairs(row.score)), "calibration_fit" => row.diagnostics)
                                       for scenario in target.scores for row in scenario])
                  for target in results],
)
open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
JULIA
```

</details>

The command writes `scores.csv`, `weeks.csv` and `run.toml` with the fit, input and score digests and calibration diagnostics.

Run: 2026-12-18 01:00
