# Gradient-qualified harmonic starts in the synthetic null

Both harmonic-null draws flagged only by the 24-start search have a gradient-qualified fit at a numerically tied training objective. Using those seeded fits raises the convergence-qualified comparison from 17 to 19 of 20 null draws. The largest linear gain remains **6.14 log units rounded up**, and the same model leads all eight matched location comparisons. This synthetic result advances the paired recovery comparison and informs the optimizer decision. [M3](https://github.com/will-s-hart/rsv-seasonality/issues/425) · [M4](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Synthetic results

The comparison keeps the four-location baseline design, zero weather lag, Japan NB2 with sentinel exposure, US beta-binomial, and the 0.02 prehistory cap. For each flagged draw, compare the saved training objective and gradient for each of the 24 seeded endpoints. Keep endpoints at or below the `1e-4` gradient threshold and within `1e-8` log units of the best recorded training objective, the absolute allowance used by the existing final polish. Select the smallest objective among those candidates, breaking exact ties by start order. Replay the seed sequence through that endpoint and then score the retained fit on 52 common 2017-equivalent weeks per location.

| Harmonic-null draw | Qualified starts near best objective | Seeded start replayed | Maximum gradient, selected → replayed | Change in training objective | Largest absolute change in a location tuning score |
| --- | ---: | ---: | ---: | ---: | ---: |
| 2 | 1 | 1 | `2.213e-4` → `1.340e-5` | +`1.82e-12` | `8.92e-7` |
| 8 | 17 | 8 | `1.186e-4` → `1.737e-5` | −`8.64e-12` | `1.27e-6` |

Start 8 and start 23 tied at the recorded objective in draw 8. The replay reproduced each chosen endpoint's objective and gradient. Each candidate also reproduced the corresponding eight-start fit's four tuning scores. [24-start benchmark and design](https://github.com/will-s-hart/rsv-seasonality/blob/23d20da730415367233da9d42ec0abcec0e50e2b/reports/2026-12-16_will_harmonic_null_temporal_budget.md)

Harmonics led all eight restored location comparisons. The comparison has three linear wins on 76 qualified location–draw pairs. The largest gain remains +6.137178 in Hokkaido on Japan reporting-shift draw 3. Adding the previously reported qualified warm start for draw 10 as a separate sensitivity covers all 80 pairs, with the same three wins and maximum gain. The saved 24-start benchmark still has 17 qualified draws under its original selection rule. [Draw 10 warm-start result](https://github.com/will-s-hart/rsv-seasonality/blob/ce2720446711b62a12b634c5d0cbe850baa541c8/reports/2026-12-16_will_harmonic_warm_start_nulls.md)

Torkel can use the evidence to decide whether to prefer a gradient-qualified endpoint when its training objective is within the existing polish allowance. The diagnostic covers the two draws newly flagged at 24 starts and the separate draw-10 warm-start sensitivity. Selection used synthetic training only. Will and Torkel own the M4 decision.

## Reproduction

Use Julia 1.12.6 from a checkout at `c0cc774`. Supply the pinned harmonic-null scenario, the saved 24-start benchmark directory, the same staged demography and weather, and the isolated synthetic design CSVs. The CSVs provide native keys and exposures. The requested scenario supplies the counts used for training and scoring. [Isolated design replay](https://github.com/will-s-hart/rsv-seasonality/pull/421)

Save the diagnostic as `$DIAGNOSTIC` and run it from the repository root. `$WIDE_RUNS` is the benchmark's harmonic-null directory containing `replicate-2` and `replicate-8`.

```julia
include(joinpath(pwd(), "scripts", "pilot_recovery_null_refit.jl"))
BLAS.set_num_threads(1)

demography, training_csv, tuning_csv, weather, scenario_dir, wide_directory, output = ARGS
started_at = now(UTC)
wide_record_path = joinpath(wide_directory, "run.toml")
wide = TOML.parsefile(wide_record_path)
wide_fit = only(wide["fit_diagnostics"])
replicate = wide_fit["replicate"]
scenario_path = joinpath(scenario_dir, "run.toml")
@assert wide["synthetic"] && wide_fit["variant"] == "no_climate"
@assert digest(scenario_path) == wide["scenario_run_sha256"]
@assert wide["history_max"] == HISTORY_MAX == 0.02
@assert wide["starts"] == 24 && wide["gradient_tolerance"] == NULL_REFIT_GRADIENT
@assert wide["japan_law"] == "nb2_offset" && wide["pcr_law"] == "beta_binomial"
@assert wide["screen"] == "baseline" && wide["lag_days"] == 0 && wide["locations"] == collect(IDS)

# Use the standard optimizer's absolute polish acceptance tolerance.
tolerance = 1e-8
endpoints = wide_fit["starts"]
objective_reference = min(wide_fit["objective"], minimum(row -> row["objective"], endpoints))
eligible = filter(endpoints) do row
    row["gradient_maximum"] <= NULL_REFIT_GRADIENT &&
        row["objective"] <= objective_reference + tolerance
end
target = first(sort(eligible; by=row -> (row["objective"], row["start"])))
println("Replaying draw $replicate through seeded start $(target["start"])")
flush(stdout)

draws, scenario = load_null_replicates(scenario_dir, replicate:replicate)
pins = TOML.parsefile(joinpath(ROOT, "data", "analysis-inputs.toml"))["unresolved"]["climate"]
@assert scenario["weekly_sha256"] == pins["weekly_panel_sha256"]
@assert scenario["weather_sha256"] == Geo.REGIONAL_SHA
design = RetainedObservationFiles(demography, training_csv, tuning_csv)
inputs = fit_observations(design, "baseline", IDS; tuning=true)
panel, reference = build_pilot_panel(inputs, Geo.read_weather(weather), 0, IDS; tuning=true)
@assert all(row -> scenario["demography_sha256"][row.id] == row.demography_sha256, panel)
synthetic = substitute_null_observations(panel, draws[replicate])
complete = training_fit_panel(synthetic, "no_climate"; reference=reference.standardised)
training = recovery_training_row.(complete)

_, runs = unrestricted_training_fit(training, "nb2_offset", "beta_binomial";
                                    starts=target["start"], iterations=wide["maximum_iterations"],
                                    seed=wide["optimizer_seed"])
candidate = runs[target["start"]]
@assert isapprox(-candidate.score, target["objective"]; rtol=0, atol=1e-10)
@assert isapprox(candidate.gradient_maximum, target["gradient_maximum"]; rtol=0, atol=1e-10)
scores = recovery_scores(complete, candidate, "no_climate")
@assert all(row -> row.tuning_weeks == 52, scores)
@assert isapprox(sum(row -> row.training_log_likelihood, scores), candidate.score; rtol=0, atol=1e-6)

record = Dict{String,Any}(
    inputs.digests..., "synthetic" => true, "replicate" => replicate,
    "variant" => "no_climate", "scenario" => scenario["scenario"],
    "scenario_run_sha256" => digest(scenario_path), "scenario_weeks_sha256" => scenario["weeks_sha256"],
    "weather_sha256" => scenario["weather_sha256"], "demography_sha256" => scenario["demography_sha256"],
    "locations" => collect(IDS), "screen" => "baseline", "lag_days" => 0, "history_max" => HISTORY_MAX,
    "japan_law" => "nb2_offset", "pcr_law" => "beta_binomial",
    "training_bounds" => wide["training_bounds"], "tuning_bounds" => wide["tuning_bounds"],
    "wider_search_run_sha256" => digest(wide_record_path), "wider_search_selected" => wide_fit["objective"],
    "wider_search_gradient" => wide_fit["gradient_maximum"], "near_tie_tolerance" => tolerance,
    "eligible_seeded_starts" => sort([row["start"] for row in eligible]),
    "selected_seeded_start" => target["start"], "optimizer_seed" => wide["optimizer_seed"],
    "maximum_iterations" => wide["maximum_iterations"], "training_only" => true,
    "julia" => string(VERSION), "threads" => Threads.nthreads(),
    "environment_sha256" => digest(joinpath(ROOT, "environments", "pilot-profile", "Manifest.toml")),
    "commit" => readchomp(`git rev-parse HEAD`),
    "tracked_changes" => !isempty(readchomp(`git status --porcelain --untracked-files=no`)),
    "diagnostic_sha256" => digest(@__FILE__), "started_at_utc" => started_at, "finished_at_utc" => now(UTC),
)
write_training_fit(mkdir(output), training, candidate, runs, record)
open(joinpath(output, "matched-scores.csv"), "w") do io
    csv(io, keys(first(scores))...)
    for row in scores
        csv(io, values(row)...)
    end
end
println((; replicate, start=target["start"], qualified=length(eligible), objective=-candidate.score,
         gradient=candidate.gradient_maximum))
```

```sh
mkdir "$OUTPUT"
for draw in 2 8; do
  OPENBLAS_NUM_THREADS=1 julia --startup-file=no --threads=1 \
    --project=environments/pilot-profile "$DIAGNOSTIC" \
    "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" \
    "$HARMONIC_NULL_SCENARIO" "$WIDE_RUNS/replicate-$draw" "$OUTPUT/draw-$draw"
done
```

Join the new `matched-scores.csv` files to the saved paired table by draw and location. Substitute the new harmonic scores for those two draws and retain the matching eight-start linear scores. Apply the same gradient qualification and round the largest linear-minus-harmonic gain up to the hundredth of a log unit. Both diagnostic run records name the 24-start and scenario pins.

`make check` passed all 12,840 assertions on Julia 1.11.2. `make test-profile` passed all 499 assertions on Julia 1.12.6. `make docs` and `git diff --check` passed.

Run: 2026-12-17 01:00
