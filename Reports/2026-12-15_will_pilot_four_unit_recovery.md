**Work in progress**

# Four-unit shared-neural recovery on pilot weather

In two matched synthetic draws, the shared neural refit recovered the generating weather response most closely at all four locations. It won seven of eight location-level 2017-equivalent comparisons. The best gain over the simpler fits in the US was 1.60 log units on the first draw and 0.17 on the second, even though the best Japan gains were 38.01 and 8.80. The two-country promotion rule therefore has limited room for a positive threshold on these draws.

This advances M3's paired tuning win counts and supported-weather recovery. The comparison includes harmonics, linear weather and the shared neural model on replicates 1 and 2. The remaining three-model replicates and paired country-mixed refits are in progress. [M3 plan](../notes/analysis-plan.md#m3-recovery-on-the-pilot-weather)

## Synthetic results

All six selected fits passed the maximum-gradient criterion. The table gives medians and ranges across the two replicates. Each score gain compares shared neural with the higher-scoring of harmonics and linear weather on 52 common complete native weeks per location. The response errors are in centered log transmission units.

| Location | Wins, harmonics / linear / shared | Shared log score gain | Harmonics RMSE | Linear RMSE | Shared RMSE |
| --- | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | 0 / 0 / 2 | +23.41 [+8.80, +38.01] | 0.2395 | 0.2330 [0.2329, 0.2331] | 0.0754 [0.0325, 0.1183] |
| Okinawa | 0 / 0 / 2 | +9.55 [+8.13, +10.98] | 0.2412 | 0.2198 [0.2181, 0.2215] | 0.0674 [0.0339, 0.1009] |
| HHS Region 1 | 0 / 0 / 2 | +0.88 [+0.17, +1.60] | 0.3005 | 0.2869 [0.2867, 0.2870] | 0.0888 [0.0339, 0.1436] |
| HHS Region 5 | 1 / 0 / 1 | −2.72 [−5.49, +0.05] | 0.2600 | 0.2485 [0.2484, 0.2486] | 0.0804 [0.0324, 0.1285] |

The selected shared-neural maximum gradient was `5.81e-5` in replicate 1 and `5.68e-9` in replicate 2. The respective best-three initial objective spreads were 16.55 and 0.195. The largest selected gradients were `1.51e-5` for harmonics and `1.19e-7` for linear weather.

The pilot freeze draft would require a neural score gain above the same cutoff at one or more locations in each country. For a replicate, take the smaller of the best within-Japan and within-US gains to obtain the largest cutoff the draw could clear, with strict inequality. Across the two draws these values are 1.598 and 0.168 log units. This calculation uses paired location gains and leaves the prediction and recovery requirements separate. [Draft promotion rule](https://github.com/will-s-hart/rsv-seasonality/pull/411)

## Design

This M3 positive control uses ten synthetic draws from the converged four-unit shared-neural pilot fit with L2 penalty 0.1. The scenario uses seed `202612144` and preserves the native weekly Japan sentinel-site and US PCR-test exposures. The full ladder is harmonics, linear weather, the same shared-neural specification as the teacher, and a country-mixed neural readout with four hidden units, common L2 of 0.1 and deviation L2 of 0.4. The mixed model tests how a country-specific readout behaves when the generating response is shared. [Teacher fit](https://github.com/will-s-hart/rsv-seasonality/pull/408) · [Scenario handoff](https://github.com/will-s-hart/rsv-seasonality/pull/409) · [Mixed specification](https://github.com/will-s-hart/rsv-seasonality/pull/410)

Refits use complete synthetic 2013–2016 native weeks (207 per Japan location, 208 per US region), eight seeded starts, zero-day weather lag, Japan NB2 with the sentinel-site offset and US beta-binomial PCR. Each model runs forward with fixed parameters and scores the same 52 complete synthetic 2017 weeks per location. The primary win counts compare the four location scores separately, using replicates where every model in the comparison meets maximum absolute gradient at most `1e-4`. The recovery metric is RMSE in the daily weather contribution to log transmission across 1,461 observed 2013–2016 weather days per location. Subtract each response's within-location mean before computing error. Harmonics have zero weather contribution.

## Reproduce

Use Julia 1.12.6, the staged panel and the pinned regional weather. Set `FOUR_UNIT_TEACHER` to the saved four-unit/L2 0.1 fit from [#408](https://github.com/will-s-hart/rsv-seasonality/pull/408). Choose fresh output directories.

```sh
julia --startup-file=no --project=environments/pilot-profile \
  scripts/pilot_recovery_scenarios.jl "$PILOT_BUNDLE" "$REGIONAL_WEATHER" \
  "$FOUR_UNIT_TEACHER" "$SCENARIOS" fitted 202612144 10
for replicate in 1 2 3 4 5 6 7 8 9 10; do
  julia --startup-file=no --threads=1 --project=environments/pilot-profile \
    scripts/pilot_recovery_null_refit.jl "$PILOT_BUNDLE" "$REGIONAL_WEATHER" \
    "$SCENARIOS" "$OUT/replicate-$replicate" "$replicate" --teacher "$FOUR_UNIT_TEACHER" || exit "$?"
done
for replicate in 1 2 3 4 5 6 7 8 9 10; do
  julia --startup-file=no --threads=1 --project=environments/pilot-profile \
    scripts/pilot_recovery_null_refit.jl "$PILOT_BUNDLE" "$REGIONAL_WEATHER" \
    "$SCENARIOS" "$OUT/mixed-$replicate" "$replicate" --country-mixed 4 0.1 0.4 \
    --teacher "$FOUR_UNIT_TEACHER" || exit "$?"
done
```

The staged synthetic weekly CSV SHA-256 is `9b0ea8bdcaa6af3f4b6d30e30201571122fb5bf49de444375acfb5933decf107`. Compare scores in `locations.csv` within the same replicate and location. Use `training_converged` to restrict the primary comparisons. Report the median and range of `weather_response_rmse` across those replicates. The best-three objective spread uses the three smallest objectives among the eight initial starts before the selected-fit polish. The per-fit records give the objectives, gradient maxima, seed and input digests.

Julia 1.11.2 passed the package setup and the root tests. Julia 1.12.6 passed 51 focused recovery assertions, covering native training and tuning selection, the scenario inputs and the shared and mixed specifications. Each refit checks population balance and compares the negative replayed training log likelihood plus the penalty with the optimized training objective.

The first three-model replicate ran at clean `a129a49`. Replicate 2 ran at clean `0333101`, which adds the country-mixed option and preserves the other comparators' settings and fitting formulas.
