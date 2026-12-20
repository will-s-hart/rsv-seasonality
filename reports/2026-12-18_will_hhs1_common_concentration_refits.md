# HHS Region 1 transfer after donor refits at a common PCR concentration

This empirical sensitivity advances the M4 scores and calibration interpretation for one same-country transfer fold. It follows the fixed-forecast Region 1 comparison in #456 and stacks on the analogous Okinawa donor refit in #464. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Fixed-forecast comparison](https://github.com/will-s-hart/rsv-seasonality/pull/456) · [Stack base](https://github.com/will-s-hart/rsv-seasonality/pull/464)

## Matched 2017 target scores

The small 2017 calibrated reversal at the lower common PCR concentration disappeared after refitting harmonics. The linear gain moved from +0.21 log units with fixed forecasts to −0.51 after the refit, while blind scores continued to favor harmonics. At the higher common concentration, harmonics retained its calibrated lead. Both models qualified for calibration at both common concentrations.

Each gain is the linear score minus harmonics on 52 matched complete native weeks.

| PCR concentration and forecast | Blind harmonics | Blind linear | Blind gain | Calibrated harmonics | Calibrated linear | Calibrated gain |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Model-specific fits | −172.84 | −191.56 | −18.72 | −241.84 | −226.58 | +15.26 |
| 134.61088, original trajectories | −172.84 | −199.20 | −26.36 | −241.84 | −244.24 | −2.40 |
| 134.61088, refitted linear | −172.84 | −198.68 | −25.84 | −241.84 | −244.19 | −2.35 |
| 91.67035, original trajectories | −172.40 | −191.56 | −19.17 | −226.79 | −226.58 | +0.21 |
| 91.67035, refitted harmonics | −172.37 | −191.56 | −19.19 | −226.07 | −226.58 | −0.51 |

At the lower concentration, the harmonic refit improved its calibrated score by 0.72 log units with the linear score fixed. Calibration lowered both absolute 2017 scores in every row.

## Fit and calibration design

Each model reuses its fitted trajectory at its own training-selected PCR concentration and refits at the other model’s concentration. Hokkaido, Okinawa and HHS Region 5 supply the same 622 complete 2013–2016 training weeks for each of the eight-start refits. The fit recipes keep the baseline screen, sentinel-site exposure for Japan, the Japan NB2 shape fitted, beta-binomial PCR, zero weather lag, a 0.02 opening cap, seed 20261209 and the 1,000-iteration initial budget. The refits re-estimate the other parameters under the common PCR concentration. HHS Region 5 remains the target’s same-country donor. [Configured fit settings and outputs](https://github.com/will-s-hart/rsv-seasonality/pull/432)

Each calibrated forecast estimates one PCR odds multiplier on the same 208 complete 2013–2016 HHS Region 1 target weeks. The closed calibration solver uses log bounds [−4, 4] and a `1e-6` log-likelihood tolerance. The native weeks and exposures are shared across all blind and calibrated cases. The fixed-forecast rows share concentration during calibration and scoring. The constrained-refit rows also share it during training. [Approved calibration settings](https://github.com/will-s-hart/rsv-seasonality/pull/411)

| Refit | Fixed PCR concentration | Selected training log likelihood | Selected maximum gradient | Selected endpoint |
| --- | ---: | ---: | ---: | --- |
| Linear at harmonic concentration | 134.6108751652468 | −2,799.64140 | `3.13e-7` | Eight starts with final polish |
| Harmonics at linear concentration | 91.67034841015023 | −2,613.54156 | `6.19e-6` | Saved-point warm start with final polish |

The eight-start harmonic refit had a maximum gradient of `2.31e-4`, above the `1e-4` cutoff. The saved-point warm run gave an objective within `3e-11` of the eight-start endpoint and met the cutoff. The linear refit qualified after the original final polish. Both selected likelihoods improved on the corresponding feasible points that changed concentration at the original fitted parameters.

The fixed-concentration objective reconstructed the two original saved objectives within `2.4e-12` log units. With the alternate concentrations, ForwardDiff directional derivatives agreed exactly between the fixed and unrestricted parameterizations, and centered finite differences agreed within `1.8e-6`. The scoring replay reconstructed all four training likelihoods and matched the previous native and fixed-forecast weekly scores exactly. The largest gap to the likelihood upper bound across the ten target calibrations was `5.88e-7` log units.

The comparison covers two training-derived concentration anchors and one target tuning year. Will and Torkel own the production fit pins and eligibility decisions.

## Reproduction

Use Julia 1.12.6 with the pinned pilot-profile environment in a disposable checkout at #464 head `9955b9af74c684ec7a6c5bd01b84cf2488efdc21`. Set `REPORT` to an absolute path to this report from the PR branch and `OUTPUT` to a new scratch directory whose parent exists. Fetch commit `16344097a4477074dfff875c1d2891873553a97a` from the project origin if it is unavailable locally. The command uses its temporary concentration patch and adapts the training and numerical check blocks to the Region 1-held fold. [Source refit recipe](https://github.com/will-s-hart/rsv-seasonality/blob/16344097a4477074dfff875c1d2891873553a97a/reports/2026-12-18_will_us_common_concentration_refits.md#reproduction)

Set `DEMOGRAPHY` and `WEATHER` to the staged daily inputs. Set `RETAINED_TRAINING` to the #432 baseline training export with `--target hhs1`, and `TRAINING` and `TUNING` to the separate baseline training and tuning exports made with `--target none`. Set `SAVED_FITS` to #432’s `hold-hhs1` fit directory and `PREVIOUS_DISPERSION` to the fixed-forecast output directory from #456. The fit program receives only the isolated retained training export. The warm alternative is evaluated only when an eight-start endpoint misses the gradient cutoff or its objective is worse than the feasible saved point by more than `1e-6`. [Generating fit exports](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [Fixed-forecast reproduction](2026-12-18_will_same_country_calibration_robustness.md#reproduction)

<details>
<summary>Reproduction command</summary>

```sh
set -euo pipefail
export OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02
PARENT_REPORT=reports/2026-12-18_will_us_common_concentration_refits.md
PARENT_COMMIT=16344097a4477074dfff875c1d2891873553a97a
mkdir "$OUTPUT"

extract() {
    awk -v section="<summary>$1</summary>" '
        $0 == section { selected = 1 }
        selected && /^```[a-z]+$/ { writing = 1; next }
        writing && /^```$/ { exit }
        writing { print }'
}

git show "$PARENT_COMMIT:$PARENT_REPORT" > "$OUTPUT/prior-method.md"
extract fixed-concentration.patch < "$OUTPUT/prior-method.md" > "$OUTPUT/fixed-concentration.patch"
extract check.jl < "$OUTPUT/prior-method.md" |
    sed 's/collect(IDS)/Geo.retained_locations("hhs1")/g' > "$OUTPUT/check.jl"
extract refit.jl < "$OUTPUT/prior-method.md" |
    sed -e 's/collect(IDS)/collect(Geo.retained_locations("hhs1"))/' \
        -e 's/(role == "harmonic" ? 24 : 8)/8/' > "$OUTPUT/refit.jl"
extract warm.jl < "$OUTPUT/prior-method.md" > "$OUTPUT/warm.jl"
extract score.jl < "$REPORT" > "$OUTPUT/score.jl"

git apply --unidiff-zero "$OUTPUT/fixed-concentration.patch"
trap 'git apply --unidiff-zero -R "$OUTPUT/fixed-concentration.patch"' EXIT

julia --startup-file=no --threads=1 --project=environments/pilot-profile \
    "$OUTPUT/check.jl" "$DEMOGRAPHY" "$RETAINED_TRAINING" "$WEATHER" "$SAVED_FITS" \
    "$OUTPUT/objective-check.toml"
for role in harmonic linear; do
    julia --startup-file=no --threads=1 --project=environments/pilot-profile \
        "$OUTPUT/refit.jl" "$DEMOGRAPHY" "$RETAINED_TRAINING" "$WEATHER" "$SAVED_FITS" \
        "$OUTPUT/$role-seeded" "$role"
done


for role in harmonic linear; do
    fit_needed=$(python3 - "$OUTPUT" "$role" <<'PY'
import pathlib
import sys
import tomllib

out, role = pathlib.Path(sys.argv[1]), sys.argv[2]
with (out / 'objective-check.toml').open('rb') as stream:
    reference = tomllib.load(stream)['fits'][role]['alternate_concentration_saved_means_objective']
with (out / f'{role}-seeded' / 'run.toml').open('rb') as stream:
    selected = tomllib.load(stream)['selected_fit']
print('yes' if not selected['converged'] or selected['objective'] > reference + 1e-6 else 'no')
PY
    )
    if [ "$fit_needed" = yes ]; then
        julia --startup-file=no --threads=1 --project=environments/pilot-profile \
            "$OUTPUT/warm.jl" "$DEMOGRAPHY" "$RETAINED_TRAINING" "$WEATHER" "$SAVED_FITS/$role" \
            "$OUTPUT/$role-seeded" "$OUTPUT/$role-warm"
        ln -s "$role-warm" "$OUTPUT/$role-refit"
    else
        ln -s "$role-seeded" "$OUTPUT/$role-refit"
    fi
done

julia --startup-file=no --threads=1 --project=environments/pilot-profile \
    "$OUTPUT/score.jl" "$DEMOGRAPHY" "$RETAINED_TRAINING" "$TRAINING" "$TUNING" "$WEATHER" \
    "$SAVED_FITS" "$OUTPUT" "$PREVIOUS_DISPERSION" "$OUTPUT/fixed-concentration.patch" "$OUTPUT/comparison"
```

</details>

<details>
<summary>score.jl</summary>

```julia
include(joinpath(pwd(), "scripts", "pilot_blind_predictions.jl"))
include(joinpath(pwd(), "scripts", "pilot_target_calibration.jl"))

const TARGET = "hhs1"
const DONOR = "hhs5"
const MODELS = ("harmonic", "linear")
const RETAINED = Geo.retained_locations(TARGET)

function checked_forecast(directory, model, retained_panel, predictor, exposure, retained_digest;
                          expected_config=nothing)
    (; fit_record, parameters) = read_pilot_tuning_fit(directory; expected_config)
    @assert blind_fit_role(fit_record, RETAINED) == (model == "harmonic" ? "baseline" : "comparison")
    @assert fit_record["history_max"] == HISTORY_MAX == 0.02
    if haskey(fit_record, "warm_start_objective")
        @assert fit_record["starts"] == length(fit_record["start_diagnostics"]) == 1
    else
        @assert fit_record["starts"] == length(fit_record["start_diagnostics"]) == 8
    end
    @assert fit_record["training_observations_sha256"] == retained_digest
    @assert fit_record["weather_sha256"] == Geo.REGIONAL_SHA
    @assert fit_record["weather_mean"] == vec(predictor.reference.centre)
    @assert fit_record["weather_sd"] == vec(predictor.reference.scale)
    shape = parameters["japan_nb2_shape"]
    concentration = parameters["pcr_concentration"]
    if expected_config === nothing
        @assert fit_record["fixed_pcr_concentration"] == concentration
    end
    training_panel = training_fit_panel(retained_panel, fit_record["variant"];
                                        reference=predictor.reference.standardised)
    @assert sum(length(row.rows) for row in training_panel) == 622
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
                                               fitted_location=DONOR)
    @assert population_balance_error(target_prediction.trajectory, model_row.demo) < 1e-10
    pins = Dict("run_sha256" => digest(joinpath(directory, "run.toml")),
                "parameters_sha256" => digest(joinpath(directory, "parameters.toml")),
                "variant" => fit_record["variant"], "selected_fit" => selected,
                "reconstructed_log_likelihood" => training_log_likelihood,
                "shape" => shape, "concentration" => concentration,
                "start_diagnostics" => fit_record["start_diagnostics"])
    probabilities = conditional_test_positivity.(target_prediction.means, exposure)
    return (; probabilities, concentration, pins)
end

function calibrated_scores(observations, probabilities, concentration, training, tuning, configuration)
    laws = BetaBinomialPositivity.(probabilities, concentration)
    bounds = Tuple(configuration["log_bounds"])
    tol = configuration["score_atol"]
    blind = observation_loglikelihood.(observations[tuning], laws[tuning])
    calibration = PilotTargetCalibration.fit_multiplier(observations[training], laws[training];
                                                          log_bounds=bounds, score_atol=tol)
    logm = calibration.log_multiplier
    @assert first(bounds) <= logm <= last(bounds)
    certified_gap = calibration.log_likelihood_upper_bound - calibration.log_likelihood
    @assert 0 <= certified_gap <= tol
    @assert calibration.log_likelihood >= total_loglikelihood(observations[training], laws[training])
    adjusted = scale_beta_binomial_odds.(laws[tuning], logm)
    return (; blind, calibrated=observation_loglikelihood.(observations[tuning], adjusted),
            logm, certified_gap, calibration_log_likelihood=calibration.log_likelihood)
end

function score_region1(demography, retained_training, training, tuning, weather_file, saved,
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
    @assert length(calibration_weeks) == 208 && length(tuning_weeks) == 52
    exposure = [parse(Int, row["denominator"]) for row in rows]
    observations = [USObservation(PCR, parse(Int, row["count"]), ReportedTests(PCR, n))
                    for (row, n) in zip(rows, exposure)]
    days = Geo.opening(TARGET):Day(1):Date(last(rows)["week_end"])
    weeks = [parse(Int, row["first_model_day"]):parse(Int, row["last_model_day"]) for row in rows]
    row = pilot_predictor_row(TARGET, days, weeks, weather, reference, 0, demography)
    forecast = Dict()
    retained_digest = digest(retained_training)
    for model in MODELS
        config = read_training_fit_configuration(joinpath(ROOT, "configs", "frozen", "$model-hold-hhs1.toml"))
        forecast[model] = checked_forecast(joinpath(saved, model), model, retained_panel,
                                           (; row, reference), exposure, retained_digest;
                                           expected_config=config)
        forecast["$model-refit"] = checked_forecast(joinpath(refits, "$model-refit"), model,
                                                     retained_panel, (; row, reference), exposure,
                                                     retained_digest)
    end
    upper, lower = (forecast[model].concentration for model in MODELS)
    @assert upper == forecast["linear-refit"].concentration && lower == forecast["harmonic-refit"].concentration
    scenarios = (("own", MODELS, (upper, lower)),
                 ("shared_harmonic", MODELS, (upper, upper)),
                 ("shared_linear", MODELS, (lower, lower)),
                 ("refit_harmonic_concentration", ("harmonic", "linear-refit"), (upper, upper)),
                 ("refit_linear_concentration", ("harmonic-refit", "linear"), (lower, lower)))
    config_path = joinpath(ROOT, "configs", "frozen", "calibration-hhs1.toml")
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
    for (scenario, roles, concentrations) in scenarios, (model, role, concentration) in zip(MODELS, roles, concentrations)
        scores = calibrated_scores(observations, forecast[role].probabilities, concentration, calibration_weeks,
                                   tuning_weeks, calibration)
        if haskey(prior_by_scenario, (scenario, model))
            previous = prior_by_scenario[scenario, model]
            @assert [(row["week_start"], row["week_end"]) for row in previous] == week_keys
            for mode in ("blind", "calibrated")
                actual = getproperty(scores, Symbol(mode))
                append!(prior_differences, abs.(actual .- [parse(Float64, row[mode]) for row in previous]))
            end
        end
        push!(totals, (scenario, model, role, concentration, length(calibration_weeks), length(tuning_weeks),
                      scores.logm, scores.certified_gap, scores.calibration_log_likelihood, sum(scores.blind), sum(scores.calibrated)))
        for ((start, stop), blind, adjusted) in zip(week_keys, scores.blind, scores.calibrated)
            push!(masses, (scenario, model, start, stop, blind, adjusted))
        end
    end
    @assert maximum(prior_differences) <= 1e-9
    mkdir(output)
    open(joinpath(output, "scores.csv"), "w") do io
        csv(io, "scenario", "model", "forecast_fit", "concentration", "calibration_weeks", "tuning_weeks",
            "log_multiplier", "certified_gap", "calibration_log_likelihood", "blind", "calibrated")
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
score_region1(ARGS...)
```

</details>

The command writes the seeded refits, the selected warm alternative when needed, the numerical objective check and the matched score tables under `comparison/`. The run records give the objective, gradient and source and input digests for review.
