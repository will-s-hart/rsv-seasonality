# Hold-Hokkaido harmonic fit choice and 2017 transfer

Empirical. Linear weather led on 52 common complete 2017 target weeks with either two-pair harmonic endpoint. The blind lead fell from 274.40 to 186.46 log units with the alternative endpoint. The calibrated lead fell from 334.59 to 251.76. The training likelihood favours the saved candidate by 15.012387 log units, while the alternative predicts Hokkaido better in both modes. This comparison advances the fit-pin evidence for M4's configuration and tag checklist item and stops at the paired 2017 target scores. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Saved candidates](https://github.com/will-s-hart/rsv-seasonality/pull/437)

| Fit | Retained training objective | Maximum absolute gradient | Japan NB2 shape | Target mean multiplier | Blind target score | Calibrated target score |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Saved harmonics | 2078.175847 | `2.22e-07` | 12.63415 | 1.02136 | -680.59 | -685.72 |
| Alternative harmonics (start 2) | 2093.188234 | `4.42e-06` | 9.80984 | 1.05119 | -592.65 | -602.90 |
| Saved linear weather | 2262.585282 | `2.51e-08` | 4.04779 | 0.24347 | -406.19 | -351.13 |

The 24 prescribed harmonic starts fell into two groups, with 2 near the selected objective and 22 about 15.01 log units worse. Both saved harmonic runs from #412 reached the better group. The replay required the alternative to pass P8 in both the original and replayed diagnostics, with matching objectives within `1e-6`. Ten starts in the worse group qualified. Among those within `1e-6` of the best eligible replay objective, start 2 had the lowest gradient. Start 19, the highest-ranked qualified alternative in the original diagnostics, reached a replay gradient of `2.04e-4` and exceeded the cutoff. The retained training likelihood gap between the two endpoints arose in Okinawa, the donor for Hokkaido. Each US location's training score differed by at most `1.1e-8`. [Retained-fold fits](https://github.com/will-s-hart/rsv-seasonality/pull/412) · [Optimiser handoff](https://github.com/will-s-hart/rsv-seasonality/pull/443)

Each transfer used the corresponding Okinawa dynamics, opening state and NB2 law, with Hokkaido's calendar, demography and sentinel-site offset. The three calibrations fitted interior mean multipliers on the same 207 complete Hokkaido weeks in 2013–2016. The saved pair reproduced the published #448 scores to their reported precision. The comparison supports using the stronger training candidate among these two endpoints. The size of the 2017 linear lead depends on the harmonic endpoint, and the test covers one target and one tuning year. Will and Torkel own the fit-pin decision. [Original target comparison](https://github.com/will-s-hart/rsv-seasonality/pull/448)

## Reproduction

Run from `0763311478e9c5b312208af4a960775cb35c0f63` with Julia 1.12.7 and the pinned profile environment. Set `DEMOGRAPHY` and `WEATHER` to the indexed daily inputs, `RETAINED_TRAINING` to the hold-Hokkaido training export, and `TARGET_TRAINING` and `TARGET_TUNING` to the separate temporal exports containing Hokkaido. Set `FITS` to the hold-Hokkaido directory containing the #437 `harmonic/` and `linear/` candidates. Use a scratch path for `REPLAY` and a fresh scratch directory for `OUTPUT`. The command writes the replayed fit, the alternative endpoint, the aggregate scores and a run record. [Indexed fit configuration](https://github.com/will-s-hart/rsv-seasonality/pull/437) · [Isolated observation exports](../notes/pilot/pilot-geographic-holdouts.md#observation-files-for-fitting-and-tuning)

The saved fits used Julia 1.12.6. The comparison checked each kernel within `1e-15` of the saved mass and used the same Julia 1.12.7 prediction code for all arms. The largest per-entry difference was `2.78e-17`. Retained fitting used only the 2013–2016 fold export, and target scoring used the isolated 2013–2016 calibration and 2017 tuning exports.

<details>
<summary>Julia command</summary>

```sh
cat > "$REPLAY" <<'JULIA'
include(joinpath(pwd(), "scripts/pilot_blind_predictions.jl"))
include(joinpath(pwd(), "scripts/pilot_target_calibration.jl"))
BLAS.set_num_threads(1)

demography, retained_training, target_training, target_tuning, weather_path, saved, output = ARGS
target, donor = "JP-01", "JP-47"
config_dir = joinpath(ROOT, "configs", "frozen")
harmonic_config_path = joinpath(config_dir, "harmonic-hold-hokkaido.toml")
linear_config_path = joinpath(config_dir, "linear-hold-hokkaido.toml")
harmonic_config = read_training_fit_configuration(harmonic_config_path)
linear_config = read_training_fit_configuration(linear_config_path)
locations = filter(in(harmonic_config.config["locations"]), IDS)

saved_harmonic = joinpath(saved, "harmonic")
saved_linear = joinpath(saved, "linear")
harmonic = read_pilot_tuning_fit(saved_harmonic; expected_config=harmonic_config)
linear = read_pilot_tuning_fit(saved_linear; expected_config=linear_config)
@assert harmonic.fit_record["run_configuration_sha256"] == harmonic_config.sha256
@assert linear.fit_record["run_configuration_sha256"] == linear_config.sha256

selected = harmonic.fit_record["selected_fit"]["objective"]
started = now(UTC)
input = RetainedObservationFiles(demography, retained_training, nothing)
observations = fit_observations(input, "baseline", locations)
@assert all(component -> component.fit_record["training_observations_sha256"] ==
                         observations.digests["training_observations_sha256"], (harmonic, linear))
replay_dir = joinpath(output, "replay")
fit, starts = run_configured_training_fit(input, weather_path, replay_dir, harmonic_config_path)
@assert isapprox(-fit.score, selected; atol=1e-6, rtol=0)
distinct = filter(harmonic.fit_record["start_diagnostics"]) do start
    endpoint = starts[start["start"]]
    start["converged"] && start["objective"] - selected > 1e-3 &&
        -endpoint.score - selected > 1e-3 && endpoint.gradient_maximum <= 1e-4 &&
        isapprox(-endpoint.score, start["objective"]; atol=1e-6, rtol=0)
end
best_distinct_objective = minimum(start -> -starts[start["start"]].score, distinct)
tied = filter(start -> -starts[start["start"]].score <= best_distinct_objective + 1e-6, distinct)
alternative = argmin(start -> starts[start["start"]].gradient_maximum, tied)
index = alternative["start"]
endpoint = starts[index]
@show index endpoint.score endpoint.gradient_maximum

weather = Geo.read_weather(weather_path)
training_panel, reference = build_pilot_panel(observations, weather, 0, locations)
training_panel = training_fit_panel(training_panel, "no_climate"; reference=reference.standardised)
alternative_dir = mkdir(joinpath(output, "alternative"))
replay_record = TOML.parsefile(joinpath(replay_dir, "run.toml"))
replay_record["selected_start_for_sensitivity"] = index
replay_record["selection_for_sensitivity"] = "distinct start qualified in both records, lowest replay gradient among training objectives within 1e-6 of the best eligible replay"
replay_record["reference_fit_run_sha256"] = digest(joinpath(saved_harmonic, "run.toml"))
write_training_fit(alternative_dir, training_panel, endpoint, starts, replay_record)
alternate = read_pilot_tuning_fit(alternative_dir; expected_config=harmonic_config)
@assert isapprox(alternate.fit_record["selected_fit"]["log_likelihood"], endpoint.score; atol=1e-6, rtol=0)

target_input = RetainedObservationFiles(demography, target_training, target_tuning)
tuning = fit_observations(target_input, "baseline", IDS; tuning=true)
rows = filter(r -> r["location_id"] == target, tuning.rows)
weeks = [parse(Int, r["first_model_day"]):parse(Int, r["last_model_day"]) for r in rows]
days = Geo.opening(target):Day(1):Date(last(rows)["week_end"])
@assert last(days) <= last(TUNING_PERIOD)
predictor = pilot_predictor_row(target, days, weeks, weather, reference, 0, demography)
exposures = [parse(Int, row["denominator"]) for row in rows]
calibration_weeks = findall(r -> r["strict_period"] == "train", rows)
tuning_weeks = findall(r -> r["strict_period"] == "tune", rows)
@assert length(calibration_weeks) == 207 && length(tuning_weeks) == 52
calibration_observations = [JapanObservation(parse(Int, rows[i]["count"]),
                             SentinelSites(exposures[i], ReportingUnknown)) for i in calibration_weeks]
calibration_path = joinpath(config_dir, "calibration-hokkaido.toml")
calibration = TOML.parsefile(calibration_path)
@assert calibration["target"] == target && calibration["screen"] == "baseline"
log_bounds = Tuple(calibration["log_bounds"])

# Fit the reporting scale before using the 2017 counts in any likelihood.
candidates = (("saved-harmonics", harmonic, saved_harmonic),
              ("alternate-harmonics", alternate, alternative_dir),
              ("saved-linear", linear, saved_linear))
predictions = map(candidates) do (name, fit, directory)
    (; fit_record, parameters) = fit
    # The saved 1.12.6 and replayed 1.12.7 kernels differ at floating-point precision.
    for (key, mass) in (("generation_mass", MODEL.generation.mass), ("recovery_mass", MODEL.recovery.mass),
                        ("japan_delay_mass", DELAYS.japan.mass), ("us_delay_mass", DELAYS.us.mass))
        @assert isapprox(fit_record[key], mass; atol=1e-15, rtol=0)
    end
    @assert fit_record["daily_waning"] == WANING &&
        fit_record["daily_importation_fraction"] == IMPORTATION_FRACTION &&
        fit_record["prehistory_days"] == HISTORY_DAYS && fit_record["pcr_background"] == "reported_tests"
    @assert fit_record["selected_fit"]["converged"] && fit_record["selected_fit"]["gradient_maximum"] <= 1e-4
    role = fit_record["variant"] == "no_climate" ? "baseline" : "comparison"
    @assert fit_record["weather_sha256"] == Geo.REGIONAL_SHA
    @assert vec(reference.centre) ≈ fit_record["weather_mean"] && vec(reference.scale) ≈ fit_record["weather_sd"]
    @assert fit_record["history_max"] == HISTORY_MAX
    panel = only(training_fit_panel([predictor], fit_record["variant"]))
    prediction = fixed_fit_predictions(panel, parameters, fit_record;
                                      site_counts=exposures, fitted_location=donor)
    @assert population_balance_error(prediction.trajectory, panel.demo) < 1e-10
    shape = parameters["japan_nb2_shape"]
    models = NB2.(prediction.means, shape)
    calibration_fit = PilotTargetCalibration.fit_multiplier(
        calibration_observations, models[calibration_weeks];
        log_bounds, score_atol=calibration["score_atol"])
    log_multiplier = calibration_fit.log_multiplier
    @assert first(log_bounds) < log_multiplier < last(log_bounds)
    @assert calibration_fit.log_likelihood >= total_loglikelihood(calibration_observations, models[calibration_weeks])
    return (; name, role, fit_record, parameters, directory, shape, models, calibration_fit)
end
tuning_observations = [JapanObservation(parse(Int, rows[i]["count"]),
                          SentinelSites(exposures[i], ReportingUnknown)) for i in tuning_weeks]
scores = map(predictions) do pred
    models = pred.models[tuning_weeks]
    multiplier = exp(pred.calibration_fit.log_multiplier)
    selected_fit = pred.fit_record["selected_fit"]
    return (; model=pred.name, role=pred.role, calibration_weeks=length(calibration_weeks),
            tuning_weeks=length(tuning_weeks), objective=selected_fit["objective"],
            gradient=selected_fit["gradient_maximum"], nb2_shape=pred.shape, multiplier,
            blind=total_loglikelihood(tuning_observations, models),
            calibrated=total_loglikelihood(tuning_observations, scale_observation.(models, multiplier)))
end
score_path = joinpath(output, "scores.csv")
open(score_path, "w") do io
    csv(io, keys(first(scores))...)
    foreach(row -> csv(io, values(row)...), scores)
end
record = Dict(
    "commit" => replay_record["commit"], "tracked_changes" => replay_record["tracked_changes"],
    "julia" => string(VERSION), "blas_threads" => BLAS.get_num_threads(), "synthetic" => false,
    "environment_sha256" => replay_record["environment_sha256"],
    "weather_sha256" => Geo.REGIONAL_SHA, "target_demography_sha256" => predictor.demography_sha256,
    "target_training_observations_sha256" => tuning.digests["training_observations_sha256"],
    "target_tuning_observations_sha256" => tuning.digests["tuning_observations_sha256"],
    "retained_training_observations_sha256" => observations.digests["training_observations_sha256"],
    "target" => target, "donor" => donor,
    "training_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
    "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
    "started_at_utc" => started, "finished_at_utc" => now(UTC), "alternative_start" => index,
    "calibration_configuration" => calibration,
    "calibration_configuration_sha256" => digest(calibration_path),
    "scores_sha256" => digest(score_path),
    "fits" => [Dict("name" => p.name, "run_sha256" => digest(joinpath(p.directory, "run.toml")),
        "parameters_sha256" => digest(joinpath(p.directory, "parameters.toml")),
        "configuration_sha256" => p.fit_record["run_configuration_sha256"],
        "configuration" => p.fit_record["run_configuration"],
        "selected_fit" => p.fit_record["selected_fit"],
        "start_diagnostics" => p.fit_record["start_diagnostics"],
        "calibration_fit" => Dict(pairs(p.calibration_fit)),
        "score" => Dict(pairs(s))) for (p, s) in zip(predictions, scores)],
)
open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
print(read(score_path, String))
JULIA
OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02 julia --startup-file=no --threads=6 \
  --project=environments/pilot-profile "$REPLAY" \
  "$DEMOGRAPHY" "$RETAINED_TRAINING" "$TARGET_TRAINING" "$TARGET_TUNING" "$WEATHER" "$FITS" "$OUTPUT"
```

</details>

Run: 2026-12-19 10:00
