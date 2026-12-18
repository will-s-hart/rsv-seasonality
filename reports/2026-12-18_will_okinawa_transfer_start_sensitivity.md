# Okinawa transfer scores across shared-neural fit endpoints

Synthetic Okinawa draw 2. Starts 2 and 4 converged to the original start 5 fit to numerical precision and preserved all transfer wins. Start 7 converged to a different fit. Its daily forcing RMSE rose from 0.32045 to 0.48772, its calibration had no interior root, and its mean known-target score fell from −491.20 to −703.06. The fixed harmonic score of −458.15 led the known-target mean for every tested endpoint. This sensitivity informs the transfer score and eligibility in the first M4 freeze checklist item. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Source fits](https://github.com/will-s-hart/rsv-seasonality/pull/475) · [Known-target comparison](https://github.com/will-s-hart/rsv-seasonality/pull/478)

| Start | Seeded objective | Seeded maximum gradient | Continued objective | Continued maximum gradient |
| ---: | ---: | ---: | ---: | ---: |
| 1 | 2417.22266033190 | 7.10e-4 | — | — |
| 2 | 2375.02458508589 | 4.57e-3 | 2375.02458508581 | 5.15e-8 |
| 3 | 2379.74279549228 | 3.44e-3 | — | — |
| 4 | 2376.54184544292 | 113.43 | 2375.02458508581 | 5.84e-8 |
| 5 (selected) | 2375.02458508581 | 9.01e-5 | — | — |
| 6 | 2378.27551871140 | 6.74e-4 | — | — |
| 7 | 2375.73591665902 | 3.71e-4 | 2375.73591665901 | 1.27e-7 |
| 8 | 2377.56600303387 | 2.00e-4 | — | — |

The continuations from starts 2 and 4 differed by at most `2.41e-11` in daily Okinawa log forcing and by at most `5.66e-7` from start 5. Their hidden-unit weights agreed with start 5 within `9.78e-7` after aligning unit order and signs. Start 7 finished 0.71133 above start 5 in penalised training objective.

| Fit | Forcing RMSE | Blind mean | Calibrated mean | Known-target mean |
| --- | ---: | ---: | ---: | ---: |
| Harmonics, fixed | 0.36004 | −1413.21 | −453.99 | −458.15 |
| Linear weather, fixed | 0.35214 | −2956.90 | −579.67 | −477.58 |
| Shared neural, start 5 | 0.32045 | −2122.65 | −659.17 | −491.20 |
| Shared neural, continued 2 | 0.32045 | −2122.64 | −659.17 | −491.20 |
| Shared neural, continued 4 | 0.32045 | −2122.64 | −659.17 | −491.20 |
| Shared neural, continued 7 | 0.48772 | — | Unavailable | −703.06 |

Harmonics won all 2,000 blind and all 2,000 calibrated redraws in each matched comparison. In the known-target arm, the counts were 1,953 harmonic, 25 linear and 22 shared-neural wins with starts 5, 2 or 4. With start 7, they were 1,965 harmonic, 35 linear and zero shared-neural wins. The better neural endpoint recovered the forcing most closely and scored 33.05 log units below harmonics even with known target parameters.

## Design and checks

We recreated the same eight seeded, four-unit shared-neural fits with L2 0.1 on the 623 complete synthetic training weeks from Hokkaido and US HHS Regions 1 and 5. We ranked the other seven endpoints by penalised training objective and continued the top three, starts 2, 7 and 4, before computing their transfer scores. Each continuation starts from the corresponding fitted parameter vector and uses the existing single-start optimiser and polish on the same objective. A fit qualifies when its maximum absolute gradient is at most `1e-4`. [Draw-2 design](2026-12-18_will_okinawa_pilot_weather_transfer.md#design) · [Optimiser](../scripts/pilot_training_profile.jl)

Each ranking compares one shared-neural endpoint with the same saved harmonic and linear fits on the same 2,000 redraws of 52 complete Okinawa weeks in 2017. Blind and calibrated comparisons use the same models and require an interior calibration root on the same 207 synthetic target training weeks. The known-target arm supplies the teacher’s opening state, reference intercept, reporting scale and NB2 shape. Each forcing series retains its daily variation around its own 2013–2016 mean. The forcing RMSE centres both the fitted and teacher series over the 364 scored days. [Calibration and score design](2026-12-18_will_okinawa_pilot_weather_transfer.md#design) · [Known-target design](2026-12-18_will_okinawa_known_nuisance.md#design-and-checks)

All eight original objectives and gradients matched the saved diagnostics within `1e-8`. The saved fits reproduced their blind and calibrated means, and the selected endpoint reproduced their matched win counts. Replaying the teacher with its own forcing recovered all 259 generating weekly means within `3.27e-13` cases. The new forecasts passed population-balance checks and the first redraw’s cached scores matched direct likelihood sums. The synthetic transfer, paired calibration and same-country prediction tests passed 149, 227 and 272 assertions, respectively. Documentation, shell syntax and diff checks passed.

The result covers three targeted continuations from one synthetic training draw and one target. The 2,000 redraws vary weekly reporting counts on the same 2017 weeks with the forecasts fixed.

## Reproduction

Use Julia 1.12.7 with the pinned profile environment. Generate draw 2 with the #475 recipe and its pinned `DEMOGRAPHY`, `TRAINING`, `TUNING`, `WEATHER` and `TEACHER` inputs. Set `TRANSFER` to the generated `transfer.jl`, `FITS` to its `draw-2` directory and `OUTPUT` to a fresh scratch directory. Run the command below from this checkout. The fit and configuration sources match the draw-2 source commit `e021b3ee60645b428f5fa84e57718e295de1bae7`. The known-target code is from the #478 base `990d8733b2a9ad4b983253de49d2888672be818b`. [Draw-2 recipe and input pins](2026-12-18_will_okinawa_pilot_weather_transfer.md#reproduction) · [Known-target recipe](2026-12-18_will_okinawa_known_nuisance.md#reproduction)

<details>
<summary>Continue the three endpoints and score each eligible fit</summary>

```sh
set -eu
export FITS TRANSFER OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02
work="$(mktemp -d)"
sed '/^mkpath(output)$/,$d' "$TRANSFER" > "$work/starts.jl"
sed -n '/^target = fold.target$/,/^teacher_relative_error =/p' \
  reports/2026-12-18_will_okinawa_known_nuisance.md >> "$work/starts.jl"
cat >> "$work/starts.jl" <<'JULIA'
source_path = joinpath(ENV["FITS"], "run.toml")
original = TOML.parsefile(source_path)
tol = original["gradient_tolerance"]
@assert draw == 2 && original["target"] == TARGET && original["draw"] == draw && original["synthetic"]
@assert original["observation_seed"] == observation_seed && original["repeat_seed"] == repeat_seed
@assert original["repeats"] == REPEATS && tol == 1e-4
@assert original["adapter_sha256"] == digest(ENV["TRANSFER"])
@assert original["calibration_sha256"] == digest(calibration_path)
source_scores_path = joinpath(ENV["FITS"], "scores.csv")
@assert original["scores_sha256"] == digest(source_scores_path)
function saved_fit(model)
    path = joinpath(ENV["FITS"], "$model.toml")
    @assert digest(path) == original["fit_files_sha256"][model]
    return TOML.parsefile(path)
end

settings = transfer_settings(TARGET, "shared")
(; config, variant, width, l2, deviation) = settings
c = config.config
source_shared = saved_fit("shared")
@assert config.sha256 == source_shared["base_sha256"]
@assert (variant, width, l2, deviation) == ("shared_neural", 4, 0.1, 0.0)
@assert c["starts"] == 8 && c["maximum_iterations"] == 1000 && c["seed"] == 20261209
training_panel = training_fit_panel(recovery_training_row.(fold.retained), variant;
                                    hidden_units=width, reference=fold.reference)
@assert sum(r -> length(r.weeks), training_panel) == 623
selected, runs = unrestricted_training_fit(training_panel, c["japan_law"], c["pcr_law"];
    starts=c["starts"], iterations=c["maximum_iterations"], seed=c["seed"],
    l2_penalty=l2, deviation_l2_penalty=deviation)
diag(r) = (; objective=-r.score, gradient_maximum=r.gradient_maximum,
           iterations=r.iterations, qualified=r.gradient_maximum <= tol)
for (i, (r, saved)) in enumerate(zip(runs, source_shared["starts"]))
    @assert isapprox(-r.score, saved["objective"]; atol=1e-8, rtol=0) (i, diag(r), saved)
    @assert isapprox(r.gradient_maximum, saved["gradient_maximum"]; atol=1e-8, rtol=0) (i, diag(r), saved)
end
selected_start = argmax(i -> runs[i].score, eachindex(runs))
@assert selected_start == 5 && findall(r -> r.gradient_maximum <= tol, runs) == [selected_start]
@assert isapprox(-selected.score, source_shared["objective"]; atol=1e-8, rtol=0)
@assert isapprox(selected.weights, source_shared["weights"]; atol=1e-8, rtol=0)
ranked = sort(collect(eachindex(runs)); by=i -> (-runs[i].score, i))
continuation_starts = first(filter(!=(selected_start), ranked), 3)
println("Seeded endpoints: ", diag.(runs))
println("Starts selected before scoring: ", continuation_starts)
flush(stdout)

# Use the unrestricted fit's parameter layout and its objective. fit_model
# applies the existing single-start continuation and selected-fit polish.
nweights = maximum(r -> maximum(r.weights), training_panel)
nlocations = length(training_panel)
shape_bounds = log.(JAPAN_SHAPE_BOUNDS)
concentration_bounds = log.(KAPPA_BOUNDS)
function decode(z)
    locals = [decode_local(view(z, nweights + 4i - 3:nweights + 4i)) for i in 1:nlocations]
    shape = exp(bounded(z[nweights + 4nlocations + 1], shape_bounds...))
    concentration = exp(bounded(z[end], concentration_bounds...))
    return (; weights=z[1:nweights], locals, shape, concentration)
end
f(z) = training_objective(training_panel, decode(z), true; l2_penalty=l2, deviation_l2_penalty=deviation)
for r in runs
    @assert isapprox(f(r.z), -r.score; atol=1e-8, rtol=0)
    gradient = ForwardDiff.gradient(f, r.z, ForwardDiff.GradientConfig(f, r.z, ForwardDiff.Chunk{4}()))
    @assert isapprox(maximum(abs, gradient), r.gradient_maximum; atol=1e-8, rtol=0)
end
continued = map(continuation_starts) do i
    endpoint, _ = fit_model(f, decode, [copy(runs[i].z)]; iterations=c["maximum_iterations"])
    @assert f(endpoint.z) <= f(runs[i].z) + 1e-8
    println("Continued start ", i, ": ", diag(endpoint))
    flush(stdout)
    endpoint
end

full = training_fit_panel(fold.retained, variant; hidden_units=width, reference=fold.reference)
donor_index = only(findall(r -> r.id == fold.donor, full))
prediction(r) = target_predictions(fold, (; settings, fit=r, donor=full[donor_index],
                                           nuisance=r.locals[donor_index]))
function fitted_series(r)
    reduce(vcat, map(full) do row
        weights, features = model_features(r.weights[row.weights], row.features)
        features' * weights
    end)
end
function donor_difference(a, b)
    maximum(abs, a.locals[donor_index] .- b.locals[donor_index])
end
function scores_for(pred)
    scored = target_scores(target, pred.models, calibration)
    oracle = oracle_prediction(pred.forcing, target, ref_days, teacher_local, reference_intercept, fit_record)
    calibrated = ismissing(scored.log_multiplier) ? nothing :
        scale_observation.(pred.models[tune], exp(scored.log_multiplier))
    function checked_scores(models)
        vals = conditional_scores(repeats, models)
        direct = total_loglikelihood(getproperty.(first(repeats), :observation), models)
        @assert isapprox(first(vals), direct; atol=1e-8, rtol=0)
        return vals
    end
    scores = (; blind=checked_scores(pred.models[tune]),
                calibrated=isnothing(calibrated) ? nothing : checked_scores(calibrated),
                known_target=checked_scores(NB2.(oracle[tune], shape)))
    return (; scores, log_multiplier=scored.log_multiplier,
             rmse=centered_response_rmse(pred.forcing[days], true_forcing))
end
source_scores = Dict(row["model"] => row for row in plain_csv(read(source_scores_path, String)))
fixed = map(CANDIDATES) do model
    saved = saved_fit(model)
    pred = replay_transfer(fold, saved, Dict("model" => model, "dispersion" => string(saved["donor_nb2_shape"])))
    result = scores_for(pred)
    @assert isapprox(result.rmse, parse(Float64, source_scores[model]["forcing_rmse"]); atol=1e-12, rtol=0)
    for mode in (:blind, :calibrated)
        @assert isapprox(mean(result.scores[mode]), parse(Float64, source_scores[model]["mean_$mode"]);
                         atol=1e-8, rtol=0)
    end
    result
end
tested = [(; start=i, fit=r, pred=prediction(r)) for (i, r) in
          zip([selected_start; continuation_starts], [selected; continued]) if r.gradient_maximum <= tol]
selected_rmse = centered_response_rmse(first(tested).pred.forcing[days], true_forcing)
@assert isapprox(selected_rmse, last(fixed).rmse; atol=1e-8, rtol=0)
mkpath(output)
scores_path = joinpath(output, "scores.csv")
open(scores_path, "w") do io
    csv(io, "shared_start", "forcing_rmse", "log_multiplier", "mode", "harmonic_mean", "linear_mean",
        "shared_mean", "harmonic_wins", "linear_wins", "shared_wins")
    for item in tested
        result = scores_for(item.pred)
        for mode in (:blind, :calibrated, :known_target)
            if mode != :known_target && ismissing(result.log_multiplier)
                continue
            end
            scores = (fixed[1].scores[mode], fixed[2].scores[mode], result.scores[mode])
            winners = [argmax(k -> scores[k][i], 1:3) for i in 1:REPEATS]
            wins = [count(==(k), winners) for k in 1:3]
            @assert sum(wins) == REPEATS
            if item.start == selected_start && mode != :known_target
                @assert all(k -> isapprox(mean(scores[k]), mean(fixed[k].scores[mode]); atol=1e-6, rtol=0), 1:3)
                @assert wins == [parse(Int, source_scores[m]["$(mode)_wins"]) for m in CANDIDATES]
            end
            csv(io, item.start, result.rmse, result.log_multiplier, mode, mean.(scores)..., wins...)
        end
    end
end
differences = joinpath(output, "endpoint-differences.csv")
open(differences, "w") do io
    csv(io, "start_a", "start_b", "retained_forcing_max_difference", "okinawa_forcing_max_difference",
        "donor_nuisance_max_difference", "nb2_shape_difference")
    for (j, a) in enumerate(tested), b in tested[j+1:end]
        csv(io, a.start, b.start, maximum(abs, fitted_series(a.fit) .- fitted_series(b.fit)),
            maximum(abs, a.pred.forcing .- b.pred.forcing), donor_difference(a.fit, b.fit),
            abs(a.fit.shape - b.fit.shape))
    end
end

record = copy(original)
record["source_fit_commit"] = original["source_commit"]
record["source_fit_run_sha256"] = digest(source_path)
record["source_fit_adapter_sha256"] = original["adapter_sha256"]
record["source_fit_scores_sha256"] = original["scores_sha256"]
record["source_commit"] = readchomp(`git -C $ROOT rev-parse HEAD`)
record["tracked_changes"] = !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`))
record["adapter_sha256"] = digest(@__FILE__)
record["julia"] = string(VERSION)
record["threads"] = Threads.nthreads()
record["started_at_utc"] = started
record["finished_at_utc"] = now(UTC)
record["settings"] = c
record["neural_width"] = width
record["neural_l2"] = l2
record["teacher_reference_intercept"] = reference_intercept
record["teacher_means_maximum_absolute_error"] = teacher_mean_error
record["selected_start"] = selected_start
record["continuation_starts"] = continuation_starts
function endpoint_record(i, r)
    entry = Dict{String,Any}(string(k) => v for (k, v) in pairs(diag(r)))
    return merge!(entry, Dict("start" => i, "z" => r.z))
end
record["seeded_endpoints"] = [endpoint_record(i, r) for (i, r) in enumerate(runs)]
record["continued_endpoints"] = [endpoint_record(i, r) for (i, r) in zip(continuation_starts, continued)]
record["scores_sha256"] = digest(scores_path)
record["endpoint_differences_sha256"] = digest(differences)
delete!(record, "winner_switches")
delete!(record, "closest_forcing")
delete!(record, "qualified_models")
open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
print(read(scores_path, String))
print(read(differences, String))
JULIA
julia --startup-file=no --threads=2 --project=environments/pilot-profile "$work/starts.jl" \
  "$DEMOGRAPHY" "$TRAINING" "$TUNING" "$WEATHER" "$TEACHER" "$OUTPUT" 2
```

</details>

The command writes `scores.csv`, `endpoint-differences.csv` and `run.toml`. The run record contains the source fit and input digests, seeds, settings, the seeded and continued endpoint vectors with their objectives and gradients, and the output digests.
