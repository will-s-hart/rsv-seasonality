# Shared-neural promotion on synthetic pilot nulls

**Work in progress.** Both reporting-shift replicates favored a neural setting in Hokkaido, with gains up to 11.613 log units under zero true weather response. Every completed grid had a negative both-country gain.

The M3 recovery comparison applies the empirical 2×2 shared-neural grid to synthetic 2013–2017 observations from the fitted harmonic null and Japan reporting-shift scenarios. Both have zero generating weather response. The shift increases expected Japan reports by 50% from July 2016. Its latent trajectory and native observation exposures come from the harmonic scenario. The comparison advances the tuning win counts and promotion rule. Its scope is the two null scenarios and the shared-neural rung. [Scenarios](https://github.com/will-s-hart/rsv-seasonality/pull/406) · [Simple refits](https://github.com/will-s-hart/rsv-seasonality/pull/407) · [M2 grid](https://github.com/will-s-hart/rsv-seasonality/pull/408)

## Synthetic results

For each setting and location, subtract the better harmonic or linear log score from the neural log score on the same 52 complete 2017-equivalent weeks. The largest of these gains measures the opportunity for apparent improvement from both setting and location selection. The both-country gain takes the best gain in each country for one setting, then takes the smaller of those two gains. Maximizing that quantity across settings requires one setting to improve both countries. The primary comparison requires the two simpler fits and all four neural fits to meet the selected gradient threshold of `1e-4`. A secondary comparison requires both simple fits and uses only neural settings that meet the threshold. Scores from all returned fits give a sensitivity to this convergence screen.

<!-- Results start -->
Two of ten grids have returned for each scenario. Both simple fits passed in all four. The reported gains match the convergence-screened gains in all four replicates. The harmonic-null replicate 1 fit with two units and L2 1 exceeded the gradient cutoff at `2.45e-4`. The other 15 neural fits passed. Neither harmonic-null replicate produced a positive local gain. The two reporting-shift gains in Hokkaido came from four units with L2 1. In the second replicate, the fitted Hokkaido log-weather contribution had an SD of 0.0910 on 1,461 training weather days against the generating value of zero.

| Scenario | Replicate | Converged neural fits | Largest location gain | Location and setting | Both-country gain |
| --- | ---: | ---: | ---: | --- | ---: |
| Harmonic null | 1 | 3/4 | −5.312 | Okinawa, 4 units, L2 1 | −8.173 |
| Harmonic null | 2 | 4/4 | −3.792 | Hokkaido, 4 units, L2 1 | −8.538 |
| Japan reporting shift | 1 | 4/4 | +5.438 | Hokkaido, 4 units, L2 1 | −7.316 |
| Japan reporting shift | 2 | 4/4 | +11.613 | Hokkaido, 4 units, L2 1 | −9.647 |

These replicates give a descriptive benchmark. Estimating an upper-tail cutoff still requires the remaining grids. The work is stacked on the [fixed-width null comparisons](https://github.com/will-s-hart/rsv-seasonality/blob/901a613d3f73793ad136af45cfaa53d80fbf9120/Reports/2026-12-14_will_pilot_shared_neural_null.md).
<!-- Results end -->

In the empirical M2 comparison, the largest local gain was 62.606 log units in Hokkaido. The both-country gain was −2.556 log units, with the US gain coming from HHS Region 5. Both were attained by four units with L2 0.1. The empirical comparison therefore fails the proposed both-country promotion condition for any nonnegative gain threshold. [Empirical paired deltas](https://github.com/will-s-hart/rsv-seasonality/pull/408) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

## Reproduction and checks

Use Julia 1.12.6 and the pinned pilot-profile environment. Set `PILOT_BUNDLE` and `REGIONAL_WEATHER` to the staged panel and daily regional weather. Set `SCENARIOS` to the parent of the `harmonic-null` and `japan-reporting-shift` scenario directories from #406. Place or link the corresponding #407 refits at `$SIMPLE_REFITS/harmonic-null/replicate-N` and `$SIMPLE_REFITS/japan-reporting-shift/replicate-N`, where `N` is the replicate ID. Set `GRID_REFITS` to the grid result directory and `FIRST_REPLICATE` and `LAST_REPLICATE` to the chosen inclusive range. The run writes separate shards so completed fits carry over when the command resumes.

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

The refits use the Japan NB2 site offset, the US beta-binomial observation law, zero-day weather lag, and eight seeded starts. The runner checks daily population balance and recovers the fitted objective from the penalized training likelihood. Every shard records the generating draw hash, settings, source commit, objective and gradient for each start. The summary pairs only complete grids on the same synthetic draws and reports convergence alongside their returned scores. Julia 1.11.2 passed package setup and the root suite. Julia 1.12.6 passed 13 focused checks covering score pairing, convergence screening and the use of one neural setting for both countries. [Summary command](../scripts/pilot_recovery_grid_summary.jl) · [Summary tests](../test/pilot_recovery_grid_summary.jl)
