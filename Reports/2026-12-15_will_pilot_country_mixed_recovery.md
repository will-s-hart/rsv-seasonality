**Work in progress**

# Country-mixed recovery on pilot weather

On the first four-unit shared-neural synthetic draw, the country-mixed refit won in Okinawa by 1.44 log units over the shared fit. The shared fit won in Hokkaido and HHS Region 1, and harmonics won in HHS Region 5. The shared model recovered the generating response more closely at all four locations. This is one paired draw from a model with a common generating response in both countries. [Four-unit positive control](https://github.com/will-s-hart/rsv-seasonality/blob/9aa1aff6a1c91dee2bb0125d67095f3c1e87d3ce/Reports/2026-12-15_will_pilot_four_unit_recovery.md)

This advances M3's per-location tuning win counts and supported-weather response comparisons. The secondary country-mixed model uses four hidden units, common L2 of 0.1, and deviation L2 of 0.4. The handoff stops at the completed paired refits. Further positive-control, harmonic-null and Japan reporting-shift refits remain in progress. [M3 plan](../notes/analysis-plan.md#m3-recovery-on-the-pilot-weather) · [Country-mixed specification](https://github.com/will-s-hart/rsv-seasonality/pull/410)

## Synthetic shared-teacher draw 1

All four selected fits met the maximum absolute gradient criterion of `1e-4`. The country-mixed fit reached `7.53e-5`. Two of its eight initial starts met the threshold, and the three best initial objectives spanned 27.21 units before selected-fit polish. Each score gain is evaluated within a location on 52 common native weeks.

| Location | Tuning winner | Mixed log score | Mixed gain vs best simple | Mixed gain vs shared | Mixed RMSE | Shared RMSE |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | Shared neural | −255.612 | +36.85 | −1.16 | 0.0449 | 0.0325 |
| Okinawa | Country-mixed | −183.485 | +12.41 | +1.44 | 0.0364 | 0.0339 |
| HHS Region 1 | Shared neural | −168.927 | +0.65 | −0.94 | 0.0590 | 0.0339 |
| HHS Region 5 | Harmonics | −237.760 | −5.68 | −0.19 | 0.0561 | 0.0324 |

## Methods and reproduction

Refits use the provisional pilot design with eight seeded starts and zero weather lag. Japan uses NB2 with the sentinel-site offset and the US uses beta-binomial PCR. The score sums fixed-parameter log predictive mass on the same 52 complete synthetic 2017 weeks per location after fitting to complete 2013–2016 weeks. RMSE compares the fitted and generating log transmission responses after centering each response within location on 1,461 observed training-weather days.

Use Julia 1.12.6 with the pinned pilot environment and pre-staged panel and regional weather. Set `FOUR_UNIT_TEACHER` to the saved shared four-unit fit at L2 0.1 and `POSITIVE_SCENARIOS` to the scenario generated from that fit with seed `202612144`. Run the refit at [`0333101`](https://github.com/will-s-hart/rsv-seasonality/commit/03331018151e39266276489fa55631f4bb6cfc8d) or on this branch. [Scenario generation](https://github.com/will-s-hart/rsv-seasonality/pull/409)

```sh
julia --startup-file=no --threads=1 --project=environments/pilot-profile \
  scripts/pilot_recovery_null_refit.jl "$PILOT_BUNDLE" "$REGIONAL_WEATHER" \
  "$POSITIVE_SCENARIOS" "$OUT/positive-1" 1 \
  --country-mixed 4 0.1 0.4 --teacher "$FOUR_UNIT_TEACHER"
```

Compare `locations.csv` with the other three fits by replicate and location. The run records agree on the scenario seed and weekly synthetic digest, native training and tuning periods, exposures, and weather scaling. The runner checks synthetic exposure identity, population balance, and agreement between the refit objective and the fixed-parameter training score after penalty. [Companion fit commands](https://github.com/will-s-hart/rsv-seasonality/blob/9aa1aff6a1c91dee2bb0125d67095f3c1e87d3ce/Reports/2026-12-15_will_pilot_four_unit_recovery.md)
