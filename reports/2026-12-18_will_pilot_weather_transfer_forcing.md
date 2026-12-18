# Region 5 transfer scores and daily forcing on pilot weather

Synthetic. On three training draws on pilot weather, the shared-neural fit recovered the daily forcing most closely and had the highest mean calibrated score in Region 5. The calibrated win counts were 1,689, 1,957 and 1,336 out of 2,000 redraws per training draw. Linear weather had the highest mean blind score on draw 3. This comparison advances interpretation of the blind and calibrated score item of the M4 freeze proposal. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

## Region 5 transfer results

Scores are Monte Carlo means of summed weekly log predictive mass. A win means the fit had the highest score on that redraw among eligible candidates. Lower forcing error means the trajectory’s centred seasonal forcing was closer to the teacher's on the scored days.

| Training draw | Model | Maximum gradient | Daily forcing RMSE | Mean blind score | Mean calibrated score | Blind wins | Calibrated wins |
| ---: | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | Harmonics | `5.08e-07` | 0.22553 | -289.33 | -271.88 | 0 | 0 |
| 1 | Linear | `3.58e-08` | 0.22397 | -271.67 | -252.33 | 40 | 311 |
| 1 | Shared neural | `9.11e-09` | 0.06126 | -265.36 | -248.38 | 1,960 | 1,689 |
| 2 | Harmonics | `6.63e-06` | 0.22900 | -297.49 | -272.34 | 0 | 0 |
| 2 | Linear | `1.60e-08` | 0.22409 | -283.59 | -255.31 | 40 | 43 |
| 2 | Shared neural | `2.39e-09` | 0.02582 | -277.74 | -249.25 | 1,960 | 1,957 |
| 3 | Harmonics | `2.08e-10` | 0.22849 | -298.56 | -274.79 | 0 | 0 |
| 3 | Linear | `6.50e-11` | 0.22402 | -277.64 | -251.96 | 1,411 | 664 |
| 3 | Shared neural | `7.03e-05` | 0.03219 | -280.66 | -250.34 | 589 | 1,336 |

Calibration changed the winner in 271, 31 and 753 of 2,000 redraws per training draw. On draw 3, linear weather led the shared-neural fit by 3.02 log units when blind. After calibration, shared neural led by 1.62 log units. Its daily forcing error ranged from 0.02582 to 0.06126 across the three draws. Both other fits had errors above 0.22 on every draw. The constructed Midwest comparison found disagreement between the best mean calibrated score and the smallest forcing error in two draws. The pilot-design experiment and constructed experiment use different teachers, exposure histories and candidate sets. [Constructed-weather results](2026-12-18_torkel_codex.md#synthetic-results)

## Design and checks

The teacher is the four-unit shared neural fit with L2 0.1 from M2 and M3. Its training gradient was `6.25e-5`. The simulator uses the pinned daily pilot weather and demography, complete native weeks, and the recorded sentinel sites or PCR tests. It generates Japan NB2 reports with shape 9.891 and US beta-binomial positives with concentration 108.446. The generating response is shared across all four locations, with the saved location-specific renewal and reporting parameters. All newly fitted, calibrated and scored observations are synthetic. [Teacher and pilot positive control](../reports/2026-12-15_will_pilot_four_unit_recovery.md)

Harmonics, linear weather and shared neural weather each fit 622 complete 2013–2016 weeks from Hokkaido, Okinawa and Region 1. The proposed Region 5 holdout configuration supplies 24 seeded harmonic starts and eight starts for each weather model. The fits use zero lag and the equally weighted retained-location weather reference. The neural fit uses four units with L2 0.1. Region 5 predictions apply Region 1’s fitted opening, transmission, reporting and dispersion parameters to Region 5's calendar, exposure, demography and weather. Calibration estimates one log odds multiplier on the 208 Region 5 training weeks, with closed bounds `[-4, 4]` and a log-likelihood tolerance of `1e-6`. [Same-country transfer and calibration rules](../configs/frozen/README.md)

Each training draw has 2,000 independent redraws of the 52 complete 2017 target weeks. Within each redraw, all candidate fits receive the same counts. The fits and multipliers are fixed across those redraws. We compare the mean and the frequency of the highest summed log predictive mass. A fit enters both blind and calibrated rankings if its maximum absolute gradient is at most `1e-4` and its calibration qualifies. The daily error is the root mean squared difference between the fitted and true log reproduction forcing, after centring each separately over the 364 scored days. For harmonics, the fitted annual and semiannual terms define the forcing. This comparison concerns the forcing on target weather and native calendar days. [Constructed-weather method](2026-12-18_torkel_codex.md)

The isolated design reconstruction reproduced all 1,038 native keys, exposures and generated counts from a saved M3 positive-control replicate. A replay of draws 2 and 3 from the saved fit parameters reproduced their forcing errors, both mean scores and every win count. The focused transfer suites passed 149 checks. The pilot run checks the population balance, the fitted training objective, the common native keys and the calibrated likelihood against the selected multiplier. All nine selected fits met the gradient criterion and all Region 5 calibrations qualified. The 2,000 repeats represent observation noise at each fixed fit. Variation across training samples is represented by three predetermined draws on one target and one generating response.

## Reproduction

Run Julia 1.12.6 with the pinned profile environment at `91bcf5de5c1c9a8547a180bf198cba39c42aa04c`. Set `DEMOGRAPHY` and `WEATHER` to the pinned daily inputs, `TRAINING` and `TUNING` to the isolated all-location baseline exports for 2013–2016 and 2017, `TEACHER` to the generating fit directory, and `OUTPUT` to a new scratch directory. The script checks the fit and export digests, the teacher’s scaling and the demography. It uses zero counts while reconstructing the exposure design prior to generating synthetic observations. The first draw used the original pinned-bundle exporter to obtain the training and tuning design. Draws 2 and 3 used the isolated exports shown here. [Pilot inputs and exports](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [Shared-neural fit](https://github.com/will-s-hart/rsv-seasonality/pull/408) · [Positive-control generation](../reports/2026-12-15_will_pilot_four_unit_recovery.md#reproduction)

<details>
<summary>Generate the synthetic draws, fit the retained models and score Region 5</summary>

```sh
set -eu
mkdir "$OUTPUT"
export OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02
cat > "$OUTPUT/transfer.jl" <<'JULIA'
include(joinpath(pwd(), "scripts", "synthetic_transfer_summary.jl"))
BLAS.set_num_threads(1)

const TARGET = "hhs5"
const CANDIDATES = ("harmonic", "linear", "shared")
const REPEATS = 2000
const TEACHER_RUN_SHA = "4b4679e3719a1f0d5153e9af4d85e7cddf955fc34887f15c9c80f6d9a3b7424e"
const TEACHER_PARAMS_SHA = "083b8080c6cf95fd26006a80a15d1f6d14bd71458ddc90d1178cd1c88079409c"

demography, training, tuning, weather, teacher_dir, output, draw_text = ARGS
draw = parse(Int, draw_text)
@assert draw in 1:3 && !ispath(output)
started = now(UTC)
teacher_run, teacher_params = joinpath.(Ref(teacher_dir), ("run.toml", "parameters.toml"))
@assert digest(teacher_run) == TEACHER_RUN_SHA && digest(teacher_params) == TEACHER_PARAMS_SHA
fit_record, parameters = read_pilot_tuning_fit(teacher_dir)
inputs = fit_observations(RetainedObservationFiles(demography, training, tuning),
                          "baseline", IDS; tuning=true)
@assert inputs.digests["training_observations_sha256"] == "5492a9dfd3a95920f1c30e285c700fe51eb44b30e9d5b6d6aa5638540ecabdae"
@assert inputs.digests["tuning_observations_sha256"] == "582eff6c2df2f93f0093fad6c29592219becc75138f24b5763725aca6c3407e9"
design_rows = [merge(row, Dict("count" => "0")) for row in inputs.rows]
teacher_panel, reference = build_pilot_panel((; inputs..., rows=design_rows),
                                             Geo.read_weather(weather), 0, IDS; tuning=true)
@assert fit_record["weather_sha256"] == Geo.REGIONAL_SHA
@assert vec(reference.centre) ≈ fit_record["weather_mean"] && vec(reference.scale) ≈ fit_record["weather_sd"]
@assert all(row -> row.demography_sha256 == fit_record["demography_sha256"][row.id], teacher_panel)
teacher_panel = training_fit_panel(teacher_panel, "shared_neural";
                                   hidden_units=4, reference=reference.standardised)
fit = (; fit_record, parameters, panel=teacher_panel, observation_digests=inputs.digests)
@assert fit.fit_record["variant"] == "shared_neural" && fit.fit_record["hidden_units"] == 4
@assert fit.fit_record["l2_penalty"] == 0.1 && fit.fit_record["lag_days"] == 0
@assert fit.fit_record["selected_fit"]["gradient_maximum"] <= 1e-4
shape, concentration = fit.parameters["japan_nb2_shape"], fit.parameters["pcr_concentration"]

design = mapreduce(vcat, fit.panel) do row
    prediction = fixed_fit_predictions(row, fit.parameters, fit.fit_record)
    @assert population_balance_error(prediction.trajectory, row.demo) < 1e-10
    map(row.rows, row.observations, prediction.means) do week, obs, expected_reports
        exposure = obs isa JapanObservation ? obs.sites : obs.denominator
        expected = obs isa JapanObservation ? expected_reports :
                   conditional_test_positivity(expected_reports, exposure.tests)
        (; location_id=row.id, week_start=Date(week["week_start"]), exposure, expected)
    end
end
@assert length(design) == 1038
observation_seed, repeat_seed = 2026121810 + draw, 2026121820 + draw
sample = only(draw_pilot_recovery_observations(observation_seed, design;
              japan_shape=shape, pcr_concentration=concentration, replicates=1))
panel = map(fit.panel) do row
    selected = [week for week in sample if week.location_id == row.id]
    @assert [(w.week_start, w.week_end, w.strict_period) for w in selected] ==
        [(Date(w["week_start"]), Date(w["week_end"]), w["strict_period"]) for w in row.rows]
    observations = getproperty.(selected, :observation)
    rows = map(row.rows, observations) do week, obs
        count = obs isa JapanObservation ? obs.cases : obs.positives
        merge(week, Dict("count" => string(count)))
    end
    (; row..., rows, observations, constants=synthetic_mass_constant.(observations))
end
fold = transfer_fold(panel, TARGET)
@assert fold.donor == "hhs1" && [row.id for row in fold.retained] == ["JP-01", "JP-47", "hhs1"]
calibration_path = joinpath(ROOT, "configs", "frozen", "calibration-hhs5.toml")
calibration = TOML.parsefile(calibration_path)
tune = findall(w -> w["strict_period"] == "tune", fold.target.rows)
days = reduce(vcat, fold.target.weeks[tune])
@assert length(tune) == 52 && length(days) == 364
true_row = only(row for row in fit.panel if row.id == TARGET)
true_forcing = weather_contribution(true_row, "shared_neural",
                    fit.parameters["locations"][TARGET]["weights"], days)
target_design = [week for week in design if week.location_id == TARGET][tune]
repeats = draw_pilot_recovery_observations(repeat_seed, target_design;
          japan_shape=shape, pcr_concentration=concentration, replicates=REPEATS)
@assert all(sample -> getproperty.(sample, :week_start) == getproperty.(target_design, :week_start), repeats)

mkpath(output)
results = map(CANDIDATES) do model
    result = transfer_fit(fold, model)
    prediction = target_predictions(fold, result)
    score = target_scores(fold.target, prediction.models, calibration)
    gradient = result.fit.gradient_maximum
    rmse = centered_response_rmse(prediction.forcing[days], true_forcing)
    eligible = gradient <= 1e-4 && !ismissing(score.log_multiplier)
    models = prediction.models[tune]
    blind, calibrated = if eligible
        adjusted = scale_beta_binomial_odds.(models, score.log_multiplier)
        blind_scores = conditional_scores(repeats, models)
        calibrated_scores = conditional_scores(repeats, adjusted)
        first_observations = getproperty.(first(repeats), :observation)
        @assert abs(first(blind_scores) - total_loglikelihood(first_observations, models)) < 1e-8
        @assert abs(first(calibrated_scores) - total_loglikelihood(first_observations, adjusted)) < 1e-8
        blind_scores, calibrated_scores
    else
        Float64[], Float64[]
    end
    println((draw, model, gradient, rmse, eligible ? mean(blind) : missing,
             eligible ? mean(calibrated) : missing, score.log_multiplier))
    flush(stdout)
    diagnostics = merge(result.diagnostics, Dict("forcing_rmse" => rmse,
        "donor_pcr_concentration" => result.fit.concentration,
        "original_blind_score" => score.blind, "original_calibrated_score" => score.calibrated,
        "log_multiplier" => score.log_multiplier, "calibration_gap" => score.gap))
    open(io -> TOML.print(io, diagnostics; sorted=true), joinpath(output, "$model.toml"), "w")
    (; model, gradient, eligible, rmse, blind, calibrated)
end
eligible = findall(r -> r.eligible, results)
@assert length(eligible) >= 2
rankings = map((:blind, :calibrated)) do mode
    [argmax(k -> getproperty(results[k], mode)[j], eligible) for j in 1:REPEATS]
end
best_forcing = argmin(k -> results[k].rmse, eligible)
score_path = joinpath(output, "scores.csv")
open(score_path, "w") do io
    csv(io, "draw", "model", "gradient", "eligible", "forcing_rmse", "mean_blind", "mean_calibrated",
        "blind_wins", "calibrated_wins")
    for (i, row) in enumerate(results)
        means = row.eligible ? mean.((row.blind, row.calibrated)) : (missing, missing)
        wins = row.eligible ? (count(==(i), rankings[1]), count(==(i), rankings[2])) : (missing, missing)
        csv(io, draw, row.model, row.gradient, row.eligible, row.rmse, means..., wins...)
    end
end
record = Dict("synthetic" => true, "source_commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
    "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
    "adapter_sha256" => digest(@__FILE__), "julia" => string(VERSION), "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
    "teacher_run_sha256" => TEACHER_RUN_SHA, "teacher_parameters_sha256" => TEACHER_PARAMS_SHA,
    "weather_sha256" => Geo.REGIONAL_SHA, "demography_sha256" => fit.fit_record["demography_sha256"],
    "observation_exports" => fit.observation_digests, "observation_seed" => observation_seed,
    "repeat_seed" => repeat_seed, "repeats" => REPEATS, "draw" => draw, "target" => TARGET,
    "teacher_shape" => shape, "teacher_concentration" => concentration, "donor" => fold.donor,
    "calibration_sha256" => digest(calibration_path), "target_tuning_weeks" => length(tune),
    "calibration" => calibration, "forcing_days" => length(days), "gradient_tolerance" => 1e-4,
    "threads" => Threads.nthreads(), "blas_threads" => BLAS.get_num_threads(),
    "closest_forcing" => results[best_forcing].model, "winner_switches" => count(rankings[1] .!= rankings[2]),
    "fit_files_sha256" => Dict(model => digest(joinpath(output, "$model.toml")) for model in CANDIDATES),
    "scores_sha256" => digest(score_path), "started_at_utc" => started, "finished_at_utc" => now(UTC))
open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
print(read(score_path, String))
JULIA
for draw in 1 2 3; do
  threads=1
  if [ "$draw" -eq 2 ]; then threads=2; fi
  julia --startup-file=no --threads="$threads" --project=environments/pilot-profile "$OUTPUT/transfer.jl" \
    "$DEMOGRAPHY" "$TRAINING" "$TUNING" "$WEATHER" "$TEACHER" "$OUTPUT/draw-$draw" "$draw"
done
```

</details>

Each draw writes `scores.csv`, a run record and per-model fit and calibration diagnostics. The records pin the generating fit, weather, demography and role exports, and give the observation and redraw seeds. The score comparison ends at 2017.
