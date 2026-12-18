# Okinawa transfer after donor refits at common NB2 shapes

This empirical sensitivity advances the M4 comparison of blind and calibrated fold eligibility and scores. It adds two donor refits to the fixed-forecast shape comparison in #456. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Base PR](https://github.com/will-s-hart/rsv-seasonality/pull/456)

## Matched 2017 target scores

With model-specific trained NB2 shapes, Okinawa’s calibrated score favored linear weather by 141.26 log units after the blind score favored harmonics by 109.59. Sharing a shape in calibration and scoring removed that reversal in #456. Refitting each donor role at the other role’s shape preserved the common-shape ranking. The calibrated linear gain moved from −24.58 to −37.88 at shape 7.82488 and from −14.16 to −13.64 at shape 4.66377. Harmonics led in both scoring modes at both shared shapes, and every calibration multiplier was eligible.

Each gain is the linear score minus the harmonics score, on the same 52 complete native weeks.

| Japan NB2 shape and forecast | Blind harmonics | Blind linear | Blind gain | Calibrated harmonics | Calibrated linear | Calibrated gain |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Model-specific fit | −2,587.75 | −2,697.34 | −109.59 | −625.64 | −484.37 | +141.26 |
| 7.82488, original trajectories | −2,587.75 | −3,314.03 | −726.29 | −625.64 | −650.21 | −24.58 |
| 7.82488, refitted linear | −2,587.75 | −3,433.33 | −845.58 | −625.64 | −663.52 | −37.88 |
| 4.66377, original trajectories | −2,045.17 | −2,697.34 | −652.17 | −470.21 | −484.37 | −14.16 |
| 4.66377, refitted harmonics | −2,047.87 | −2,697.34 | −649.47 | −470.73 | −484.37 | −13.64 |

At the larger shape, the refit lowered linear’s blind score by 119.30 log units and its calibrated score by 13.30. At the smaller shape, the refit lowered the harmonic calibrated score by 0.52 log units. The reporting multiplier improved both absolute model scores in every scenario.

## Fit and calibration design

The eight starts per refit use seed 20261209 and the 1,000-iteration initial budget from the #432 hold-Okinawa recipes. Training uses the same 623 complete 2013–2016 weeks from Hokkaido, HHS Region 1 and HHS Region 5 under the baseline screen, sentinel-site exposure for Japan, US beta-binomial PCR, lag zero and an opening cap of 0.02. Each fitted model is reused at its own training-selected Japan shape and is refitted at the other model’s shape. The refit retains its response family and re-estimates its renewal parameters, reporting parameters and PCR concentration. Both shape values come from the saved training fits. [Fit settings and original records](https://github.com/will-s-hart/rsv-seasonality/pull/432)

The calibrated mode estimates one NB2 reporting multiplier per forecast on the same 207 complete Okinawa target weeks in 2013–2016 at the corresponding reporting shape. Both score modes use the same 52 complete 2017 Okinawa weeks. The fixed-forecast rows substitute the common shape during calibration and scoring. The constrained-refit rows also use it during training. Hokkaido remains the donor for each forecast. [Calibration rule](https://github.com/will-s-hart/rsv-seasonality/pull/411)

| Refit | Fixed NB2 shape | Training log likelihood | Selected maximum gradient | Seeded endpoints meeting gradient criterion before final polish |
| --- | ---: | ---: | ---: | ---: |
| Linear at harmonic shape | 7.824883762705518 | −2,506.25653 | `7.93e-6` | 0 of 8 |
| Harmonics at linear shape | 4.6637666660893276 | −2,358.06640 | `6.24e-5` | 6 of 8 |

Both selected refits met the `1e-4` gradient criterion. At the original fits’ saved parameters, the constrained and original parameterizations gave equal objectives and ForwardDiff directional derivatives. The reconstructed training objectives differed from the fit records by at most `9.1e-13`, and centered finite differences differed from ForwardDiff by at most `9.7e-7`. The scorer reconstructed the training likelihoods of all four saved fits and matched the prior native and fixed-forecast weekly masses exactly. All recalibrated log multipliers lay within the configured open interval (−4, 4).

The comparison stops at two constrained refits and one same-country target year. The experiment compares fitted trajectories at the two donor-derived shapes and leaves decisions on production settings and fit pins to Will and Torkel.

## Reproduction

Use Julia 1.12.6 with the pinned pilot-profile environment in a disposable checkout at #456 head `c13c85b1796c836ffa2755c3b8722b6cd5bb6d6b`. Set `REPORT` to an absolute path to this report from the PR branch and `OUTPUT` to a new scratch directory whose parent exists. Fetch commit `30f34f2d2d82c70e6ff343a759c42e9b98b9328f` from the project origin if it is unavailable in the checkout. The reproduction reuses its temporary fixed-shape patch and adapts its objective and derivative check to the retained fold. [Source patch and check](https://github.com/will-s-hart/rsv-seasonality/blob/30f34f2d2d82c70e6ff343a759c42e9b98b9328f/reports/2026-12-17_will_japan_common_shape_refits.md#reproduction)

Set `DEMOGRAPHY` and `WEATHER` to the staged daily inputs. Set `RETAINED_TRAINING` to the #432 baseline training export made with `--target JP-47`, and `TRAINING` and `TUNING` to the baseline training and tuning exports made with `--target none`. Set `SAVED_FITS` to #432’s `hold-okinawa` fit directory and `PREVIOUS_DISPERSION` to the fixed-forecast output directory used by #456. The fit program receives only the isolated retained training export. [Generating fit exports](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [Fixed-forecast reproduction](2026-12-18_will_same_country_calibration_robustness.md#reproduction)

<details>
<summary>Reproduction command</summary>

```sh
set -euo pipefail
export OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02
PARENT_REPORT=reports/2026-12-17_will_japan_common_shape_refits.md
PARENT_COMMIT=30f34f2d2d82c70e6ff343a759c42e9b98b9328f
mkdir "$OUTPUT"

extract() {
    awk -v section="<summary>$1</summary>" '
        $0 == section { selected = 1 }
        selected && /^```[a-z]+$/ { writing = 1; next }
        writing && /^```$/ { exit }
        writing { print }'
}

git show "$PARENT_COMMIT:$PARENT_REPORT" > "$OUTPUT/prior-method.md"
extract fixed-shape.patch < "$OUTPUT/prior-method.md" > "$OUTPUT/fixed-shape.patch"
extract check.jl < "$OUTPUT/prior-method.md" |
    sed 's/collect(IDS)/Geo.retained_locations("JP-47")/g' > "$OUTPUT/check.jl"
extract refit.jl < "$REPORT" > "$OUTPUT/refit.jl"
extract score.jl < "$REPORT" > "$OUTPUT/score.jl"

git apply --unidiff-zero "$OUTPUT/fixed-shape.patch"
trap 'git apply --unidiff-zero -R "$OUTPUT/fixed-shape.patch"' EXIT

julia --startup-file=no --threads=1 --project=environments/pilot-profile \
    "$OUTPUT/check.jl" "$DEMOGRAPHY" "$RETAINED_TRAINING" "$WEATHER" "$SAVED_FITS" \
    "$OUTPUT/objective-check.toml"
for role in harmonic linear; do
    julia --startup-file=no --threads=1 --project=environments/pilot-profile \
        "$OUTPUT/refit.jl" "$DEMOGRAPHY" "$RETAINED_TRAINING" "$WEATHER" "$SAVED_FITS" \
        "$OUTPUT/$role-refit" "$role"
done
julia --startup-file=no --threads=1 --project=environments/pilot-profile \
    "$OUTPUT/score.jl" "$DEMOGRAPHY" "$RETAINED_TRAINING" "$TRAINING" "$TUNING" "$WEATHER" \
    "$SAVED_FITS" "$OUTPUT" "$PREVIOUS_DISPERSION" "$OUTPUT/fixed-shape.patch" "$OUTPUT/comparison"
```

</details>

<details>
<summary>refit.jl</summary>

```julia
include(joinpath(pwd(), "scripts", "pilot_tuning_score.jl"))

function refit_at_common_shape(demography, training, weather, saved_fits, output, role)
    @assert role in ("harmonic", "linear")
    other_role = role == "harmonic" ? "linear" : "harmonic"
    config(model) = read_training_fit_configuration(joinpath(ROOT, "configs", "frozen",
                                                              "$model-hold-okinawa.toml"))
    original = read_pilot_tuning_fit(joinpath(saved_fits, role); expected_config=config(role))
    other = read_pilot_tuning_fit(joinpath(saved_fits, other_role); expected_config=config(other_role))
    recipe = original.fit_record
    @assert recipe["lag_days"] == 0 && recipe["history_max"] == 0.02
    @assert recipe["japan_law"] == "nb2_offset" && recipe["pcr_law"] == "beta_binomial"
    @assert recipe["locations"] == collect(Geo.retained_locations("JP-47"))
    @assert recipe["training_observations_sha256"] == digest(training)
    @assert recipe["seed"] == 20261209 && recipe["starts"] == 8
    inputs = RetainedObservationFiles(demography, training, nothing)
    shape = other.parameters["japan_nb2_shape"]
    run_training_fit(inputs, weather, output; variant=recipe["variant"], japan_law=recipe["japan_law"],
        pcr_law=recipe["pcr_law"], lag=recipe["lag_days"], locations=recipe["locations"],
        starts=recipe["starts"], iterations=recipe["maximum_iterations"], seed=recipe["seed"],
        screen=recipe["screen"], history_max=recipe["history_max"], fixed_japan_shape=shape)
end

BLAS.set_num_threads(1)
refit_at_common_shape(ARGS...)
```

</details>

<details>
<summary>score.jl</summary>

```julia
include(joinpath(pwd(), "scripts", "pilot_blind_predictions.jl"))
include(joinpath(pwd(), "scripts", "pilot_target_calibration.jl"))

const TARGET = "JP-47"
const DONOR = "JP-01"
const MODELS = ("harmonic", "linear")
const RETAINED = Geo.retained_locations(TARGET)

function checked_forecast(directory, model, retained_panel, predictor, exposure, retained_digest;
                          expected_config=nothing)
    (; fit_record, parameters) = read_pilot_tuning_fit(directory; expected_config)
    @assert blind_fit_role(fit_record, RETAINED) == (model == "harmonic" ? "baseline" : "comparison")
    @assert fit_record["history_max"] == HISTORY_MAX == 0.02
    @assert fit_record["starts"] == length(fit_record["start_diagnostics"]) == 8
    @assert fit_record["training_observations_sha256"] == retained_digest
    @assert fit_record["weather_sha256"] == Geo.REGIONAL_SHA
    @assert fit_record["weather_mean"] == vec(predictor.reference.centre)
    @assert fit_record["weather_sd"] == vec(predictor.reference.scale)
    shape = parameters["japan_nb2_shape"]
    concentration = parameters["pcr_concentration"]
    if expected_config === nothing
        @assert fit_record["fixed_japan_shape"] == shape
    end
    training_panel = training_fit_panel(retained_panel, fit_record["variant"];
                                        reference=predictor.reference.standardised)
    @assert sum(length(row.rows) for row in training_panel) == 623
    @assert all(row -> row.demography_sha256 == fit_record["demography_sha256"][row.id], training_panel)
    training_log_likelihood = sum(training_panel) do row
        prediction = fixed_fit_predictions(row, parameters, fit_record)
        @assert population_balance_error(prediction.trajectory, row.demo) < 1e-10
        sum(exact_training_mass(observation, mean, (; shape, concentration))
            for (observation, mean) in zip(row.observations, prediction.means))
    end
    selected = fit_record["selected_fit"]
    @assert isapprox(training_log_likelihood, selected["log_likelihood"]; atol=1e-6, rtol=0)
    @assert isapprox(-training_log_likelihood, selected["objective"]; atol=1e-6, rtol=0)
    model_row = only(training_fit_panel([predictor.row], fit_record["variant"]))
    target_prediction = fixed_fit_predictions(model_row, parameters, fit_record;
                                               site_counts=exposure, fitted_location=DONOR)
    @assert population_balance_error(target_prediction.trajectory, model_row.demo) < 1e-10
    pins = Dict("run_sha256" => digest(joinpath(directory, "run.toml")),
                "parameters_sha256" => digest(joinpath(directory, "parameters.toml")),
                "variant" => fit_record["variant"], "selected_fit" => selected,
                "reconstructed_log_likelihood" => training_log_likelihood,
                "shape" => shape, "concentration" => concentration,
                "start_diagnostics" => fit_record["start_diagnostics"])
    return (; means=target_prediction.means, shape, pins)
end

function calibrated_scores(observations, means, shape, training, tuning, configuration)
    laws = NB2.(means, shape)
    bounds = Tuple(configuration["log_bounds"])
    tol = configuration["score_atol"]
    blind = observation_loglikelihood.(observations[tuning], laws[tuning])
    calibration = PilotTargetCalibration.fit_multiplier(observations[training], laws[training];
                                                          log_bounds=bounds, score_atol=tol)
    logm = calibration.log_multiplier
    @assert first(bounds) < logm < last(bounds)
    @assert calibration.log_likelihood >= total_loglikelihood(observations[training], laws[training])
    adjusted = scale_observation.(laws[tuning], exp(logm))
    return (; blind, calibrated=observation_loglikelihood.(observations[tuning], adjusted),
            logm, calibration_log_likelihood=calibration.log_likelihood)
end

function score_okinawa(demography, retained_training, training, tuning, weather_file, saved,
                       refits, prior, patch, output)
    @assert !ispath(output)
    started = now(UTC)
    weather = Geo.read_weather(weather_file)
    retained_input = fit_observations(RetainedObservationFiles(demography, retained_training, nothing),
                                      "baseline", RETAINED)
    retained_panel, reference = build_pilot_panel(retained_input, weather, 0, RETAINED)
    target_input = fit_observations(RetainedObservationFiles(demography, training, tuning),
                                    "baseline", IDS; tuning=true)
    rows = filter(row -> row["location_id"] == TARGET, target_input.rows)
    calibration_weeks = findall(row -> row["strict_period"] == "train", rows)
    tuning_weeks = findall(row -> row["strict_period"] == "tune", rows)
    @assert length(calibration_weeks) == 207 && length(tuning_weeks) == 52
    exposure = [parse(Int, row["denominator"]) for row in rows]
    observations = [JapanObservation(parse(Int, row["count"]), SentinelSites(n, ReportingUnknown))
                    for (row, n) in zip(rows, exposure)]
    days = Geo.opening(TARGET):Day(1):Date(last(rows)["week_end"])
    weeks = [parse(Int, row["first_model_day"]):parse(Int, row["last_model_day"]) for row in rows]
    row = pilot_predictor_row(TARGET, days, weeks, weather, reference, 0, demography)
    forecast = Dict()
    retained_digest = digest(retained_training)
    for model in MODELS
        config = read_training_fit_configuration(joinpath(ROOT, "configs", "frozen", "$model-hold-okinawa.toml"))
        forecast[model] = checked_forecast(joinpath(saved, model), model, retained_panel,
                                           (; row, reference), exposure, retained_digest;
                                           expected_config=config)
        forecast["$model-refit"] = checked_forecast(joinpath(refits, "$model-refit"), model,
                                                     retained_panel, (; row, reference), exposure,
                                                     retained_digest)
    end
    upper, lower = (forecast[model].shape for model in MODELS)
    @assert upper == forecast["linear-refit"].shape && lower == forecast["harmonic-refit"].shape
    scenarios = (("own", MODELS, (upper, lower)),
                 ("shared_harmonic", MODELS, (upper, upper)),
                 ("shared_linear", MODELS, (lower, lower)),
                 ("refit_harmonic_shape", ("harmonic", "linear-refit"), (upper, upper)),
                 ("refit_linear_shape", ("harmonic-refit", "linear"), (lower, lower)))
    config_path = joinpath(ROOT, "configs", "frozen", "calibration-okinawa.toml")
    calibration = TOML.parsefile(config_path)
    @assert calibration["target"] == TARGET && calibration["screen"] == "baseline"
    prior_path = joinpath(prior, "weeks.csv")
    prior_record = TOML.parsefile(joinpath(prior, "run.toml"))
    @assert digest(prior_path) == prior_record["weekly_scores_sha256"]
    @assert all(prior_record[key] == value for (key, value) in target_input.digests)
    prior_rows = filter(row -> row["target"] == TARGET, plain_csv(read(prior_path, String)))
    prior_by_scenario = Dict((scenario, model) => filter(r -> r["scenario"] == scenario &&
                            r["model"] == model, prior_rows)
                             for (scenario, _, _) in scenarios[1:3] for model in MODELS)
    week_keys = [(rows[i]["week_start"], rows[i]["week_end"]) for i in tuning_weeks]
    totals = []
    masses = []
    prior_differences = Float64[]
    for (scenario, roles, shapes) in scenarios, (model, role, shape) in zip(MODELS, roles, shapes)
        scores = calibrated_scores(observations, forecast[role].means, shape, calibration_weeks,
                                   tuning_weeks, calibration)
        if haskey(prior_by_scenario, (scenario, model))
            previous = prior_by_scenario[scenario, model]
            @assert [(row["week_start"], row["week_end"]) for row in previous] == week_keys
            for mode in ("blind", "calibrated")
                actual = getproperty(scores, Symbol(mode))
                append!(prior_differences, abs.(actual .- [parse(Float64, row[mode]) for row in previous]))
            end
        end
        push!(totals, (scenario, model, role, shape, length(calibration_weeks), length(tuning_weeks),
                      scores.logm, scores.calibration_log_likelihood, sum(scores.blind), sum(scores.calibrated)))
        for ((start, stop), blind, adjusted) in zip(week_keys, scores.blind, scores.calibrated)
            push!(masses, (scenario, model, start, stop, blind, adjusted))
        end
    end
    @assert maximum(prior_differences) <= 1e-9
    mkdir(output)
    open(joinpath(output, "scores.csv"), "w") do io
        csv(io, "scenario", "model", "forecast_fit", "shape", "calibration_weeks", "tuning_weeks",
            "log_multiplier", "calibration_log_likelihood", "blind", "calibrated")
        foreach(row -> csv(io, row...), totals)
    end
    open(joinpath(output, "weeks.csv"), "w") do io
        csv(io, "scenario", "model", "week_start", "week_end", "blind", "calibrated")
        foreach(row -> csv(io, row...), masses)
    end
    run_record = Dict("commit" => readchomp(`git -C $ROOT rev-parse HEAD`), "julia" => string(VERSION),
        "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
        "diff_sha256" => bytes2hex(SHA.sha256(read(`git -C $ROOT diff -- scripts/pilot_training_fit.jl`))),
        "local_training_patch_sha256" => digest(patch), "synthetic" => false, "screen" => "baseline",
        "started_at_utc" => started, "finished_at_utc" => now(UTC), "target" => TARGET, "donor" => DONOR,
        "environment_sha256" => digest(joinpath(ROOT, "environments", "pilot-profile", "Manifest.toml")),
        "weather_sha256" => Geo.REGIONAL_SHA, "target_demography_sha256" => row.demography_sha256,
        "retained_training_observations_sha256" => retained_digest, target_input.digests...,
        "calibration" => calibration, "calibration_config_sha256" => digest(config_path),
        "calibration_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
        "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
        "prior_weekly_scores_sha256" => digest(prior_path), "prior_max_weekly_difference" => maximum(prior_differences),
        "scores_sha256" => digest(joinpath(output, "scores.csv")), "weeks_sha256" => digest(joinpath(output, "weeks.csv")),
        "forecasts" => Dict(role => fit.pins for (role, fit) in forecast))
    open(io -> TOML.print(io, run_record; sorted=true), joinpath(output, "run.toml"), "w")
end

BLAS.set_num_threads(1)
score_okinawa(ARGS...)
```

</details>

The command writes the two timed training records, the numerical objective check, and `comparison/` with the 2017 score tables and fit, input and temporary-patch digests.
