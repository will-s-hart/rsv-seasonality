# Same-country 2017 transfer with measured and seasonal target weather

Empirical. A repeating target weather profile preserved the 2017 linear-weather lead over harmonics in both Hokkaido and HHS Region 5, blind and after reporting calibration. Measured 2017 weather added about 26 log units in Region 5 in each mode. In Hokkaido it lowered the blind score by 0.17 and raised the calibrated score by 1.21. This informs the interpretation of blind and calibrated transfer in the first M4 checklist item, the freeze proposal. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411) · [Measured-weather comparison](2026-12-17_will_same_country_calibration_tuning.md)

| Target | Mode | Weeks | Harmonics | Linear, measured weather | Linear, repeated profile | Measured minus profile | Profile minus harmonics | Measured minus harmonics |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | Blind | 52 | −680.59 | −406.19 | −406.02 | −0.17 | +274.57 | +274.40 |
| Hokkaido | Calibrated | 52 | −685.72 | −351.13 | −352.35 | +1.21 | +333.38 | +334.59 |
| HHS Region 5 | Blind | 52 | −425.71 | −337.56 | −363.53 | +25.96 | +62.19 | +88.15 |
| HHS Region 5 | Calibrated | 52 | −330.30 | −272.02 | −298.66 | +26.64 | +31.64 | +58.28 |

Each target receives its same-country donor’s parameters from the configured retained-location fits. Within the saved linear fit, the profile replaces only the target’s daily temperature and specific humidity from 1 January 2017 with the unsmoothed means of the four 2013–2016 values at the same month and day. Both linear forecasts use measured weather from the native model opening through 31 December 2016, zero weather lag and the original scaling across the three retained locations. Each fit uses its own training-estimated dispersion, with NB2 and sentinel-site offsets in Japan and beta-binomial PCR counts given reported tests in the US. Calibrated forecasts use one reporting multiplier per fit, estimated on 207 complete target training weeks in Hokkaido and 208 in Region 5, with the frozen calibration bounds and tolerance. The two linear forecasts share that multiplier. [Configured fits and digests](https://github.com/will-s-hart/rsv-seasonality/pull/437) · [Calendar-day substitution](2026-12-18_will_temporal_weather_anomalies.md)

The measured-minus-profile comparison isolates the weather replacement within the linear fit. The profile-minus-harmonics comparison is between full predictive distributions, including their respective renewal, reporting and dispersion parameters. In Region 5, the profile retained about 71% of the measured-weather lead blind and 54% after calibration. These retrospective scores cover one tuning year and the two targets where the original linear leads were positive in both modes.

## Reproduction

Run from the repository root at `6186ef2` with Julia 1.12.7 and the pinned pilot-profile environment. Set `DEMOGRAPHY_DIR` and `REGIONAL_WEATHER` to the staged daily inputs, and `OBSERVATION_EXPORTS` to the directory containing the isolated baseline CSVs. Use `temporal/training.csv` and `temporal/tuning.csv` for the target weeks, plus `hold-hokkaido/training.csv` and `hold-hhs5/training.csv` for the retained-fit records. Set `SAVED_FITS` to the directory containing the #437 `hold-hokkaido/` and `hold-hhs5/` pairs. Set `RSV_JULIA` to Julia 1.12.7, `REPLAY` to a scratch file and `OUTPUT` to a new scratch directory. [Isolated observation exports](../notes/pilot/pilot-geographic-holdouts.md#observation-files-for-fitting-and-tuning) · [Configured fit recipe](https://github.com/will-s-hart/rsv-seasonality/pull/432)

The recipe checks the exact regional weather and candidate fit digests, verifies the matched native weeks, and asserts identical linear infection histories, renewal states and training means before the switch. The measured-weather and harmonic arms reproduced all eight #448 score totals and all four published leads to two decimal places. Outcome input ends with the 2017 tuning export. The recipe writes `scores.csv` (SHA-256 `c49c0c6e4f4b79146d88c8eed7de28204c6e89e0a77d85231511cfbd4cc88931`) and `run.toml` with input digests, fit configurations and diagnostics, scaling, calibration and dispersion.

<details>
<summary>Julia command</summary>

```sh
cat > "$REPLAY" <<'JULIA'
include(joinpath(pwd(), "scripts", "pilot_blind_predictions.jl"))
include(joinpath(pwd(), "scripts", "pilot_target_calibration.jl"))
BLAS.set_num_threads(1)

demography, observation_exports, weather_path, saved_fits, output = ARGS
@assert !ispath(output)
started = now(UTC)
weather = Geo.read_weather(weather_path; expected_sha256=Geo.REGIONAL_SHA)
manifest_sha = digest(joinpath(ROOT, "environments", "pilot-profile", "Manifest.toml"))
demography_pins = TOML.parsefile(joinpath(ROOT, "data", "analysis-inputs.toml"))["pilot_demography"]["sha256"]
config_dir = joinpath(ROOT, "configs", "frozen")
inputs = fit_observations(RetainedObservationFiles(demography,
                         joinpath(observation_exports, "temporal", "training.csv"),
                         joinpath(observation_exports, "temporal", "tuning.csv")), "baseline", IDS; tuning=true)
@assert inputs.digests["training_observations_sha256"] == "5492a9dfd3a95920f1c30e285c700fe51eb44b30e9d5b6d6aa5638540ecabdae"
@assert inputs.digests["tuning_observations_sha256"] == "582eff6c2df2f93f0093fad6c29592219becc75138f24b5763725aca6c3407e9"

function profile_weather(weather, target, tuning_days)
    series = weather[target]
    profile = copy(series)
    for d in tuning_days
        matching = [Date(y, month(d), day(d)) for y in year(first(Geo.REFERENCE)):year(last(Geo.REFERENCE))]
        @assert length(matching) == 4 && all(in(Geo.REFERENCE), matching)
        profile[d] = ntuple(k -> mean(series[match][k] for match in matching), 2)
    end
    return merge(weather, Dict(target => profile))
end

function pre_tuning_state(prediction, switch)
    trajectory = prediction.trajectory
    pools = (trajectory.susceptible, trajectory.infected, trajectory.recovered)
    return (prediction.daily[1:switch-1],
            trajectory.infection_history[1:trajectory.prehistory_days+switch-1],
            map(pool -> pool[1:switch], pools))
end

function target_observations(target, rows, exposure)
    counts = [parse(Int, row["count"]) for row in rows]
    if Geo.is_japan(target)
        sites = SentinelSites.(exposure, Ref(ReportingUnknown))
        return JapanObservation.(counts, sites)
    end
    return USObservation.(Ref(PCR), counts, ReportedTests.(Ref(PCR), exposure))
end

function score_fit(model, pins, fold, retained, donor, reference, predictors,
                   training_digests, design, calibration)
    config = read_training_fit_configuration(joinpath(config_dir, "$model-$fold.toml"))
    directory = joinpath(saved_fits, fold, model)
    record = TOML.parse(read_prediction_pinned(joinpath(directory, "run.toml"), pins[1]))
    parameters = TOML.parse(read_prediction_pinned(joinpath(directory, "parameters.toml"), pins[2]))
    check_pilot_tuning_fit(directory, record, parameters; expected_config=config)
    check_tuning_training_input(record, training_digests)
    role = blind_fit_role(record, retained)
    @assert record["run_configuration_sha256"] == config.sha256 && record["history_max"] == HISTORY_MAX
    @assert record["weather_sha256"] == Geo.REGIONAL_SHA && record["environment_sha256"] == manifest_sha
    @assert all(id -> record["demography_sha256"][id] == demography_pins[id], retained)
    @assert vec(reference.centre) ≈ record["weather_mean"] && vec(reference.scale) ≈ record["weather_sd"]

    (; exposure, observations, training, tuning, switch, japan) = design
    target_predictors = model == "linear" ? predictors : (first(predictors),)
    predictions = map(target_predictors) do predictor
        row = only(training_fit_panel([predictor], record["variant"]))
        result = fixed_fit_predictions(row, parameters, record; site_counts=exposure, fitted_location=donor)
        @assert population_balance_error(result.trajectory, row.demo) < 1e-10
        result
    end
    actual = first(predictions)
    if model == "linear"
        profile = last(predictions)
        @assert pre_tuning_state(actual, switch) == pre_tuning_state(profile, switch)
        @assert actual.means[training] == profile.means[training]
    end
    dispersion = japan ? parameters["japan_nb2_shape"] : parameters["pcr_concentration"]
    observation_models = map(predictions) do prediction
        japan ? NB2.(prediction.means, dispersion) :
                BetaBinomialPositivity.(conditional_test_positivity.(prediction.means, exposure), dispersion)
    end
    bounds = Tuple(calibration["log_bounds"])
    tolerance = calibration["score_atol"]
    train_observations = observations[training]
    train_models = first(observation_models)[training]
    fitted = PilotTargetCalibration.fit_multiplier(train_observations, train_models;
                                                    log_bounds=bounds, score_atol=tolerance)
    logm = fitted.log_multiplier
    @assert first(bounds) < logm < last(bounds)
    @assert fitted.log_likelihood >= total_loglikelihood(train_observations, train_models)
    if hasproperty(fitted, :log_likelihood_upper_bound)
        @assert 0 <= fitted.log_likelihood_upper_bound - fitted.log_likelihood <= tolerance
    end

    scores = map(observation_models) do models
        evaluation = models[tuning]
        adjusted = japan ? scale_observation.(evaluation, exp(logm)) :
                           scale_beta_binomial_odds.(evaluation, logm)
        blind = total_loglikelihood(observations[tuning], evaluation)
        calibrated = total_loglikelihood(observations[tuning], adjusted)
        @assert isfinite(blind) && isfinite(calibrated)
        (; blind, calibrated)
    end
    settings = Dict("role" => role, "configuration" => config.config, "configuration_sha256" => config.sha256,
                    "run_sha256" => pins[1], "parameters_sha256" => pins[2], "fit_commit" => record["commit"],
                    "weather_mean" => record["weather_mean"], "weather_sd" => record["weather_sd"],
                    "selected_fit" => record["selected_fit"], "start_diagnostics" => record["start_diagnostics"],
                    "dispersion" => dispersion, "calibration_fit" => Dict(pairs(fitted)))
    return (; scores, settings)
end

# Exact saved candidates from #437 and published measured-weather totals from #448.
targets = (
    ("JP-01", "hokkaido",
     (("8f2f51e0f2b1530b623de965d203e9d2e5f6e05e89deb63d5aabb5db2f8c3ba9",
       "6fb7b7cbf7826672548f33c357893950de5b5bb2663c360716309637096084f7"),
      ("992b8e7ce30b7656d056030028963b8524cf8625a8bbfd507a54dcb8176f06e5",
       "4e8683b43d88a4927c4826adc2a2024a4ca393071a9e31385672f254c7a6ecee")),
     ((-680.59, -406.19, 274.40), (-685.72, -351.13, 334.59))),
    ("hhs5", "hhs5",
     (("8d677ebabe41f94787d504e50d3dc0139ecfa7842fe3a4c6cc9782844d2a523d",
       "a171dac51f97c5f7b3d55e0acd13f885c8760bac7a50ab85ef30c2b473e1dba2"),
      ("50300ff3375e3352339bdf74b7d93e104c003aa9b1792ce9380425d2d2b1fb86",
       "98dcd59bc3a0fa138336391533f8aae9e73ab715ad7f166652f9420a394f9a6f")),
     ((-425.71, -337.56, 88.15), (-330.30, -272.02, 58.28))),
)
results = map(targets) do (target, name, pins, published)
    japan = Geo.is_japan(target)
    fold = "hold-$name"
    retained = Geo.retained_locations(target)
    donor = only(filter(id -> Geo.is_japan(id) == japan, retained))
    fit_inputs = fit_observations(RetainedObservationFiles(demography,
                                 joinpath(observation_exports, fold, "training.csv"), nothing),
                                 "baseline", retained)
    rows = filter(row -> row["location_id"] == target, inputs.rows)
    training = findall(row -> row["strict_period"] == "train", rows)
    tuning = findall(row -> row["strict_period"] == "tune", rows)
    @assert length(training) == (japan ? 207 : 208)
    first_week = japan ? Date(2017, 1, 2) : Date(2017, 1, 1)
    expected_weeks = [(d, d + Day(6)) for d in first_week:Week(1):first_week+Week(51)]
    @assert [(Date(r["week_start"]), Date(r["week_end"])) for r in rows[tuning]] == expected_weeks
    weeks = [parse(Int, r["first_model_day"]):parse(Int, r["last_model_day"]) for r in rows]
    days = Geo.opening(target):Day(1):last(expected_weeks)[2]
    switch = findfirst(==(first(TUNING_PERIOD)), days)
    reference = Geo.weather_reference(weather, retained)
    repeated = profile_weather(weather, target, days[switch:end])
    predictors = map((weather, repeated)) do forcing
        row = pilot_predictor_row(target, days, weeks, forcing, reference, 0, demography)
        @assert row.demography_sha256 == demography_pins[target]
        row
    end
    @assert predictors[1].standardised_weather[:, 1:switch-1] ==
            predictors[2].standardised_weather[:, 1:switch-1]
    exposure = [parse(Int, row["denominator"]) for row in rows]
    observations = target_observations(target, rows, exposure)
    design = (; exposure, observations, training, tuning, switch, japan)
    calibration_path = joinpath(config_dir, "calibration-$name.toml")
    calibration = TOML.parsefile(calibration_path)
    @assert calibration["target"] == target && calibration["screen"] == "baseline"

    harmonic, linear = map(("harmonic", "linear"), pins) do model, fit_pins
        score_fit(model, fit_pins, fold, retained, donor, reference, predictors,
                  fit_inputs.digests, design, calibration)
    end
    baseline = only(harmonic.scores)
    actual, profile = linear.scores
    scores = map((:blind, :calibrated), published) do mode, expected
        h, a, p = map(score -> getproperty(score, mode), (baseline, actual, profile))
        @assert round.((h, a, a-h); digits=2) == expected
        (; target, donor, mode, weeks=length(tuning), harmonic=h, measured=a, profile=p,
           measured_minus_profile=a-p, profile_minus_harmonic=p-h, measured_minus_harmonic=a-h)
    end
    settings = Dict("target" => target, "donor" => donor, "target_demography_sha256" => demography_pins[target],
                    "native_opening" => string(first(days)), "calibration_weeks" => length(training),
                    "scored_weeks" => length(tuning), "first_scored_week" => string(first_week),
                    "last_scored_week_end" => string(last(days)), "retained_training_digests" => fit_inputs.digests,
                    "calibration_configuration" => calibration,
                    "calibration_configuration_sha256" => digest(calibration_path),
                    "fits" => [harmonic.settings, linear.settings])
    return (; scores, settings)
end

mkpath(output)
scores = [row for result in results for row in result.scores]
score_path = joinpath(output, "scores.csv")
open(score_path, "w") do io
    csv(io, keys(first(scores))...)
    foreach(row -> csv(io, values(row)...), scores)
end
run = Dict("commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
           "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
           "julia" => string(VERSION), "julia_threads" => Threads.nthreads(), "blas_threads" => BLAS.get_num_threads(),
           "started_at_utc" => started, "finished_at_utc" => now(UTC), "synthetic" => false,
           "environment_sha256" => manifest_sha, "regional_weather_sha256" => Geo.REGIONAL_SHA,
           "observation_digests" => inputs.digests, "demography_sha256" => demography_pins,
           "training_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
           "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
           "profile" => "Target-specific mean temperature and specific humidity at matching training month and day",
           "profile_start" => string(first(TUNING_PERIOD)), "scores_sha256" => digest(score_path),
           "folds" => [result.settings for result in results])
open(io -> TOML.print(io, run; sorted=true), joinpath(output, "run.toml"), "w")
print(read(score_path, String))
JULIA
OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02 "$RSV_JULIA" --startup-file=no --threads=1 \
    --project=environments/pilot-profile "$REPLAY" \
    "$DEMOGRAPHY_DIR" "$OBSERVATION_EXPORTS" "$REGIONAL_WEATHER" "$SAVED_FITS" "$OUTPUT"
```

</details>
