# Tuning selection and response recovery in the four-unit positive control

All six fits on synthetic draw 4 met the `1e-4` gradient cutoff. The tuning rule selected two hidden units with L2 1 and a two-country gain of +3.813 log units. Its centred response error was lower than both simple models in one of four locations. The fixed four-unit, L2-0.1 fit gained +2.682 log units and recovered the response more closely than both simple fits at all four locations. [Fixed-setting recovery](2026-12-15_will_pilot_four_unit_recovery.md) · [Promotion proposal #436](https://github.com/will-s-hart/rsv-seasonality/pull/436)

This result advances the [M3 promotion proposal](https://github.com/will-s-hart/rsv-seasonality/issues/425). It applies the four-setting tuning rule to the existing synthetic four-unit teacher and compares the winning settings’ recovery on the observed 2013–2016 weather days. The result stops at model selection and response recovery on synthetic outcomes.

## Scoring and recovery

For each neural setting and location, subtract the better simple model’s log score on the same 52 complete 2017-equivalent weeks. For that setting take the best location gain in each country, then the smaller of those two. The setting that maximises that statistic wins the tuning comparison. A complete grid qualifies when both simple fits and all four neural fits meet the maximum absolute gradient cutoff.

For the recovery check, centre each fitted and generating log response within location over the same 1,461 training-weather days and compute RMSE. At each location compare a setting’s median RMSE with each simple fit’s median on the same draws. This second test can use any draw where that setting and the two simple fits qualify. Each draw’s tuning winner can vary across the positive control. The per-setting median evaluates a fixed setting.

## Results

All six fits returned for 10 of 10 draws and 6 qualified. The tuning winner cleared zero in 6 of the 6 qualified draws. Across those qualified draws, the selected setting beat both simple tuning scores in 20 of 24 location–draw pairs and had lower response error than both simple fits in 21 of 24.

The four central columns give two-country tuning gains in log units. The winner column uses only grids where all six fits qualified.

| Draw | Width 2, L2 0.1 | Width 2, L2 1 | Width 4, L2 1 | Width 4, L2 0.1 | Winner width / L2 | Fits qualified |
| ---: | ---: | ---: | ---: | ---: | --- | ---: |
| 1 | +1.957 | +0.056 | -0.751 | +1.598 | 2 / 0.1 | 6/6 |
| 2 | -2.172 | -1.855 | -2.478 | +0.168 | — | 5/6 |
| 3 | -4.959 | -2.152 | -3.387 | +2.034 | 4 / 0.1 | 6/6 |
| 4 | +0.164 | +3.813 | +1.153 | +2.682 | 2 / 1 | 6/6 |
| 5 | -1.173 | +0.633 | -0.577 | +2.101 | — | 5/6 |
| 6 | +3.727 | +3.396 | +3.870 | +4.413 | 4 / 0.1 | 6/6 |
| 7 | +2.950 | +3.228 | -2.259 | +3.694 | 4 / 0.1 | 6/6 |
| 8 | +1.633 | +1.574 | -0.958 | +2.874 | — | 5/6 |
| 9 | +1.982 | +2.552 | -4.045 | +1.787 | — | 5/6 |
| 10 | -2.834 | -2.639 | -2.652 | +1.957 | 4 / 0.1 | 6/6 |

Gradient flags excluded draw 2 (width 4 / L2 1 at `0.00010457`), draw 5 (width 4 / L2 1 at `0.00016031`), draw 8 (width 4 / L2 1 at `0.00025411`), draw 9 (width 4 / L2 0.1 at `0.00013528`).

A separate draw-9 sensitivity substitutes its gradient-qualified Newton continuation for the flagged standard width-four fit. Width 2 with L2 1 still has the highest tuning gain at +2.552 log units and recovers the response better than both simple fits in two locations. The standard fit determines draw 9’s primary eligibility. [Newton continuation](https://github.com/will-s-hart/rsv-seasonality/blob/210ee0c8d953c5a76eccaa51f9059fbb7db37284/reports/2026-12-17_will_four_unit_draw9_convergence.md)

Draw 4 illustrates the difference between tuning and recovery.

| Location | Tuning winner RMSE | Harmonics RMSE | Linear RMSE | Fixed four-unit RMSE |
| --- | ---: | ---: | ---: | ---: |
| Hokkaido | 0.2397 | 0.2395 | 0.2331 | 0.1045 |
| Okinawa | 0.1275 | 0.2412 | 0.2175 | 0.1146 |
| HHS Region 1 | 0.2952 | 0.3005 | 0.2863 | 0.1107 |
| HHS Region 5 | 0.2487 | 0.2600 | 0.2483 | 0.0999 |

The setting-specific recovery medians use each setting’s own convergence-qualified matches. Each cell gives neural RMSE with the better of the two simple-model medians in parentheses.

| Width / L2 | Matched draws | Hokkaido | Okinawa | HHS Region 1 | HHS Region 5 |
| --- | ---: | --- | --- | --- | --- |
| 2 / 0.1 | 10 | 0.2235 (0.2331) | 0.1389 (0.2177) | 0.2694 (0.2866) | 0.2298 (0.2483) |
| 2 / 1 | 10 | 0.2375 (0.2331) | 0.1276 (0.2177) | 0.2938 (0.2866) | 0.2480 (0.2483) |
| 4 / 1 | 7 | 0.1708 (0.2331) | 0.1193 (0.2175) | 0.2185 (0.2864) | 0.1881 (0.2483) |
| 4 / 0.1 | 9 | 0.0447 (0.2331) | 0.0456 (0.2180) | 0.0696 (0.2867) | 0.0598 (0.2484) |

Width 4 with L2 0.1 was the tuning winner in 4 of 6 qualified draws. Width 2 with L2 1 won draw 4. Across its matched draws, its median response error exceeded the better simple-model median in Hokkaido and HHS Region 1.

These comparisons use one known generating response. The reported empirical 2017 grid gain of −2.556 log units remains below the proposed prediction threshold. Will and Torkel decide the promotion rule in #436.

## Reproduction

Use Julia 1.12.6 and the pinned profile environment. The existing #416 fits supply the harmonics, linear and fixed width-four L2-0.1 records. The three alternate settings use eight seeded starts on the same synthetic counts and retain the fitted-gradient and response-error records. The comparison reads only synthetic recovery results. [Fixed fits](2026-12-15_will_pilot_four_unit_recovery.md#reproduction) · [Draws 1–3](https://github.com/will-s-hart/rsv-seasonality/blob/5046861d5e90ac3c351281f60039cb69dd5e03bc/reports/2026-12-17_will_pilot_positive_grid.md#reproduction) · [Draws 4–6](https://github.com/will-s-hart/rsv-seasonality/blob/bea46ae40509edda9c4aadcf810d209bb0f7ba9b/reports/2026-12-17_will_pilot_positive_grid_extension.md) · [Later draws](https://github.com/will-s-hart/rsv-seasonality/blob/4ba7ac873eedbef020d90917c7996c15641175ca/reports/2026-12-17_will_pilot_positive_grid_late.md)

Run the linked shard commands and combine the corresponding `locations.csv`, `scores.csv` and `run.toml` records by draw, setting and location. Use the same native week counts and response support from each run. Qualify the grid and compute the tuning and recovery statistics as specified above. Create `NEW_SUMMARY_DIR` and save the replay code below as `SUMMARY_REPLAY`. The command writes `grids.csv`, `selected_locations.csv` and `recovery_by_setting.csv`.

```sh
julia --startup-file=no --threads=1 --project=environments/pilot-profile "$SUMMARY_REPLAY" \
  "$FIXED_DRAW_1" "$FIXED_DRAWS_2_TO_7" "$FIXED_DRAWS_8_TO_10" \
  "$GRID_DRAWS_1_TO_3" "$GRID_DRAWS_4_TO_6" "$GRID_LATER_DRAWS" "$NEW_SUMMARY_DIR"
```

Use the reference fit from the standard #416 command for draw 9. Its separately continued fit is a [gradient sensitivity](https://github.com/will-s-hart/rsv-seasonality/blob/210ee0c8d953c5a76eccaa51f9059fbb7db37284/reports/2026-12-17_will_four_unit_draw9_convergence.md).

<details>
<summary>Paired summary replay</summary>

```julia
include(joinpath(pwd(), "scripts", "pilot_recovery_grid_summary.jl"))
using Statistics

fixed_first, fixed_middle, fixed_last, initial_grid, extension_grid, late_grid, output = ARGS
const FIXED_NEURAL = (4, 0.1)
const GRADIENT_LIMIT = 1e-4
const JAPAN = collect(Geo.is_japan.(IDS))

function metrics(rows, gradient)
    @assert length(rows) == length(IDS) && isfinite(gradient) && gradient >= 0
    ordered = [only(row for row in rows if row["location_id"] == id) for id in IDS]
    @assert parse.(Int, getindex.(ordered, "training_weeks")) == [207, 207, 208, 208]
    @assert all(row -> row["tuning_weeks"] == "52" && row["training_weather_days"] == "1461", ordered)
    score = parse.(Float64, getindex.(ordered, "tuning_log_score"))
    rmse = parse.(Float64, getindex.(ordered, "weather_response_rmse"))
    @assert all(isfinite, score) && all(isfinite, rmse)
    return (; gradient, score, rmse)
end

function read_fixed(rows, variant)
    local_rows = filter(row -> row["variant"] == variant, rows)
    gradient = parse(Float64, only(unique(getindex.(local_rows, "training_gradient_maximum"))))
    @assert all(row -> parse(Bool, row["training_converged"]) == (gradient <= GRADIENT_LIMIT), local_rows)
    return metrics(local_rows, gradient)
end

function read_setting(grid, draw, setting, scenario_sha, four_unit)
    setting == FIXED_NEURAL && return four_unit
    width, penalty = setting
    directory = joinpath(grid, "replicate-$draw", "width-$width-l2-$penalty")
    file = joinpath(directory, "scores.csv")
    isfile(file) || return nothing
    run = TOML.parsefile(joinpath(directory, "run.toml"))
    @assert run["synthetic"] && run["replicate"] == draw && run["scenario_weeks_sha256"] == scenario_sha
    @assert (run["hidden_units"], run["l2_penalty"]) == setting
    return metrics(plain_csv(read(file, String)), run["selected_fit"]["gradient_maximum"])
end

qualified(fit) = !isnothing(fit) && fit.gradient <= GRADIENT_LIMIT
results = map(1:10) do draw
    fixed = draw == 1 ? fixed_first : draw <= 7 ? fixed_middle : fixed_last
    grid = draw <= 3 ? initial_grid : draw <= 6 ? extension_grid : late_grid
    fixed_dir = joinpath(fixed, "replicate-$draw")
    record = TOML.parsefile(joinpath(fixed_dir, "run.toml"))
    @assert record["synthetic"] && (record["hidden_units"], record["l2_penalty"]) == FIXED_NEURAL
    rows = plain_csv(read(joinpath(fixed_dir, "locations.csv"), String))
    harmonic, linear, four_unit = (read_fixed(rows, variant) for variant in (NULL_REFIT_VARIANTS..., "shared_neural"))
    candidates = map(setting -> read_setting(grid, draw, setting, record["scenario_weeks_sha256"], four_unit), RECOVERY_GRID)
    best_simple = max.(harmonic.score, linear.score)
    gains = map(fit -> isnothing(fit) ? fill(NaN, length(IDS)) : fit.score - best_simple, candidates)
    joint = map(gain -> min(maximum(gain[JAPAN]), maximum(gain[.!JAPAN])), gains)
    complete = all(!isnothing, candidates)
    passes = qualified(harmonic) && qualified(linear) && all(qualified, candidates)
    winner = passes ? argmax(joint) : nothing
    passes && @assert joint[winner] == recovery_grid_gains(hcat(gains...)).both_countries
    (; draw, harmonic, linear, four_unit, candidates, gains, joint, complete, passes, winner)
end

open(joinpath(output, "grids.csv"), "w") do io
    csv(io, "draw", "fit_count", "passing_simple_fits", "passing_neural_fits", "qualified_grid",
        "winner_width", "winner_penalty", "two_country_gain", "width2_l2_0.1_gain", "width2_l2_1_gain",
        "width4_l2_1_gain", "width4_l2_0.1_gain", "harmonic_gradient", "linear_gradient",
        "width2_l2_0.1_gradient", "width2_l2_1_gradient", "width4_l2_1_gradient", "width4_l2_0.1_gradient")
    for row in results
        width, penalty = isnothing(row.winner) ? ("", "") : RECOVERY_GRID[row.winner]
        gain = isnothing(row.winner) ? "" : row.joint[row.winner]
        gradients = map(fit -> isnothing(fit) ? "" : fit.gradient, row.candidates)
        csv(io, row.draw, count(!isnothing, row.candidates) + 2, count(qualified, (row.harmonic, row.linear)),
            count(qualified, row.candidates), row.passes, width, penalty, gain, row.joint...,
            row.harmonic.gradient, row.linear.gradient, gradients...)
    end
end

selected = filter(row -> row.passes, results)
open(joinpath(output, "selected_locations.csv"), "w") do io
    csv(io, "draw", "location", "selected_gain", "selected_rmse", "harmonic_rmse", "linear_rmse", "fixed_rmse")
    for row in selected, (i, id) in enumerate(IDS)
        fit = row.candidates[row.winner]
        csv(io, row.draw, id, row.gains[row.winner][i], fit.rmse[i], row.harmonic.rmse[i],
            row.linear.rmse[i], row.four_unit.rmse[i])
    end
end

open(joinpath(output, "recovery_by_setting.csv"), "w") do io
    csv(io, "width", "penalty", "location", "matched_draws", "harmonic_median", "linear_median",
        "neural_median", "below_both", "matched_draw_ids")
    for (i, (width, penalty)) in enumerate(RECOVERY_GRID)
        matched = filter(row -> qualified(row.harmonic) && qualified(row.linear) && qualified(row.candidates[i]), results)
        isempty(matched) && continue
        for (j, id) in enumerate(IDS)
            harmonic = median(row.harmonic.rmse[j] for row in matched)
            linear = median(row.linear.rmse[j] for row in matched)
            neural = median(row.candidates[i].rmse[j] for row in matched)
            csv(io, width, penalty, id, length(matched), harmonic, linear, neural,
                neural < min(harmonic, linear), join(getproperty.(matched, :draw), ":"))
        end
    end
end

println("Complete grids = ", count(row -> row.complete, results), "/", length(results))
println("Gradient-qualified grids = ", length(selected), "/", length(results))
println("Gradient-qualified grids clearing zero = ", count(row -> row.joint[row.winner] > 0, selected))
println("Location tuning wins = ", sum(count(>(0), row.gains[row.winner]) for row in selected; init=0))
println("Location recovery wins = ", sum(count(row.candidates[row.winner].rmse .< min.(row.harmonic.rmse, row.linear.rmse)) for row in selected; init=0))
```

</details>
