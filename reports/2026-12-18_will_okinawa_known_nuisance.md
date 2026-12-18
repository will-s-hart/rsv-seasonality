# Okinawa transfer scores with known target parameters

Synthetic. On the regenerated Okinawa draw 2, harmonics won all 2,000 blind redraws and all 2,000 redraws with the teacher’s reporting parameters. Supplying the teacher’s opening state and target reference intercept as well narrowed the score differences. Harmonics won 1,953 redraws and led shared neural by 33.05 mean log units, while shared neural had the smallest daily forcing error. This follow-up to #475 informs interpretation of the M4 transfer score and fold eligibility. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Okinawa transfer experiment](https://github.com/will-s-hart/rsv-seasonality/pull/475)

| Model | Daily forcing RMSE | Blind mean | Blind wins | Teacher observation mean | Observation wins | Full oracle mean | Oracle wins |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Harmonics | 0.36004 | −1,413.21 | 2,000 | −788.06 | 2,000 | −458.15 | 1,953 |
| Linear weather | 0.35214 | −2,956.90 | 0 | −2,160.26 | 0 | −477.58 | 25 |
| Shared neural | 0.32045 | −2,122.65 | 0 | −1,108.41 | 0 | −491.20 | 22 |

Means are sums of weekly log predictive mass averaged over the same 2,000 redraws of 52 complete native weeks in 2017. Wins count the highest score among the three saved fits within each arm. Daily forcing RMSE uses the same 364 days as #475. In the full oracle, harmonics had the highest mean score, followed by linear weather and shared neural. With the observation mapping fixed at the teacher values, the comparison changes the opening state and reference intercept jointly. The oracle uses generating parameters known in this simulation, and the evidence stops at draw 2 in Okinawa.

## Design and checks

Draw 2 was selected because all three training fits and calibrations qualified in #475. The independently reproduced source fits supersede the original shared-neural result, whose producing fit could not be traced. Here every arm uses the same fitted forcing, target calendar, demography and paediatric sentinel-site exposure. The blind forecast uses the Hokkaido donor parameters. The teacher observation arm keeps that renewal trajectory and multiplies each mean by the ratio of the teacher and donor reporting scales, then uses the teacher’s NB2 shape. [Blind predictions and score resampling](../scripts/synthetic_transfer_summary.jl) · [Japan observation link](../src/observation_link.jl)

The full oracle uses the teacher’s Okinawa opening susceptible fraction, daily infection prehistory, reporting scale and NB2 shape. For each fitted forcing series, we subtract its own mean over all 1,461 daily dates from 1 January 2013 through 31 December 2016. The common intercept is the teacher’s Okinawa log reproduction intercept plus its mean forcing over the same dates. This aligns the models to the same average log reproduction over the training calendar while retaining each fitted series’ daily variation and weather transformation. All inputs come from the saved fits or the synthetic teacher. [Renewal and reporting](../src/training_profile.jl)

The replay reproduced all three saved blind means and win counts exactly. Applying the full oracle to the teacher’s own forcing reproduced all 259 generating weekly means with a maximum absolute difference of `3.27e-13` cases. The forecasts passed population-balance checks, and cached scores agreed with direct likelihood sums on the first redraw in each arm.

## Reproduction

Use Julia 1.12.7 and the pinned profile environment. Run the fitting loop in #475 for draw 2 only with its documented source checkout and pinned inputs. Keep the same `DEMOGRAPHY`, `WEATHER`, `TRAINING`, `TUNING` and `TEACHER` inputs. Set `TRANSFER` to the exact `transfer.jl` used for that fit, `FITS` to its `draw-2` directory and `OUTPUT` to a fresh scratch directory. [Source reproduction and input pins](2026-12-18_will_okinawa_pilot_weather_transfer.md#reproduction)

<details>
<summary>Replay the original forecasts and score the two parameter substitutions</summary>

```sh
set -eu
export FITS TRANSFER OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02
work="$(mktemp -d)"
sed '/^mkpath(output)$/,$d' "$TRANSFER" > "$work/oracle.jl"
cat >> "$work/oracle.jl" <<'JULIA'
@assert draw == 2
fit_dir = ENV["FITS"]
source = joinpath(fit_dir, "run.toml")
original = TOML.parsefile(source)
score_path = joinpath(fit_dir, "scores.csv")
@assert original["synthetic"] && original["target"] == TARGET && original["draw"] == draw
@assert original["observation_seed"] == observation_seed && original["repeat_seed"] == repeat_seed
@assert original["repeats"] == REPEATS && original["qualified_models"] == collect(CANDIDATES)
@assert digest(ENV["TRANSFER"]) == original["adapter_sha256"]
@assert digest(score_path) == original["scores_sha256"]
original_scores = Dict(row["model"] => row for row in plain_csv(read(score_path, String)))

target = fold.target
ref_days = findall(in(Geo.REFERENCE), target.days)
@assert target.days[ref_days] == collect(Geo.REFERENCE) && length(ref_days) == 1461
teacher_local = parameters["locations"][TARGET]
teacher_forcing = weather_contribution(true_row, "shared_neural", teacher_local["weights"],
                                       eachindex(target.days))
@assert true_row.days == target.days
reference_intercept = teacher_local["log_intercept"] + mean(teacher_forcing[ref_days])

function oracle_prediction(forcing, target, ref_days, teacher_local, reference_intercept, fit_record)
    centred = forcing .- mean(forcing[ref_days])
    @assert abs(mean(centred[ref_days])) <= 1e-14
    row = (; target..., features=reshape(centred, 1, :))
    local_fit = merge(teacher_local, Dict("weights" => [1.0], "log_intercept" => reference_intercept))
    parameters = Dict("locations" => Dict(row.id => local_fit))
    prediction = fixed_fit_predictions(row, parameters, fit_record)
    @assert population_balance_error(prediction.trajectory, row.demo) < 1e-10
    return prediction.means
end

teacher_means = getproperty.(filter(week -> week.location_id == TARGET, design), :expected)
oracle_means = oracle_prediction(teacher_forcing, target, ref_days, teacher_local,
                                 reference_intercept, fit_record)
@assert length(teacher_means) == length(oracle_means) == 259
@assert all(isapprox.(oracle_means, teacher_means; atol=1e-10, rtol=1e-11))
teacher_mean_error = maximum(abs, oracle_means .- teacher_means)
teacher_relative_error = maximum(abs.((oracle_means .- teacher_means) ./ teacher_means))

const ARMS = (:blind, :teacher_observation, :teacher_nuisance)
results = map(CANDIDATES) do model
    path = joinpath(fit_dir, "$model.toml")
    @assert digest(path) == original["fit_files_sha256"][model]
    saved = TOML.parsefile(path)
    @assert saved["gradient_maximum"] <= original["gradient_tolerance"]
    row = Dict("model" => model, "dispersion" => string(saved["donor_nb2_shape"]))
    pred = replay_transfer(fold, saved, row)
    blind = pred.models[tune]
    donor = only(findall(==(fold.donor), saved["training_locations"]))
    donor_reporting = exp(saved["locals"][donor][4])
    observation_means = pred.means[tune] .* (teacher_local["reporting_scale"] / donor_reporting)
    nuisance_means = oracle_prediction(pred.forcing, target, ref_days, teacher_local,
                                       reference_intercept, fit_record)
    forecasts = (; blind, teacher_observation=NB2.(observation_means, shape),
                   teacher_nuisance=NB2.(nuisance_means[tune], shape))
    forcing_rmse = centered_response_rmse(pred.forcing[days], teacher_forcing[days])
    @assert isapprox(forcing_rmse, parse(Float64, original_scores[model]["forcing_rmse"]); atol=1e-12)
    observed_blind = total_loglikelihood(target.observations[tune], blind)
    @assert isapprox(observed_blind, saved["original_blind_score"]; atol=1e-8, rtol=0)
    scores = map(forecasts) do models
        result = conditional_scores(repeats, models)
        @assert isapprox(first(result), total_loglikelihood(getproperty.(first(repeats), :observation),
                                                          models); atol=1e-8, rtol=0)
        result
    end
    (; model, forcing_rmse, scores)
end
ranks = map(ARMS) do arm
    [argmax(k -> getproperty(results[k].scores, arm)[i], eachindex(results)) for i in 1:REPEATS]
end

mkpath(output)
summary = joinpath(output, "scores.csv")
open(summary, "w") do io
    csv(io, "arm", "model", "forcing_rmse", "mean_log_score", "wins")
    for (arm, winners) in zip(ARMS, ranks), (k, row) in enumerate(results)
        score = mean(getproperty(row.scores, arm))
        count_wins = count(==(k), winners)
        if arm == :blind
            @assert score == parse(Float64, original_scores[row.model]["mean_blind"])
            @assert count_wins == parse(Int, original_scores[row.model]["blind_wins"])
        end
        csv(io, arm, row.model, row.forcing_rmse, score, count_wins)
    end
end
record = Dict("synthetic" => true, "target" => TARGET, "draw" => draw, "repeats" => REPEATS,
    "observation_seed" => observation_seed, "repeat_seed" => repeat_seed, "arms" => string.(collect(ARMS)),
    "reference_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
    "reference_days" => length(ref_days), "tuning_weeks" => length(tune),
    "teacher_reference_intercept" => reference_intercept, "teacher_shape" => shape,
    "source_fit_commit" => original["source_commit"], "source_run_sha256" => digest(source),
    "source_fit_sha256" => original["fit_files_sha256"],
    "teacher_inputs" => Dict("run_sha256" => TEACHER_RUN_SHA, "parameters_sha256" => TEACHER_PARAMS_SHA),
    "teacher_means_maximum_absolute_error" => teacher_mean_error,
    "teacher_means_maximum_relative_error" => teacher_relative_error,
    "source_commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
    "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
    "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
    "julia" => string(VERSION), "analysis_sha256" => digest(@__FILE__),
    "scores_sha256" => digest(summary), "started_at_utc" => started, "finished_at_utc" => now(UTC))
open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
print(read(summary, String))
println("Teacher weekly mean maximum errors: ", (teacher_mean_error, teacher_relative_error))
JULIA
julia --startup-file=no --project=environments/pilot-profile "$work/oracle.jl" \
  "$DEMOGRAPHY" "$TRAINING" "$TUNING" "$WEATHER" "$TEACHER" "$OUTPUT" 2
```

</details>

The command writes `scores.csv` and a `run.toml` with the source fit commit and digests, seeds, training-calendar reference, teacher reconstruction error and Julia environment.
