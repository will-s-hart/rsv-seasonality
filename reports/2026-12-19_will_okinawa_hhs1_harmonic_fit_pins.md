# Harmonic fit-start sensitivity for Okinawa and Region 1 transfer

Empirical. Increasing the harmonic recipe from 8 to 24 seeded starts improved the hold-Region 1 training log likelihood by 12.796847 log units. The hold-Okinawa training objective changed by less than `6e-10` log units. On 52 matched complete 2017 weeks per target, the linear-weather gains stayed at −109.59 blind and +141.26 calibrated in Okinawa, and −18.72 blind and +15.26 calibrated in Region 1. This advances the fit-pin evidence for the M4 configuration and tag checklist item and stops at 2017 target scoring. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Configured candidates](https://github.com/will-s-hart/rsv-seasonality/pull/437) · [Original calibration comparison](https://github.com/will-s-hart/rsv-seasonality/pull/448)

| Target | Fit | Retained training objective | Maximum absolute gradient | Target dispersion | Target multiplier | Blind score | Calibrated score |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Okinawa | Saved eight-start harmonics | 2347.762999 | `2.69e-7` | 7.82488 | 10.42183 | −2587.75 | −625.64 |
| Okinawa | 24-start harmonics | 2347.762999 | `2.62e-5` | 7.82488 | 10.42183 | −2587.75 | −625.64 |
| Okinawa | Saved linear weather | 2492.562451 | `1.11e-9` | 4.66377 | 19.46944 | −2697.34 | −484.37 |
| HHS Region 1 | Saved eight-start harmonics | 2608.334019 | `1.90e-7` | 134.61088 | 0.42122 | −172.84 | −241.84 |
| HHS Region 1 | 24-start harmonics | 2595.537172 | `3.85e-6` | 134.61088 | 0.42122 | −172.84 | −241.84 |
| HHS Region 1 | Saved linear weather | 2792.401231 | `4.39e-8` | 91.67035 | 0.39051 | −191.56 | −226.58 |

The 24-start sensitivity kept the original seed and all other recipe settings. The best retained-data objective among the P8-qualified endpoints in each replay selected its sensitivity fit before target scoring. Of the 24 seeded starts, 21 passed P8 before the final selected-fit polish for Okinawa and one passed for Region 1. The best Region 1 start was 19. The optimizer's final polish reduced its maximum gradient from `1.74e-2` to `3.85e-6`, qualifying that endpoint. The Region 1 fit gained 13.42 training log units in Okinawa and lost 0.63 in Hokkaido. Its HHS Region 5 donor score moved by less than `3e-11` log units. [P8 and provisional observation rules](../notes/decisions.md#provisional-defaults-before-the-freeze)

Each transfer used its same-country donor with the target's weather, native weeks, demography and exposures. The 2013–2016 target calibration used 207 Okinawa weeks for the NB2 mean multiplier and 208 Region 1 weeks for the PCR odds multiplier. All six multipliers were interior to the configured log bounds `[-4, 4]`. The Region 1 calibration likelihood gaps to the upper bound were below `6e-7` log units. The refit moved Okinawa's harmonic target score by at most `6.2e-5` log units and Region 1's by at most `1.1e-8` across the two modes. The saved pairs matched #448 to its reported precision. The sensitivity tests the number of starts under the configured recipe and dispersion rules on one tuning year. Will and Torkel own the fit pins. [Calibration recipe and baseline scores](../reports/2026-12-17_will_same_country_calibration_tuning.md)

The score replay from the same fit records reproduced the aggregate table byte for byte. The CSV SHA-256 is `4e686381d68f541e0c43e3a0fb16c4e2d3388e1f3897f22381be3a0e46b60520`.

## Reproduction

Run from `6186ef2d6f67f77b8703c92e2bac77a64d9ed613` with Julia 1.12.7 and the pinned profile environment. Set `DEMOGRAPHY` and `WEATHER` to the indexed pilot daily inputs, `EXPORTS` to the isolated observation exports, and `FITS` to the #437 candidate directory containing the `hold-okinawa` and `hold-hhs1` subdirectories. Set `WORK` to a fresh scratch directory. The configured pairs were produced on Julia 1.12.6 at `6726f98b4eb7ab76e55c85014921fcd8260d1055`. The replay uses the same Julia 1.12.7 prediction code for both harmonic arms and the fixed linear arm. [Isolated observation exports](../notes/pilot/pilot-geographic-holdouts.md#observation-files-for-fitting-and-tuning) · [Configured fit provenance](https://github.com/will-s-hart/rsv-seasonality/pull/437)

The fit phase writes both selections and their per-start diagnostics under `$WORK/okinawa` and `$WORK/hhs1`. The score phase writes six aggregate model rows to `$WORK/scores/scores.csv` and their input pins, fit settings, calibration diagnostics and training and tuning scores to `$WORK/scores/run.toml`. It uses the isolated complete 2013–2016 and 2017 outcome exports.

<details>
<summary>Training and scoring commands</summary>

```sh
FIT_REPLAY="$WORK/fit.jl"
SCORE_REPLAY="$WORK/score.jl"
cat > "$FIT_REPLAY" <<'JULIA'
include(joinpath(pwd(), "scripts/pilot_blind_predictions.jl"))
BLAS.set_num_threads(1)

fold, demography, retained_training, weather_path, fits, output = ARGS
saved_run_pin = Dict(
    "okinawa" => "0a07d7b6f85e295fbfd43e5fe343d958841f97148d7f972738d9f3494da737ec",
    "hhs1" => "d19d753be97a8f5c7d697a2ec8984ee6ec20ad2201b613a0526dde84c1ced236",
)[fold]
configured_path = joinpath(ROOT, "configs", "frozen", "harmonic-hold-$fold.toml")
configured = read_training_fit_configuration(configured_path)
saved_run = TOML.parse(read_prediction_pinned(joinpath(fits, "hold-$fold", "harmonic", "run.toml"),
                                            saved_run_pin))
@assert configured.config["starts"] == 8
@assert saved_run["run_configuration_sha256"] == configured.sha256
@assert saved_run["weather_sha256"] == Geo.REGIONAL_SHA
weather = Geo.read_weather(weather_path; expected_sha256=saved_run["weather_sha256"])
inputs = RetainedObservationFiles(demography, retained_training, nothing)
locations = configured.config["locations"]
retained = fit_observations(inputs, "baseline", locations)
check_tuning_training_input(saved_run, retained.digests)

mkdir(output)
sensitivity_path = joinpath(output, "harmonic-24.toml")
write(sensitivity_path, replace(read(configured_path, String), "starts = 8" => "starts = 24"))
sensitivity = read_training_fit_configuration(sensitivity_path)
@assert sensitivity.config == merge(configured.config, Dict("starts" => 24))
replay_path = joinpath(output, "optimizer")
fit, starts = run_configured_training_fit(inputs, weather_path, replay_path, sensitivity_path)
runs = [(; source="seeded start $i", result) for (i, result) in enumerate(starts)]
push!(runs, (; source="optimizer-selected fit, including any final polish", result=fit))
qualified = filter(run -> run.result.gradient_maximum <= 1e-4, runs)
best = argmax(run -> run.result.score, qualified)
panel, reference = build_pilot_panel(retained, weather, 0, locations)
panel = training_fit_panel(panel, "no_climate"; reference=reference.standardised)
record = TOML.parsefile(joinpath(replay_path, "run.toml"))
record["selection"] = "lowest retained training objective among P8-qualified replay endpoints"
record["selected_source"] = best.source
record["qualified_starts"] = count(result -> result.gradient_maximum <= 1e-4, starts)
record["optimizer_selected_fit"] = copy(record["selected_fit"])
record["configured_harmonic_run_sha256"] = saved_run_pin
selected_path = mkdir(joinpath(output, "harmonic-24"))
write_training_fit(selected_path, panel, best.result, starts, record)
@show fold best.source record["qualified_starts"] record["selected_fit"]
JULIA
cat > "$SCORE_REPLAY" <<'JULIA'
include(joinpath(pwd(), "scripts/pilot_blind_predictions.jl"))
include(joinpath(pwd(), "scripts/pilot_target_calibration.jl"))
BLAS.set_num_threads(1)

demography, retained_exports, target_training, target_tuning, weather_path, fits, okinawa, hhs1, output = ARGS
@assert !ispath(output)
started = now(UTC)
root_configs = joinpath(ROOT, "configs", "frozen")
inventory = TOML.parsefile(joinpath(ROOT, "data", "analysis-inputs.toml"))
demography_pins = inventory["pilot_demography"]["sha256"]
environment_pin = digest(joinpath(ROOT, "environments", "pilot-profile", "Manifest.toml"))
target_obs = fit_observations(RetainedObservationFiles(demography, target_training, target_tuning),
                              "baseline", IDS; tuning=true)
@assert target_obs.digests["training_observations_sha256"] ==
    "5492a9dfd3a95920f1c30e285c700fe51eb44b30e9d5b6d6aa5638540ecabdae"
@assert target_obs.digests["tuning_observations_sha256"] ==
    "582eff6c2df2f93f0093fad6c29592219becc75138f24b5763725aca6c3407e9"
weather = Geo.read_weather(weather_path)
folds = (
    ("okinawa", "JP-47", okinawa,
     ("0a07d7b6f85e295fbfd43e5fe343d958841f97148d7f972738d9f3494da737ec",
      "3d245ef29415465124faae0bba90171f45b3782d0475a8417f4a1c69111c8fc3"),
     ("628d073d96d51ccafe4d07d3dcfbc952dc64341211d77f0723ceac315011da12",
      "92b99f00784cb1f976fcf20628c1a6db9a8570a8e5487b1f7c4237ff90dfda6a")),
    ("hhs1", "hhs1", hhs1,
     ("d19d753be97a8f5c7d697a2ec8984ee6ec20ad2201b613a0526dde84c1ced236",
      "88c8210cd31d593f7cf045bccfde05e07842db71aceb9235c77c766a04be5184"),
     ("c8e4c31a620c612679e13612562a4e8258d48fe32d19c6b051a8d1d81150054c",
      "8e973eefa09cee6fd01d0908849bc9ee862b25eb15b6f35db757937152835d98")),
)
records = map(folds) do (fold, target, replay, harmonic_pins, linear_pins)
    locations = Geo.retained_locations(target)
    japan = Geo.is_japan(target)
    donor = only(filter(id -> Geo.is_japan(id) == japan, locations))
    retained_training = joinpath(retained_exports, "hold-$fold", "training.csv")
    retained = fit_observations(RetainedObservationFiles(demography, retained_training, nothing),
                                "baseline", locations)
    panel, reference = build_pilot_panel(retained, weather, 0, locations)
    rows = filter(row -> row["location_id"] == target, target_obs.rows)
    weeks = [parse(Int, row["first_model_day"]):parse(Int, row["last_model_day"]) for row in rows]
    days = Geo.opening(target):Day(1):Date(last(rows)["week_end"])
    @assert last(days) <= last(TUNING_PERIOD)
    predictor = pilot_predictor_row(target, days, weeks, weather, reference, 0, demography)
    @assert predictor.demography_sha256 == demography_pins[target]
    exposure = [parse(Int, row["denominator"]) for row in rows]
    counts = [parse(Int, row["count"]) for row in rows]
    observations = if japan
        JapanObservation.(counts, SentinelSites.(exposure, ReportingUnknown))
    else
        USObservation.(PCR, counts, ReportedTests.(PCR, exposure))
    end
    training = findall(row -> row["strict_period"] == "train", rows)
    tuning = findall(row -> row["strict_period"] == "tune", rows)
    @assert length(training) == (japan ? 207 : 208) && length(tuning) == 52
    calibration_path = joinpath(root_configs, "calibration-$fold.toml")
    calibration = TOML.parsefile(calibration_path)
    @assert calibration["target"] == target && calibration["screen"] == "baseline"
    log_bounds, score_atol = Tuple(calibration["log_bounds"]), calibration["score_atol"]
    replay_directory = joinpath(replay, "harmonic-24")
    replay_pins = Tuple(digest(joinpath(replay_directory, file)) for file in ("run.toml", "parameters.toml"))
    candidates = (
        ("harmonics-8", joinpath(fits, "hold-$fold", "harmonic"),
         joinpath(root_configs, "harmonic-hold-$fold.toml"), harmonic_pins),
        ("harmonics-24", replay_directory, joinpath(replay, "harmonic-24.toml"), replay_pins),
        ("linear-8", joinpath(fits, "hold-$fold", "linear"),
         joinpath(root_configs, "linear-hold-$fold.toml"), linear_pins),
    )
    scores = map(candidates) do (name, directory, config_path, (run_pin, parameters_pin))
        configuration = read_training_fit_configuration(config_path)
        fit = TOML.parse(read_prediction_pinned(joinpath(directory, "run.toml"), run_pin))
        parameters = TOML.parse(read_prediction_pinned(joinpath(directory, "parameters.toml"), parameters_pin))
        check_pilot_tuning_fit(directory, fit, parameters; expected_config=configuration)
        role = blind_fit_role(fit, locations)
        @assert fit["run_configuration_sha256"] == configuration.sha256
        @assert fit["weather_sha256"] == Geo.REGIONAL_SHA && fit["environment_sha256"] == environment_pin
        @assert fit["history_max"] == HISTORY_MAX
        @assert vec(reference.centre) ≈ fit["weather_mean"] && vec(reference.scale) ≈ fit["weather_sd"]
        @assert all(row -> row.demography_sha256 == fit["demography_sha256"][row.id] ==
                           demography_pins[row.id], panel)
        check_tuning_training_input(fit, retained.digests)

        variant = fit["variant"]
        selected = fit["selected_fit"]
        dispersion = (; shape=parameters["japan_nb2_shape"], concentration=parameters["pcr_concentration"])
        retained_scores = Dict(map(training_fit_panel(panel, variant; reference=reference.standardised)) do row
            result = fixed_fit_predictions(row, parameters, fit)
            @assert population_balance_error(result.trajectory, row.demo) < 1e-10
            row.id => sum(exact_training_mass.(row.observations, result.means, Ref(dispersion)))
        end)
        @assert isapprox(sum(values(retained_scores)), selected["log_likelihood"]; atol=1e-6, rtol=0)
        @assert isapprox(-sum(values(retained_scores)), selected["objective"]; atol=1e-6, rtol=0)
        model_row = only(training_fit_panel([predictor], variant; reference=reference.standardised))
        result = fixed_fit_predictions(model_row, parameters, fit; site_counts=exposure, fitted_location=donor)
        @assert population_balance_error(result.trajectory, model_row.demo) < 1e-10
        models, adjust, target_dispersion = if japan
            NB2.(result.means, dispersion.shape), (m, logm) -> scale_observation(m, exp(logm)), dispersion.shape
        else
            probabilities = conditional_test_positivity.(result.means, exposure)
            BetaBinomialPositivity.(probabilities, dispersion.concentration), scale_beta_binomial_odds, dispersion.concentration
        end
        calibrated = PilotTargetCalibration.fit_multiplier(observations[training], models[training]; log_bounds, score_atol)
        logm = calibrated.log_multiplier
        @assert first(log_bounds) < logm < last(log_bounds)
        adjusted = adjust.(models, logm)
        fitted_score = total_loglikelihood(observations[training], adjusted[training])
        @assert fitted_score >= total_loglikelihood(observations[training], models[training])
        @assert isapprox(fitted_score, calibrated.log_likelihood; atol=score_atol, rtol=0)
        @assert !hasproperty(calibrated, :log_likelihood_upper_bound) ||
            0 <= calibrated.log_likelihood_upper_bound - fitted_score <= score_atol
        blind = total_loglikelihood(observations[tuning], models[tuning])
        calibrated_score = total_loglikelihood(observations[tuning], adjusted[tuning])
        table = (; target, donor, model=name, objective=selected["objective"], gradient=selected["gradient_maximum"],
                 target_dispersion, calibration_weeks=length(training), tuning_weeks=length(tuning),
                 multiplier=exp(logm), blind, calibrated=calibrated_score)
        settings = Dict(
            "role" => role, "fit_run_sha256" => run_pin, "parameters_sha256" => parameters_pin,
            "fit_record" => fit, "retained_scores" => retained_scores,
            "calibration_fit" => Dict(pairs(calibrated)), "scores" => Dict(pairs(table)),
        )
        return (; table, settings)
    end
    @assert [entry.settings["role"] for entry in scores] == ["baseline", "baseline", "comparison"]
    return (; scores, target, donor, calibration, calibration_sha256=digest(calibration_path),
            retained_training_sha256=retained.digests["training_observations_sha256"])
end

mkdir(output)
score_path = joinpath(output, "scores.csv")
table = [row.table for fold in records for row in fold.scores]
open(score_path, "w") do io
    csv(io, keys(first(table))...)
    foreach(row -> csv(io, values(row)...), table)
end
record = Dict(
    "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
    "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
    "julia" => string(VERSION), "threads" => Threads.nthreads(), "blas_threads" => BLAS.get_num_threads(),
    "synthetic" => false, "environment_sha256" => environment_pin, "weather_sha256" => Geo.REGIONAL_SHA,
    "demography_sha256" => demography_pins, "target_observations" => target_obs.digests,
    "training_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
    "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
    "started_at_utc" => started, "finished_at_utc" => now(UTC), "scores_sha256" => digest(score_path),
    "folds" => [Dict("target" => fold.target, "donor" => fold.donor, "calibration" => fold.calibration,
                     "calibration_sha256" => fold.calibration_sha256,
                     "retained_training_sha256" => fold.retained_training_sha256, "fits" =>
                     [row.settings for row in fold.scores]) for fold in records],
)
open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
print(read(score_path, String))
JULIA
export OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02
for fold in okinawa hhs1; do
  julia --startup-file=no --threads=8 --project=environments/pilot-profile "$FIT_REPLAY" \
    "$fold" "$DEMOGRAPHY" "$EXPORTS/hold-$fold/training.csv" "$WEATHER" "$FITS" "$WORK/$fold" || exit 1
done
julia --startup-file=no --threads=1 --project=environments/pilot-profile "$SCORE_REPLAY" \
  "$DEMOGRAPHY" "$EXPORTS" "$EXPORTS/temporal/training.csv" "$EXPORTS/temporal/tuning.csv" \
  "$WEATHER" "$FITS" "$WORK/okinawa" "$WORK/hhs1" "$WORK/scores"
```

</details>

Run: 2026-12-19 22:00
