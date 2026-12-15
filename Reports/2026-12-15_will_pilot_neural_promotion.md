# Shared-neural promotion on synthetic pilot nulls

In the first two reporting-shift draws, the best shared-neural score improved over the stronger simple comparator in Hokkaido by 5.44 and 11.61 log units under a zero weather effect. Every completed grid gave a negative gain when a single setting had to improve both countries. [M3 recovery plan](../notes/analysis-plan.md#m3-recovery-on-the-pilot-weather)

## Synthetic results

The two null scenarios use harmonic forcing. One also changes the expected Japan reports by a factor of 1.5 from July 2016. The refits reuse the pilot observation design and the four width and L2 penalty settings in the empirical grid. This experiment advances M3's tuning win counts and promotion rule for the shared-neural comparator. It stops at matched synthetic null refits and does not set the freeze. [Scenario generation](https://github.com/will-s-hart/rsv-seasonality/pull/406) · [Simple refits](https://github.com/will-s-hart/rsv-seasonality/pull/407) · [Empirical grid](https://github.com/will-s-hart/rsv-seasonality/pull/408)

For each neural setting and location, subtract the better harmonic or linear log score on the same 52 complete 2017-equivalent weeks. For each setting, take the best location gain in each country and use the smaller of those two gains. The selection statistic is the largest such value over the four settings. The primary summary requires the selected fits for both simple models and every neural setting to meet the maximum absolute gradient threshold of `1e-4`. A sensitivity uses only the passing neural settings when both simple fits pass. The all-returned gains show what happens without the gradient filter.

<!-- Results start -->

| Scenario | Completed grids | All six fits pass | Largest local gain, all returned | Largest selection statistic, all returned | Largest selection statistic, all six pass |
| --- | ---: | ---: | ---: | ---: | ---: |
| Harmonic null | 2 of 10 | 1 | −3.792 | −8.173 | −8.538 |
| Japan reporting shift | 2 of 10 | 2 | +11.613 | −7.316 | −7.316 |

The convergence sensitivity agrees with the all-returned selection statistic for all four grids. The only selected fit above the cutoff was harmonic-null draw 1, two units with L2 1, at `2.45e-4`. Every completed grid has the same number of comparable weeks per location. Per-location winners among fully converged grids are below. The best neural setting can vary across locations in this table.

| Scenario | Location | Harmonic wins | Linear wins | Shared-neural wins |
| --- | --- | ---: | ---: | ---: |
| Harmonic null | Hokkaido | 1 | 0 | 0 |
| Harmonic null | Okinawa | 1 | 0 | 0 |
| Harmonic null | HHS Region 1 | 1 | 0 | 0 |
| Harmonic null | HHS Region 5 | 1 | 0 | 0 |
| Japan reporting shift | Hokkaido | 0 | 0 | 2 |
| Japan reporting shift | Okinawa | 2 | 0 | 0 |
| Japan reporting shift | HHS Region 1 | 2 | 0 | 0 |
| Japan reporting shift | HHS Region 5 | 2 | 0 | 0 |

<!-- Results end -->

The provisional benchmark takes the larger of zero and the highest selection statistic across both null scenarios. The available draws support a descriptive benchmark of zero log units. The empirical statistic was −2.556 log units, below any nonnegative benchmark. More null draws are needed to characterize the upper tail. A positive empirical result would also require the positive-control recovery check before promotion. Will and Torkel own the choice in the freeze. [Empirical paired deltas](https://github.com/will-s-hart/rsv-seasonality/pull/408) · [Positive-control recovery](https://github.com/will-s-hart/rsv-seasonality/pull/409) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

## Reproduction

Use Julia 1.12.6 and the pinned pilot-profile environment. Set `PILOT_BUNDLE` and `REGIONAL_WEATHER` to the staged panel and daily regional weather. Set `SCENARIOS` to the directory containing the `harmonic-null` and `japan-reporting-shift` scenarios from #406. Place or link the corresponding #407 refits at `$SIMPLE_REFITS/harmonic-null/replicate-N` and `$SIMPLE_REFITS/japan-reporting-shift/replicate-N`, with `N` the replicate ID. Set `GRID_REFITS` to the grid result directory and set the inclusive replicate range. The commands skip completed refit shards when resuming.

```sh
julia --startup-file=no --threads=1 --project=environments/pilot-profile - \
  "$PILOT_BUNDLE" "$REGIONAL_WEATHER" "$SCENARIOS" "$GRID_REFITS" \
  "$FIRST_REPLICATE" "$LAST_REPLICATE" <<'JULIA'
include(joinpath(pwd(), "scripts", "pilot_recovery_grid_summary.jl"))
BLAS.set_num_threads(1)
bundle, weather, scenarios, results, first_replicate, last_replicate = ARGS
for replicate in parse(Int, first_replicate):parse(Int, last_replicate)
    for (hidden_units, l2_penalty) in RECOVERY_GRID, scenario in RECOVERY_NULL_SCENARIOS
        output = joinpath(results, scenario, "replicate-$replicate", "width-$hidden_units-l2-$l2_penalty")
        isfile(joinpath(output, "run.toml")) && continue
        run_null_refit(bundle, weather, joinpath(scenarios, scenario), output, replicate:replicate;
                       shared_null=(; hidden_units, l2_penalty))
    end
end
JULIA
julia --startup-file=no --project=environments/pilot-profile \
  scripts/pilot_recovery_grid_summary.jl "$SIMPLE_REFITS" "$GRID_REFITS" \
  "$FIRST_REPLICATE" "$LAST_REPLICATE"
```

The refits use the Japan NB2 site offset, the US beta-binomial observation law, zero-day weather lag, and eight seeded starts. The runner compares the penalized training likelihood with the selected objective. Each run record gives the synthetic draw digest and settings, code commit, objective and maximum absolute gradient for each start. To reproduce the primary win counts from the summary, select rows with both simple fits and all four neural fits passing and count the winner columns within each scenario and location. [Summary command](../scripts/pilot_recovery_grid_summary.jl) · [Summary tests](../test/pilot_recovery_grid_summary.jl)
