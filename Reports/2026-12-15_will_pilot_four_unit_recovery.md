# Synthetic recovery of the four-unit shared neural comparator

The shared neural model had the smallest response error in all 36 location–draw comparisons where all three fits met the gradient criterion. It had the highest 2017-equivalent log score in 32 of those 36 comparisons. In each of the nine eligible draws, its fixed teacher setting improved on both simple models in at least one location in each country.

This M3 positive control checks the model chosen provisionally for the M2 sensitivity analysis. It compares the three primary ladder rungs on synthetic draws from the same four-unit shared neural teacher with L2 coefficient 0.1. The comparison ends with fixed-parameter tuning scores and aggregate recovery error. The paired country-mixed comparison and the grid-selected null cutoff have separate reports. [Teacher and empirical scores](https://github.com/will-s-hart/rsv-seasonality/pull/408) · [Two-unit positive control](https://github.com/will-s-hart/rsv-seasonality/pull/409) · [Null grid](https://github.com/will-s-hart/rsv-seasonality/pull/413)

## Synthetic results

All 30 fits returned and 29 met the gradient criterion. Replicate 9's shared neural fit reached a maximum absolute gradient of `1.35e-4`. The table uses the nine draws passing for all three models. The gain compares shared neural with the higher-scoring simple model. Recovery error is in centered log-response units on the observed training-weather days.

| Location | Wins, harmonics / linear / shared | Shared gain, median [range] | Harmonics RMSE | Linear RMSE | Shared RMSE |
| --- | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | 1 / 0 / 8 | +22.52 [−19.57, +38.01] | 0.2395 | 0.2331 | 0.0447 |
| Okinawa | 0 / 0 / 9 | +11.29 [+2.68, +28.55] | 0.2412 | 0.2180 | 0.0456 |
| HHS Region 1 | 0 / 0 / 9 | +2.10 [+0.17, +4.33] | 0.3005 | 0.2867 | 0.0696 |
| HHS Region 5 | 2 / 1 / 6 | +0.19 [−5.49, +4.41] | 0.2600 | 0.2484 | 0.0598 |

The two-country gain at the teacher setting ranged from +0.168 to +4.413 log units on the passing draws. Including the flagged draw gives 35 shared-neural wins in 40 location comparisons, and the shared model still has the least response error in all 40. These are positive-control counts at one setting. The four-setting null refits supply the separate threshold calibration. [Paired country-mixed refits](https://github.com/will-s-hart/rsv-seasonality/pull/415) · [Null calibration](https://github.com/will-s-hart/rsv-seasonality/pull/413)

## Reproduction

Use Julia 1.12.6 and the pinned profile environment. Set `PILOT_BUNDLE` and `REGIONAL_WEATHER` to the fixed staged inputs, `FOUR_UNIT_TEACHER` to the saved training fit from #408, and `SCENARIOS` and `OUT` to fresh destinations. Generate the ten-draw positive-control scenario, or reuse the identical staged synthetic draw.

```sh
julia --startup-file=no --project=environments/pilot-profile \
  scripts/pilot_recovery_scenarios.jl "$PILOT_BUNDLE" "$REGIONAL_WEATHER" \
  "$FOUR_UNIT_TEACHER" "$SCENARIOS" fitted 202612144 10
for replicate in 1 2 3 4 5 6 7 8 9 10; do
  julia --startup-file=no --threads=1 --project=environments/pilot-profile \
    scripts/pilot_recovery_null_refit.jl "$PILOT_BUNDLE" "$REGIONAL_WEATHER" \
    "$SCENARIOS" "$OUT/replicate-$replicate" "$replicate" --teacher "$FOUR_UNIT_TEACHER" || exit "$?"
done
```

The draws preserve the original complete training and tuning observation design. Each fit uses the Japan NB2 site offset, the US beta-binomial PCR law, zero lag and eight seeded starts. Each location's three comparators score the same 52 complete simulated tuning weeks. The training optimizer and the score replay agree after accounting for the neural penalty. The run records include the scenario seed and digest, maximum gradient and objective of every start, and the producing commits. The synthetic weekly CSV SHA-256 is `9b0ea8bdcaa6af3f4b6d30e30201571122fb5bf49de444375acfb5933decf107`.

Use the `tuning_log_score` and `weather_response_rmse` columns in each replicate's `locations.csv`. Restrict the primary comparison to draws where all three fits had maximum absolute gradient at most `1e-4`. Within each draw and location, award a win to the largest score and subtract the larger harmonic or linear score from the neural score. Take medians across draws at each location. For the joint diagnostic, take the smaller of the best neural gains in the two countries on each draw. The fixed teacher setting contributes one candidate to the four-setting selection rule. [Proposed rule](https://github.com/will-s-hart/rsv-seasonality/pull/411)

Replicates 8–10 ran at clean `9fc8392`. Julia 1.11.2 passed package setup and the root suite. Julia 1.12.6 passed 26 focused recovery assertions. The fit runner checked population balance and replayed each penalized training objective.
