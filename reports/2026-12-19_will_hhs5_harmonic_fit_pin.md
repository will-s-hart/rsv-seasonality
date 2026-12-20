# Hold-Region 5 harmonic fit choice and 2017 transfer

Empirical. Linear weather led by 88.15 log units blind and 58.28 after calibration on the same 52 complete 2017 Region 5 target weeks with either two-pair harmonic endpoint. The configured 24-start harmonic fit gained 4.721591 retained training log units over the eight-start fit. Its Region 5 score moved by only −0.00000440 blind and −0.00000122 after calibration. This advances the fit-pin evidence for M4's configuration and tag checklist item and stops at the paired 2017 target scores. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Retained-fold fits](https://github.com/will-s-hart/rsv-seasonality/pull/412) · [Configured fit candidates](https://github.com/will-s-hart/rsv-seasonality/pull/437)

| Fit | Retained training objective | Maximum absolute gradient | PCR concentration | Target odds multiplier | Blind target score | Calibrated target score |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Saved eight-start harmonics | 2186.974210 | `2.81e-5` | 203.70563 | 2.05921 | −425.71 | −330.30 |
| Configured 24-start harmonics | 2182.252619 | `1.59e-7` | 203.70563 | 2.05921 | −425.71 | −330.30 |
| Configured linear weather | 2397.609507 | `1.39e-7` | 70.42498 | 2.40063 | −337.56 | −272.02 |

All three saved fits passed the P8 gradient cutoff of `1e-4`. The 24-start harmonic training gain came almost entirely from the two Japan locations (+4.27 in Hokkaido and +0.45 in Okinawa). The Region 1 donor's retained training score changed by less than `2e-8` log units. Each transfer used the corresponding Region 1 fit with Region 5's weather, calendar, demography and reported PCR test counts. The target calibration multiplied the beta-binomial positive-to-background odds and retained each fit's concentration. All three optima were interior to the log bounds `[-4, 4]` on the same 208 complete 2013–2016 target weeks, with gaps below `9e-7` log units to their training likelihood upper bounds. The configured pair reproduced the published Region 5 scores in #448 to their reported precision. [Same-country calibration](https://github.com/will-s-hart/rsv-seasonality/pull/448) · [Optimiser handoff](https://github.com/will-s-hart/rsv-seasonality/pull/443)

The retained training objective favours the configured harmonic candidate. For these two endpoints, that choice has negligible effect on the 2017 same-country transfer comparison. Will and Torkel own the fit-pin decision.

## Reproduction

Run from `aa4e40e55acc33e7169dc1c971e0b45d4045b27c` with Julia 1.12.7 and the pinned profile environment. Set `DEMOGRAPHY` and `WEATHER` to the pinned daily inputs. Use the hold-Region 5 training export for `RETAINED_TRAINING` and the separate temporal training and tuning exports for `TARGET_TRAINING` and `TARGET_TUNING`. Set `LEGACY` to the #412 eight-start `hhs5/no_climate` directory and `FITS` to the #437 `hold-hhs5` directory containing `harmonic/` and `linear/`. Use a scratch path for `REPLAY` and a fresh scratch directory for `OUTPUT`. The command writes one aggregate row per model to `scores.csv` and the settings, input and fit digests, and diagnostics to `run.toml`. [Isolated observation exports](../notes/pilot/pilot-geographic-holdouts.md#observation-files-for-fitting-and-tuning) · [Configured fit provenance](https://github.com/will-s-hart/rsv-seasonality/pull/437)

The older eight-start record pins the source weekly release in its metadata. All three saved parameter sets reproduce their training objectives on the same isolated retained export within `1e-6`. Julia 1.12.6 produced the saved fits. The replay checks kernel agreement at floating-point precision and scores all three endpoints with the same Julia 1.12.7 code. The only outcome files are the isolated 2013–2016 and 2017 exports. The aggregate score file SHA-256 is `a5415cd1ccc46bf2fa1e2bb1b53a1d3853874f23bd2f3901310e9d42addbb37a`.

<details>
<summary>Julia command</summary>

```sh
cat > "$REPLAY" <<'JULIA'
include(joinpath(pwd(), "scripts/pilot_blind_predictions.jl"))
include(joinpath(pwd(), "scripts/pilot_target_calibration.jl"))
BLAS.set_num_threads(1)

demography, retained_training, target_training, target_tuning, weather_path, legacy, saved, output = ARGS
@assert !ispath(output)
started = now(UTC)
target, donor = "hhs5", "hhs1"
retained = Geo.retained_locations(target)
config_dir = joinpath(ROOT, "configs", "frozen")
harmonic = read_training_fit_configuration(joinpath(config_dir, "harmonic-hold-hhs5.toml"))
linear = read_training_fit_configuration(joinpath(config_dir, "linear-hold-hhs5.toml"))
calibration_path = joinpath(config_dir, "calibration-hhs5.toml")
calibration = TOML.parsefile(calibration_path)
@assert calibration["target"] == target && calibration["screen"] == "baseline"
log_bounds = Tuple(calibration["log_bounds"])
score_atol = calibration["score_atol"]
inventory = TOML.parsefile(joinpath(ROOT, "data", "analysis-inputs.toml"))
demography_pins = inventory["pilot_demography"]["sha256"]
weekly_pin = inventory["unresolved"]["climate"]["weekly_panel_sha256"]
environment_pin = digest(joinpath(ROOT, "environments", "pilot-profile", "Manifest.toml"))

weather = Geo.read_weather(weather_path)
retained_input = fit_observations(RetainedObservationFiles(demography, retained_training, nothing),
                                  "baseline", retained)
retained_panel, reference = build_pilot_panel(retained_input, weather, 0, retained)
@assert all(row -> row.demography_sha256 == demography_pins[row.id], retained_panel)

target_input = fit_observations(RetainedObservationFiles(demography, target_training, target_tuning),
                                "baseline", IDS; tuning=true)
rows = filter(row -> row["location_id"] == target, target_input.rows)
weeks = [parse(Int, row["first_model_day"]):parse(Int, row["last_model_day"]) for row in rows]
days = Geo.opening(target):Day(1):Date(last(rows)["week_end"])
predictor = pilot_predictor_row(target, days, weeks, weather, reference, 0, demography)
@assert predictor.demography_sha256 == demography_pins[target]
exposure = [parse(Int, row["denominator"]) for row in rows]
training = findall(row -> row["strict_period"] == "train", rows)
tuning = findall(row -> row["strict_period"] == "tune", rows)
@assert length(training) == 208 && length(tuning) == 52
observation(i) = USObservation(PCR, parse(Int, rows[i]["count"]), ReportedTests(PCR, exposure[i]))
calibration_observations = observation.(training)

candidates = (
    ("harmonics-8", legacy, harmonic, true,
     "89a0319c3171d6aa13a2e330423d7d612dbb64d4ec18eaa9076a907b7114c613",
     "4d45693570443aa6b471b110a275c92c519d8628a32d09c90905f4f3a50a12d2"),
    ("harmonics-24", joinpath(saved, "harmonic"), harmonic, false,
     "8d677ebabe41f94787d504e50d3dc0139ecfa7842fe3a4c6cc9782844d2a523d",
     "a171dac51f97c5f7b3d55e0acd13f885c8760bac7a50ab85ef30c2b473e1dba2"),
    ("linear", joinpath(saved, "linear"), linear, false,
     "50300ff3375e3352339bdf74b7d93e104c003aa9b1792ce9380425d2d2b1fb86",
     "98dcd59bc3a0fa138336391533f8aae9e73ab715ad7f166652f9420a394f9a6f"),
)
predictions = map(candidates) do (name, directory, configuration, legacy_record, run_pin, parameters_pin)
    fit = TOML.parse(read_prediction_pinned(joinpath(directory, "run.toml"), run_pin))
    parameters = TOML.parse(read_prediction_pinned(joinpath(directory, "parameters.toml"), parameters_pin))
    expected = legacy_record ? (; config=merge(configuration.config, Dict("starts" => 8))) : configuration
    check_pilot_tuning_fit(directory, fit, parameters; expected_config=expected)
    if legacy_record
        @assert fit["weekly_sha256"] == weekly_pin
    else
        @assert fit["run_configuration_sha256"] == configuration.sha256
        check_tuning_training_input(fit, retained_input.digests)
    end
    role = blind_fit_role(fit, retained)
    @assert fit["weather_sha256"] == Geo.REGIONAL_SHA && fit["environment_sha256"] == environment_pin
    @assert vec(reference.centre) ≈ fit["weather_mean"] && vec(reference.scale) ≈ fit["weather_sd"]
    @assert fit["history_max"] == HISTORY_MAX
    @assert all(row -> fit["demography_sha256"][row.id] == row.demography_sha256, retained_panel)
    variant = fit["variant"]
    selected = fit["selected_fit"]
    concentration = parameters["pcr_concentration"]
    dispersion = (; shape=parameters["japan_nb2_shape"], concentration)
    retained_scores = Dict(map(training_fit_panel(retained_panel, variant)) do row
        result = fixed_fit_predictions(row, parameters, fit)
        @assert population_balance_error(result.trajectory, row.demo) < 1e-10
        row.id => sum(exact_training_mass.(row.observations, result.means, Ref(dispersion)))
    end)
    @assert isapprox(sum(values(retained_scores)), selected["log_likelihood"]; atol=1e-6, rtol=0)
    @assert isapprox(-sum(values(retained_scores)), selected["objective"]; atol=1e-6, rtol=0)
    row = only(training_fit_panel([predictor], variant))
    result = fixed_fit_predictions(row, parameters, fit; fitted_location=donor)
    @assert population_balance_error(result.trajectory, row.demo) < 1e-10
    models = BetaBinomialPositivity.(conditional_test_positivity.(result.means, exposure), concentration)
    fitted = PilotTargetCalibration.fit_multiplier(calibration_observations, models[training]; log_bounds, score_atol)
    logm = fitted.log_multiplier
    gap = fitted.log_likelihood_upper_bound - fitted.log_likelihood
    @assert first(log_bounds) < logm < last(log_bounds) && 0 <= gap <= score_atol
    @assert fitted.log_likelihood >= total_loglikelihood(calibration_observations, models[training])
    settings = Dict(
        "name" => name, "role" => role, "configuration" => expected.config,
        "fit_commit" => fit["commit"], "fit_julia" => fit["julia"], "run_sha256" => run_pin,
        "parameters_sha256" => parameters_pin, "selected_fit" => selected,
        "start_diagnostics" => fit["start_diagnostics"], "retained_scores" => retained_scores,
        "calibration_fit" => Dict(pairs(fitted)),
    )
    legacy_record ? (settings["fit_source_weekly_sha256"] = weekly_pin) :
                    (settings["configuration_sha256"] = configuration.sha256)
    return (; name, models, selected, concentration, logm, gap, settings)
end

# Use 2017 counts only for evaluating the fixed blind and calibrated laws.
evaluation = observation.(tuning)
scores = map(predictions) do p
    blind = total_loglikelihood(evaluation, p.models[tuning])
    calibrated = total_loglikelihood(evaluation, scale_beta_binomial_odds.(p.models[tuning], p.logm))
    return (; model=p.name, objective=p.selected["objective"], gradient=p.selected["gradient_maximum"],
            pcr_concentration=p.concentration, calibration_weeks=length(training), tuning_weeks=length(tuning),
            multiplier=exp(p.logm), calibration_status="interior", calibration_gap=p.gap, blind, calibrated)
end
mkdir(output)
score_path = joinpath(output, "scores.csv")
open(score_path, "w") do io
    csv(io, keys(first(scores))...)
    foreach(row -> csv(io, values(row)...), scores)
end
record = Dict(
    "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
    "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
    "julia" => string(VERSION), "threads" => Threads.nthreads(), "blas_threads" => BLAS.get_num_threads(),
    "synthetic" => false, "environment_sha256" => environment_pin, "weather_sha256" => Geo.REGIONAL_SHA,
    "demography_sha256" => demography_pins, "target_training_observations_sha256" =>
        target_input.digests["training_observations_sha256"],
    "target_tuning_observations_sha256" => target_input.digests["tuning_observations_sha256"],
    "retained_training_observations_sha256" => retained_input.digests["training_observations_sha256"],
    "training_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
    "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
    "target" => target, "donor" => donor, "started_at_utc" => started, "finished_at_utc" => now(UTC),
    "calibration_configuration" => calibration, "calibration_configuration_sha256" => digest(calibration_path),
    "scores_sha256" => digest(score_path),
    "fits" => [merge(p.settings, Dict("scores" => Dict(pairs(s)))) for (p, s) in zip(predictions, scores)],
)
open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
print(read(score_path, String))
JULIA
OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02 julia --startup-file=no --threads=1 \
  --project=environments/pilot-profile "$REPLAY" \
  "$DEMOGRAPHY" "$RETAINED_TRAINING" "$TARGET_TRAINING" "$TARGET_TUNING" "$WEATHER" "$LEGACY" "$FITS" "$OUTPUT"
```

</details>

Run: 2026-12-19 16:00
