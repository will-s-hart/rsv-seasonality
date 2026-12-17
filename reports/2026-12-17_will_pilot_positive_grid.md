# Tuning selection in the four-unit positive control

In both fully qualified synthetic grids, the tuning winner cleared zero in both countries and had lower centered response error than either simple fit in every location. On draw 1, the selected two-unit model gained 1.957 log units on the two-country score, compared with 1.598 for the fixed four-unit reference fit. The selected model's response error was 4.21–7.95 times that of the four-unit refit across the four locations.

This synthetic sensitivity advances the tuning-win and supported-weather recovery items in M3. It applies the four-setting selection rule used for the nulls to the first three draws from the fixed four-unit, L2-0.1 teacher. It reuses the harmonic, linear and four-unit L2-0.1 fits and adds the three remaining settings for each draw. The comparison stops at fixed-parameter 2017-equivalent tuning scores and centered response errors. Will and Torkel own the promotion decision. [M3](https://github.com/will-s-hart/rsv-seasonality/issues/425) · [Fixed-setting positive control](2026-12-15_will_pilot_four_unit_recovery.md) · [Null selection rule](2026-12-15_will_pilot_neural_promotion.md)

For each setting and location, subtract the better simple model's score on the same 52 complete tuning weeks. Take the larger of the two location gains within each country, then the smaller of the two country gains. The setting with the largest resulting gain is the tuning winner. A fully qualified grid requires all six fits to have a maximum absolute training gradient at most `1e-4`. The fits use 830 synthetic training weeks, Japan NB2 with the sentinel offset, US beta-binomial PCR, baseline screening, zero-day weather lag, the 0.02 opening prehistory ceiling and eight seeded starts. Response error is the RMSE between fitted and generating log-weather contributions after centering each over 1,461 observed training-weather days in each location.

## Results

The table gives two-country tuning gains in log units. Column labels give width and L2 penalty.

| Draw | 2 / 0.1 | 2 / 1 | 4 / 1 | 4 / 0.1 | Tuning winner | Passing neural fits |
| ---: | ---: | ---: | ---: | ---: | --- | ---: |
| 1 | +1.957 | +0.056 | -0.751 | +1.598 | 2 / 0.1 | 4/4 |
| 2 | -2.172 | -1.855 | -2.478 | +0.168 | 4 / 0.1 | 3/4 |
| 3 | -4.959 | -2.152 | -3.387 | +2.034 | 4 / 0.1 | 4/4 |

All nine new fits returned. All six fits met the gradient threshold in draws 1 and 3. The four-unit, L2-1 fit on draw 2 reached a maximum gradient of `1.04565e-4`, so that draw is excluded from the fully qualified count. Among the passing fits on draw 2, four units with L2 0.1 still gives the largest gain at +0.168 log units. Across the nine new fits, the spread between the best and third-best seeded training objectives ranged from effectively zero to 49.28 log units.

In the two fully qualified draws, the selected setting beat both simple tuning scores in six of eight location–draw comparisons. Its centered response error was lower than both simple fits in all eight. The table includes draw 2 as a sensitivity. The fixed and selected columns coincide when tuning selects the original width-four, L2-0.1 setting.

| Draw | Location | Selected score gain | Harmonic RMSE | Linear RMSE | Fixed four-unit RMSE | Selected RMSE |
| ---: | --- | ---: | ---: | ---: | ---: | ---: |
| 1 | Hokkaido | +15.179 | 0.2395 | 0.2331 | 0.0325 | 0.2232 |
| 1 | Okinawa | +0.693 | 0.2412 | 0.2181 | 0.0339 | 0.1426 |
| 1 | HHS Region 1 | -4.982 | 0.3005 | 0.2867 | 0.0339 | 0.2692 |
| 1 | HHS Region 5 | +1.957 | 0.2600 | 0.2484 | 0.0324 | 0.2298 |
| 2 | Hokkaido | +8.803 | 0.2395 | 0.2329 | 0.1183 | 0.1183 |
| 2 | Okinawa | +8.131 | 0.2412 | 0.2215 | 0.1009 | 0.1009 |
| 2 | HHS Region 1 | +0.168 | 0.3005 | 0.2870 | 0.1436 | 0.1436 |
| 2 | HHS Region 5 | +0.051 | 0.2600 | 0.2486 | 0.1285 | 0.1285 |
| 3 | Hokkaido | +22.014 | 0.2395 | 0.2331 | 0.0410 | 0.0410 |
| 3 | Okinawa | +19.309 | 0.2412 | 0.2182 | 0.0307 | 0.0307 |
| 3 | HHS Region 1 | +2.034 | 0.3005 | 0.2867 | 0.0490 | 0.0490 |
| 3 | HHS Region 5 | -0.048 | 0.2600 | 0.2484 | 0.0393 | 0.0393 |

Draw 1 shows that a setting can meet the recovery criterion relative to the simple models and still have substantially more response error than another setting in the grid. The first three draws from one generating model give a targeted sensitivity. [Proposed separation of tuning and recovery criteria](https://github.com/will-s-hart/rsv-seasonality/pull/436)

## Reproduction

Use Julia 1.12.6 and the pinned profile environment at `c0cc774`. Use the four-unit teacher, its existing positive-control scenario, and the four-location weather and demography from #416. For the retained training and tuning CSVs, use the synthetic native-week design from the isolated #421 replay. Their counts are replaced by the matching positive-control draw. The scenario identifies the source fit and fixes the weekly synthetic CSV digest at `9b0ea8bdcaa6af3f4b6d30e30201571122fb5bf49de444375acfb5933decf107`. [Four-unit teacher, scenario and comparator reproduction](2026-12-15_will_pilot_four_unit_recovery.md#reproduction) · [Isolated design replay](https://github.com/will-s-hart/rsv-seasonality/pull/421)

Save the following focused diagnostic as `$DIAGNOSTIC`. Each completed setting writes its run record, fitted parameters and fixed-parameter recovery scores. A run reads the exact scenario and teacher pins through the existing recovery helpers.

```julia
include(joinpath(pwd(), "scripts", "pilot_recovery_grid_summary.jl"))
BLAS.set_num_threads(1)

demography, training_csv, tuning_csv, weather, scenario_dir, teacher_dir, output, replicate_id = ARGS
replicate = parse(Int, replicate_id)
draws, scenario = load_null_replicates(scenario_dir, replicate:replicate;
                                       teacher_variant="shared_neural")
pins = TOML.parsefile(joinpath(ROOT, "data", "analysis-inputs.toml"))["unresolved"]["climate"]
@assert scenario["weekly_sha256"] == pins["weekly_panel_sha256"]
@assert scenario["weather_sha256"] == Geo.REGIONAL_SHA
design = RetainedObservationFiles(demography, training_csv, tuning_csv)
inputs = fit_observations(design, "baseline", IDS; tuning=true)
panel, reference = build_pilot_panel(inputs, Geo.read_weather(weather), 0, IDS; tuning=true)
@assert all(row -> scenario["demography_sha256"][row.id] == row.demography_sha256, panel)
teacher = recovery_teacher(teacher_dir, scenario, panel, reference)
@assert (teacher.hidden_units, teacher.l2_penalty) == (4, 0.1)
synthetic = substitute_null_observations(panel, draws[replicate])
training_rows = recovery_training_row.(synthetic)
variant = "shared_neural"
commit = readchomp(`git rev-parse HEAD`)
tracked_changes = !isempty(readchomp(`git status --porcelain --untracked-files=no`))

for (hidden_units, l2_penalty) in RECOVERY_GRID
    (hidden_units, l2_penalty) == (teacher.hidden_units, teacher.l2_penalty) && continue
    destination = joinpath(output, "replicate-$replicate", "width-$hidden_units-l2-$l2_penalty")
    isfile(joinpath(destination, "run.toml")) && continue
    started_at = now(UTC)
    println("Starting draw $replicate, width $hidden_units, L2 $l2_penalty")
    flush(stdout)
    complete = training_fit_panel(synthetic, variant; hidden_units, reference=reference.standardised)
    training = training_fit_panel(training_rows, variant; hidden_units, reference=reference.standardised)
    fit, starts = unrestricted_training_fit(training, "nb2_offset", "beta_binomial";
        starts=NULL_REFIT_STARTS, iterations=NULL_REFIT_ITERATIONS, l2_penalty)
    scores = recovery_scores(complete, fit, variant; teacher_responses=teacher.responses)
    @assert [row.training_weeks for row in scores] == [207, 207, 208, 208]
    @assert all(row -> row.tuning_weeks == 52, scores)
    penalty = fit_penalty(fit.weights, first(training).features, l2_penalty, 0)
    @assert isapprox(sum(row -> row.training_log_likelihood, scores) - penalty, fit.score;
                     atol=1e-6, rtol=0)
    record = Dict{String,Any}(inputs.digests...,
        "commit" => commit, "tracked_changes" => tracked_changes, "synthetic" => true,
        "julia" => string(VERSION), "threads" => Threads.nthreads(),
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        "replicate" => replicate, "scenario" => scenario["scenario"],
        "scenario_run_sha256" => digest(joinpath(scenario_dir, "run.toml")),
        "scenario_weeks_sha256" => scenario["weeks_sha256"], "scenario_seed" => scenario["seed"],
        "teacher_fit" => scenario["source_fit"],
        "weekly_sha256" => scenario["weekly_sha256"], "weather_sha256" => scenario["weather_sha256"],
        "demography_sha256" => scenario["demography_sha256"],
        "screen" => "baseline", "locations" => collect(IDS), "lag_days" => 0,
        "japan_law" => "nb2_offset", "pcr_law" => "beta_binomial",
        "training_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
        "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
        "weather_mean" => vec(reference.centre), "weather_sd" => vec(reference.scale),
        "variant" => variant, "hidden_units" => hidden_units, "l2_penalty" => l2_penalty,
        "l2_penalty_value" => penalty, "starts" => NULL_REFIT_STARTS, "optimizer_seed" => SEED,
        "maximum_iterations" => NULL_REFIT_ITERATIONS, "gradient_tolerance" => NULL_REFIT_GRADIENT,
        "started_at_utc" => started_at, "finished_at_utc" => now(UTC))
    mktempdir(mkpath(dirname(destination))) do temporary
        result = mkdir(joinpath(temporary, "fit"))
        write_training_fit(result, training, fit, starts, record)
        open(joinpath(result, "scores.csv"), "w") do io
            csv(io, keys(first(scores))...)
            for score in scores
                csv(io, values(score)...)
            end
        end
        mv(result, destination)
    end
    println("Finished draw $replicate, width $hidden_units, L2 $l2_penalty, gradient $(fit.gradient_maximum)")
    flush(stdout)
end
```

```sh
for replicate in 1 2 3; do
    OPENBLAS_NUM_THREADS=1 julia --startup-file=no --threads=2 \
        --project=environments/pilot-profile "$DIAGNOSTIC" \
        "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" \
        "$POSITIVE_SCENARIO" "$FOUR_UNIT_TEACHER" "$OUT" "$replicate" || exit "$?"
done
```

Set `FIXED_FITS` to the directory holding the #416 `replicate-N/locations.csv` results for draws 1–3. The following command prints the grid gains and each selected fit's location gains and RMSE alongside the simple and fixed-setting errors.

```sh
julia --startup-file=no --project=environments/pilot-profile - "$FIXED_FITS" "$OUT" <<'JULIA'
include(joinpath(pwd(), "scripts", "pilot_recovery_grid_summary.jl"))
fixed, grid_output = ARGS
japan = collect(Geo.is_japan.(IDS))
for draw in 1:3
    name = "replicate-$draw"
    retained = plain_csv(read(joinpath(fixed, name, "locations.csv"), String))
    by_role = Dict((row["variant"], row["location_id"]) => row for row in retained)
    fixed_neural = [by_role[("shared_neural", id)] for id in IDS]
    grid = map(RECOVERY_GRID) do (width, penalty)
        (width, penalty) == (4, 0.1) && return fixed_neural
        path = joinpath(grid_output, name, "width-$width-l2-$penalty", "scores.csv")
        rows = plain_csv(read(path, String))
        return [only(row for row in rows if row["location_id"] == id) for id in IDS]
    end
    simple = [maximum(parse(Float64, by_role[(model, id)]["tuning_log_score"])
                      for model in NULL_REFIT_VARIANTS) for id in IDS]
    gains = [parse(Float64, fit[i]["tuning_log_score"]) - simple[i]
             for i in eachindex(IDS), fit in grid]
    joint = [min(maximum(gains[japan, i]), maximum(gains[.!japan, i]))
             for i in axes(gains, 2)]
    selected = argmax(joint)
    println((; draw, joint, best=RECOVERY_GRID[selected]))
    for (i, id) in enumerate(IDS)
        rmse = [parse(Float64, row["weather_response_rmse"]) for row in (
            by_role[("no_climate", id)], by_role[("linear", id)],
            fixed_neural[i], grid[selected][i])]
        println((; id, gain=gains[i, selected], harmonic_rmse=rmse[1],
                 linear_rmse=rmse[2], fixed_rmse=rmse[3], selected_rmse=rmse[4]))
    end
end
JULIA
```

The diagnostic checked the native observation design, population balance and the fixed-parameter replay of each selected training objective after accounting for the penalty. The grid summary tests passed 15 assertions on Julia 1.12.6. The reproduction command regenerated the selected setting, location gains and errors for all three draws. All score comparisons use synthetic observations through the 2017-equivalent period.

Run: 2026-12-17 01:00
