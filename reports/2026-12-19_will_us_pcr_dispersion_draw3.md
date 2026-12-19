# The US PCR dispersion benchmark after qualifying draw 3

Synthetic. The shifted harmonic fit in draw 3 reached a maximum absolute gradient of `1.21e-5` with 24 starts, below the `1e-4` cutoff. Neither arm crossed 6.14 in any of the ten paired draws. Linear weather led in one of 40 shifted location comparisons (+1.33 in Region 5, draw 4) and in zero of 40 control comparisons. This follow-up advances the score interpretation in the first M4 checklist item. [Original benchmark](https://github.com/will-s-hart/rsv-seasonality/pull/488) · [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

## Matched tuning gains

Each entry is a difference in summed weekly log predictive mass. Gains subtract harmonics from linear weather on the same 52 complete 2017-equivalent weeks at each location. The paired change subtracts the control gain from the shifted gain for the same draw. A draw crosses the benchmark if any location gain is strictly greater than 6.14.

| Location | Draw 3 control gain | Draw 3 shifted gain before refit | Draw 3 shifted gain after refit | Draw 3 paired change after refit | Median paired change across ten draws |
| --- | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | −21.534 | −21.044 | −21.044 | +0.489 | +0.346 |
| Okinawa | −23.170 | −23.396 | −23.396 | −0.226 | −0.139 |
| HHS Region 1 | −9.266 | −2.254 | −2.301 | +6.965 | +6.568 |
| HHS Region 5 | −14.157 | −0.100 | −0.105 | +14.051 | +7.303 |

The shifted gain increased in all ten Region 1 pairs and in nine Region 5 pairs. The earlier medians from nine qualifying pairs were +6.17 and +6.04. The largest shifted gain across qualifying draws is +1.33 in Region 5 on draw 4. The largest control gain is −5.84 in Hokkaido on draw 10. This comparison covers one synthetic concentration shift under harmonic forcing.

## Training diagnostics

The first eight starts reproduced the original objectives exactly. The search added 16 starts from the same seed `20261209`, with an initial 1,000-iteration L-BFGS budget and the existing conditional polishing steps. Start 9 reduced the selected training objective from `3020.205045` to `3020.190149` and the maximum absolute gradient from `1.328329` to `1.214718e-5`. The third-best raw objective was within `1.13e-9` of the best. Starts 15 and 24 also met the gradient cutoff with objectives within `8e-9` of the best. The endpoint was chosen by training objective.

Both regenerated synthetic week tables matched the original digests, and their draw-3 keys matched exactly. The fitted training log likelihood agreed with the 830-week likelihood replay to within `1e-6`. The other three draw-3 fits and the nine other pairs came from the retained benchmark scores. The runner used only the retained training and tuning observation exports. The replay ran at `b91a6ac` with Julia 1.12.7. [Original paired design](2026-12-18_will_us_pcr_dispersion_benchmark.md#design)

## Reproduction

Use Julia 1.12.7 and run from the repository root. Set `DEMOGRAPHY_DIR`, `TRAINING_CSV`, `TUNING_CSV`, `REGIONAL_WEATHER`, `HARMONIC_FIT` and `LINEAR_FIT` to the retained inputs from the original benchmark. Set `ORIGINAL` to the retained benchmark records with `control/refits-{1,6}` and `shift/refits-{1,6}`. Each refit folder contains `run.toml` and `locations.csv`. Set `OUTPUT` to a fresh scratch directory with an existing parent. The generator reconstructs the two tables to preserve the RNG stream for draw 3. Only shifted draw 3 harmonics are refitted. [Original benchmark inputs and recipe](2026-12-18_will_us_pcr_dispersion_benchmark.md#reproduction)

<details>
<summary>Regenerate counts, fit shifted draw 3 harmonics and summarize the pairs</summary>

```bash
set -euo pipefail
export OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02
mkdir "$OUTPUT"
retained=(--retained-observations "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER")
profile=(julia --startup-file=no --threads=1 --project=environments/pilot-profile)

awk '/^cat .*JULIA/{code=1; next} /^JULIA$/{exit} code' \
  reports/2026-12-18_will_us_pcr_dispersion_benchmark.md > "$OUTPUT/generate.jl"
"${profile[@]}" "$OUTPUT/generate.jl" "${retained[@]}" "$HARMONIC_FIT" "$LINEAR_FIT" "$OUTPUT"

cat > "$OUTPUT/refit.jl" <<'JULIA'
include(joinpath(pwd(), "scripts", "pilot_recovery_null_refit.jl"))

function refit_draw_3(observations, weather, generated, original, dest)
    started_at = now(UTC)
    @assert HISTORY_MAX == 0.02 && Threads.nthreads() == 1
    control, control_scenario = load_null_replicates(joinpath(generated, "control", "scenario"), 3:3)
    shifted, scenario = load_null_replicates(joinpath(generated, "shift", "scenario"), 3:3)
    for (arm, regenerated) in (("control", control_scenario), ("shift", scenario))
        prior = TOML.parsefile(joinpath(original, arm, "refits-1", "run.toml"))
        @assert regenerated["weeks_sha256"] == prior["scenario_weeks_sha256"]
    end
    @assert keys(control[3]) == keys(shifted[3]) && length(shifted[3]) == 1038

    inputs = fit_observations(observations, "baseline", IDS; tuning=true)
    for field in ("training_observations_sha256", "tuning_observations_sha256")
        @assert inputs.digests[field] == scenario[field]
    end
    @assert scenario["weather_sha256"] == Geo.REGIONAL_SHA
    panel, ref = build_pilot_panel(inputs, Geo.read_weather(weather), 0, IDS; tuning=true)
    @assert all(row -> scenario["demography_sha256"][row.id] == row.demography_sha256, panel)
    variant = "no_climate"
    synthetic = substitute_null_observations(panel, shifted[3])
    complete = training_fit_panel(synthetic, variant; reference=ref.standardised)
    training = training_fit_panel(recovery_training_row.(synthetic), variant; reference=ref.standardised)
    @assert all(count(w -> w["strict_period"] == "tune", row.rows) == 52 for row in complete)
    @assert sum(row -> length(row.rows), training) == 830

    starts, iterations, seed = 24, 1000, 20261209
    println("Starting the 24-start harmonic refit of shifted draw 3")
    flush(stdout)
    fit, runs = unrestricted_training_fit(training, "nb2_offset", "beta_binomial"; starts, iterations, seed)
    scores = recovery_scores(complete, fit, variant)
    @assert isapprox(sum(s -> s.training_log_likelihood, scores), fit.score; atol=1e-6, rtol=0)

    prior_record = TOML.parsefile(joinpath(original, "shift", "refits-1", "run.toml"))
    prior_fit = only(filter(d -> d["replicate"] == 3 && d["variant"] == variant, prior_record["fit_diagnostics"]))
    start_difference = maximum(abs(run.score + previous["objective"])
                               for (run, previous) in zip(runs, prior_fit["starts"]))
    @assert start_difference < 1e-8
    record = Dict{String,Any}(inputs.digests...,
        "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
        "recipe_sha256" => digest(@__FILE__),
        "julia" => string(VERSION), "threads" => Threads.nthreads(),
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        "synthetic" => true, "training_only" => true, "replicate" => 3, "arm" => "shift",
        "variant" => variant, "japan_law" => "nb2_offset", "pcr_law" => "beta_binomial",
        "weather_mean" => vec(ref.centre), "weather_sd" => vec(ref.scale),
        "seed" => seed, "starts" => starts, "maximum_iterations" => iterations, "history_max" => HISTORY_MAX,
        "gradient_tolerance" => NULL_REFIT_GRADIENT,
        "control_weeks_sha256" => control_scenario["weeks_sha256"], "shift_weeks_sha256" => scenario["weeks_sha256"],
        "prior_refit_run_sha256" => digest(joinpath(original, "shift", "refits-1", "run.toml")),
        "prior_objective" => prior_fit["objective"], "prior_gradient_maximum" => prior_fit["gradient_maximum"],
        "selected_start" => argmax([run.score for run in runs]),
        "largest_original_start_objective_difference" => start_difference,
        "started_at_utc" => started_at, "finished_at_utc" => now(UTC))
    for field in ("screen", "lag_days", "locations", "training_bounds", "tuning_bounds", "weather_sha256",
                  "demography_sha256")
        record[field] = scenario[field]
    end
    mkdir(dest)
    write_training_fit(dest, training, fit, runs, record)
    open(joinpath(dest, "tuning.csv"), "w") do io
        csv(io, "location_id", "tuning_weeks", "tuning_log_score")
        for score in scores
            csv(io, score.location_id, score.tuning_weeks, score.tuning_log_score)
        end
    end
    println(record["selected_fit"])
end

BLAS.set_num_threads(1)
observations, args = fit_observation_args(ARGS; tuning=true)
refit_draw_3(observations, args...)
JULIA

cat > "$OUTPUT/summary.jl" <<'JULIA'
include(joinpath(pwd(), "scripts", "pilot_recovery_null_refit.jl"))
using Printf

function compare(original, refit)
    arms = ("control", "shift")
    variants = ("no_climate", "linear")
    original_scores = [Dict() for _ in arms]
    for (arm, scores) in zip(arms, original_scores), first_draw in (1, 6)
        path = joinpath(original, arm, "refits-$first_draw", "locations.csv")
        for row in plain_csv(read(path, String))
            @assert row["tuning_weeks"] == "52"
            key = (parse(Int, row["replicate"]), row["location_id"], row["variant"])
            @assert !haskey(scores, key)
            scores[key] = (parse(Float64, row["tuning_log_score"]),
                           parse(Float64, row["training_gradient_maximum"]))
        end
    end
    @assert all(length(scores) == 80 for scores in original_scores)

    record = TOML.parsefile(joinpath(refit, "run.toml"))
    fit = record["selected_fit"]
    @assert fit["converged"] == (fit["gradient_maximum"] <= NULL_REFIT_GRADIENT)
    revised_scores = deepcopy(original_scores)
    use_refit = fit["converged"] && fit["objective"] <= record["prior_objective"] + 1e-8
    for row in plain_csv(read(joinpath(refit, "tuning.csv"), String))
        @assert row["tuning_weeks"] == "52"
        key = (3, row["location_id"], "no_climate")
        if use_refit
            revised_scores[2][key] = (parse(Float64, row["tuning_log_score"]), fit["gradient_maximum"])
        end
    end
    println("Accepted refit: ", use_refit)
    for (label, tables) in (("original", original_scores), ("revised", revised_scores))
        println(label)
        eligible = [draw for draw in 1:10 if all(
            table[draw, loc, variant][2] <= NULL_REFIT_GRADIENT
            for table in tables, loc in IDS, variant in variants)]
        gains = [table[draw, loc, "linear"][1] - table[draw, loc, "no_climate"][1]
                 for draw in 1:10, loc in IDS, table in tables]
        println("Eligible draws: ", eligible)
        for (loc_idx, loc) in enumerate(IDS)
            control, shifted = gains[3, loc_idx, :]
            changes = gains[eligible, loc_idx, 2] - gains[eligible, loc_idx, 1]
            @printf("%5s draw 3: %+.6f %+.6f %+.6f   median change: %+.6f (%d increases)\n",
                    loc, control, shifted, shifted - control, median(changes), count(>(0), changes))
        end
        for (arm_idx, arm) in enumerate(arms)
            qualified_gains = gains[eligible, :, arm_idx]
            crossing = count(any(>(6.14), row) for row in eachrow(qualified_gains))
            wins = count(>(0), qualified_gains)
            which = argmax(qualified_gains)
            @printf("%7s: %d/%d crossings; %d/%d linear leads; maximum %+.6f (%s, draw %d)\n",
                    arm, crossing, length(eligible), wins, length(qualified_gains),
                    maximum(qualified_gains), IDS[which[2]], eligible[which[1]])
        end
    end
end

compare(ARGS...)
JULIA

"${profile[@]}" "$OUTPUT/refit.jl" "${retained[@]}" "$OUTPUT" "$ORIGINAL" "$OUTPUT/refit"
"${profile[@]}" "$OUTPUT/summary.jl" "$ORIGINAL" "$OUTPUT/refit"
```

</details>
