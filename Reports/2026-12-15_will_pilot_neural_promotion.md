# Shared-neural promotion on synthetic pilot nulls

Shared neural improved on the better simple model in at least one location in 7 of 15 complete synthetic null grids. One setting cleared zero in both countries in 0 of 15 grids. [M3 recovery plan](../notes/analysis-plan.md#m3-recovery-on-the-pilot-weather)

## Synthetic results

The two null scenarios use harmonic forcing. One also changes the expected Japan reports by a factor of 1.5 from July 2016. The refits reuse the pilot observation design and the four width and L2 penalty settings in the empirical grid. This experiment advances M3's tuning win counts and promotion rule for the shared-neural comparator. The scope is the matched synthetic null refits. [Scenario generation](https://github.com/will-s-hart/rsv-seasonality/pull/406) · [Simple refits](https://github.com/will-s-hart/rsv-seasonality/pull/407) · [Empirical grid](https://github.com/will-s-hart/rsv-seasonality/pull/408)

For each neural setting and location, subtract the better harmonic or linear log score on the same 52 complete 2017-equivalent weeks. For each setting, take the best location gain in each country and use the smaller of those two gains. The selection statistic is the largest such value over the four settings. The primary summary requires the selected fits for both simple models and every neural setting to meet the maximum absolute gradient threshold of `1e-4`. A sensitivity uses only the passing neural settings when both simple fits pass. The all-returned gains describe the comparison before the gradient filter.

<!-- Results start -->

| Scenario | Completed grids | All six fits pass | Largest local gain, all returned | Largest selection statistic, all returned | Largest selection statistic, all six pass |
| --- | ---: | ---: | ---: | ---: | ---: |
| Harmonic null | 7 of 10 | 5 | +2.715 | −1.305 | −1.305 |
| Japan reporting shift | 8 of 10 | 6 | +11.613 | −5.948 | −5.948 |

Both simple models passed in 15 of 15 grids, and 56 of 60 selected neural fits met the gradient criterion. The selection statistic using only passing settings agreed with the all-returned statistic in 15 of 15 evaluable grids.

| Scenario | Grids with a positive local gain | Grids above zero in both countries | Fully converged grids above zero in both countries |
| --- | ---: | ---: | ---: |
| Harmonic null | 2 of 7 | 0 of 7 | 0 of 5 |
| Japan reporting shift | 5 of 8 | 0 of 8 | 0 of 6 |

Per-location winners among fully converged grids are below. The best neural setting can vary across locations in this table.

| Scenario | Location | Harmonic wins | Linear wins | Shared-neural wins | Ties |
| --- | --- | ---: | ---: | ---: | ---: |
| Harmonic null | Hokkaido | 5 | 0 | 0 | 0 |
| Harmonic null | Okinawa | 5 | 0 | 0 | 0 |
| Harmonic null | HHS Region 1 | 3 | 0 | 2 | 0 |
| Harmonic null | HHS Region 5 | 5 | 0 | 0 | 0 |
| Japan reporting shift | Hokkaido | 1 | 1 | 4 | 0 |
| Japan reporting shift | Okinawa | 5 | 0 | 1 | 0 |
| Japan reporting shift | HHS Region 1 | 6 | 0 | 0 | 0 |
| Japan reporting shift | HHS Region 5 | 6 | 0 | 0 | 0 |

Across complete grids, 36 of 224 harmonic-null starts and 43 of 256 reporting-shift starts met the gradient threshold before the additional selected-fit polish. Median best-three objective spreads were 3.830 and 0.001 log units, with maxima of 40.676 and 38.072. For each fit, the spread is the third-lowest recorded objective minus the lowest among the eight starts.

<!-- Results end -->

The provisional benchmark takes the larger of zero and the highest selection statistic across complete, fully converged grids in both null scenarios. It gives a descriptive benchmark of 0 log units. The empirical statistic was −2.556 log units. These draws leave the upper tail and prospective false-promotion rate uncertain. A positive empirical result would also require the positive-control recovery check before promotion. Will and Torkel own the choice in the freeze. [Empirical paired deltas](https://github.com/will-s-hart/rsv-seasonality/pull/408) · [Positive-control recovery](https://github.com/will-s-hart/rsv-seasonality/pull/416) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

Harmonic-null draw 8 still needs all four settings. Harmonic-null draw 9 still needs all four settings. Harmonic-null draw 10 still needs all four settings. Japan reporting-shift draw 9 still needs all four settings. Japan reporting-shift draw 10 still needs all four settings. Completed settings can be reused.

## Reproduction

Use Julia 1.12.6 and the pinned pilot-profile environment. Set `PILOT_BUNDLE` and `REGIONAL_WEATHER` to the staged panel and daily regional weather. Set `SCENARIOS` to the directory containing the `harmonic-null` and `japan-reporting-shift` scenarios from #406. Place or link the corresponding #407 refits at `$SIMPLE_REFITS/harmonic-null/replicate-N` and `$SIMPLE_REFITS/japan-reporting-shift/replicate-N`, with `N` the replicate ID. Set `GRID_REFITS` to a new grid directory to reproduce this table, or use an existing directory to resume from completed settings. Set `HARMONIC_REPLICATES` and `SHIFT_REPLICATES` to the comma-separated draw IDs below.

<!-- Replicates start -->

The table uses harmonic-null draws `1,2,3,4,5,6,7` and reporting-shift draws `1,2,3,4,5,6,7,8`.

<!-- Replicates end -->

```sh
julia --startup-file=no --threads=1 --project=environments/pilot-profile - \
  "$PILOT_BUNDLE" "$REGIONAL_WEATHER" "$SCENARIOS" "$GRID_REFITS" \
  "$HARMONIC_REPLICATES" "$SHIFT_REPLICATES" <<'JULIA'
include(joinpath(pwd(), "scripts", "pilot_recovery_grid_summary.jl"))
BLAS.set_num_threads(1)
bundle, weather, scenarios, results = ARGS[1:4]
for (scenario, draw_ids) in zip(RECOVERY_NULL_SCENARIOS, ARGS[5:6])
    for replicate in parse.(Int, split(draw_ids, ',')), (hidden_units, l2_penalty) in RECOVERY_GRID
        output = joinpath(results, scenario, "replicate-$replicate", "width-$hidden_units-l2-$l2_penalty")
        isfile(joinpath(output, "run.toml")) && continue
        run_null_refit(bundle, weather, joinpath(scenarios, scenario), output, replicate:replicate;
                       shared_null=(; hidden_units, l2_penalty))
    end
end
JULIA
julia --startup-file=no --project=environments/pilot-profile \
  scripts/pilot_recovery_grid_summary.jl "$SIMPLE_REFITS" "$GRID_REFITS" \
  1 10
```

The refits use the Japan NB2 site offset, the US beta-binomial observation law, zero-day weather lag, and eight seeded starts. The runner compares the penalized training likelihood with the selected objective. Each run record gives the synthetic draw digest and settings, code commit, objective and maximum absolute gradient for each start. To reproduce the primary win counts from the summary, select rows with both simple fits and all four neural fits passing and count the winner columns within each scenario and location. [Summary command](../scripts/pilot_recovery_grid_summary.jl) · [Summary tests](../test/pilot_recovery_grid_summary.jl)
