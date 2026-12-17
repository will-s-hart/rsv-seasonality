# Tuning and response recovery in the next three positive-control draws

On draw 4, tuning selected a two-unit model with L2 1.0. Its two-country gain was +3.813 log units, up from +2.682 for the four-unit L2-0.1 reference. Its centered response error was lower than both simple fits in Okinawa alone. The reference fit had lower error than both simple fits in all four locations, and all six fits met the gradient criterion.

This synthetic sensitivity advances the M3 promotion-rule proposal by applying the same tuning selection on draws 4–6 of the four-unit positive control. It reuses the harmonic, linear and fixed four-unit refits and adds the other three settings for each draw. The analysis ends with 2017-equivalent log scores and recovery error on observed training weather. [M3 checklist](https://github.com/will-s-hart/rsv-seasonality/issues/425) · [Proposed criteria](https://github.com/will-s-hart/rsv-seasonality/pull/436)

For each setting and location, subtract the larger harmonic or linear log score on the same 52 complete weeks. Find the highest gain within each country, take the smaller of those two gains, and select the setting that maximizes it. A grid qualifies when all six fits reach a maximum absolute training gradient of `1e-4` or less. Compare fitted and generating log-weather responses using their RMSE after centering each over the 1,461 training-weather days at the location. [Earlier draws and fixed settings](https://github.com/will-s-hart/rsv-seasonality/blob/5046861d5e90ac3c351281f60039cb69dd5e03bc/reports/2026-12-17_will_pilot_positive_grid.md)

## Results

The table gives two-country tuning gains in log units. Column labels give width and L2 penalty.

| Draw | 2 / 0.1 | 2 / 1 | 4 / 1 | 4 / 0.1 | Tuning winner | Passing fits |
| ---: | ---: | ---: | ---: | ---: | --- | ---: |
| 4 | +0.164 | +3.813 | +1.153 | +2.682 | 2 / 1 | 6/6 |
| 5 | -1.173 | +0.633 | -0.577 | +2.101 | 4 / 0.1 | 5/6 |
| 6 | +3.727 | +3.396 | +3.870 | +4.413 | 4 / 0.1 | 6/6 |

Across 2 qualified draws, the tuning winner beat both simple models on the log score in 6 of 8 location–draw comparisons. Its response error was lower than both in 5 of 8, compared with 8 of 8 for the four-unit reference.

Median centered response RMSE over the qualified draws

| Location | Harmonics | Linear | Fixed four-unit | Tuning winner |
| --- | ---: | ---: | ---: | ---: |
| Hokkaido | 0.2395 | 0.2330 | 0.0681 | 0.1357 |
| Okinawa | 0.2412 | 0.2192 | 0.0824 | 0.0889 |
| HHS Region 1 | 0.3005 | 0.2867 | 0.0748 | 0.1671 |
| HHS Region 5 | 0.2600 | 0.2484 | 0.0692 | 0.1436 |

All nine new fits returned. The four-unit L2-1 fit on draw 5 reached a maximum absolute gradient of `1.60305e-4`. Draw 5 appears in the table for context and is excluded from the qualified counts and medians. The eight passing new fits had gradients between `2.94e-10` and `7.57e-5`. Across the nine fits, the largest spread between the best and third-best seeded training objectives was 64.52 log units.

The medians for tuning winners describe selection that can choose a different setting in each draw. The proposed recovery check instead holds the selected setting fixed across matched draws. The comparison uses one generating model and two fully qualified grids. [Proposed fixed-setting recovery check](https://github.com/will-s-hart/rsv-seasonality/pull/436)

## Reproduction

Use Julia 1.12.6 with the pinned profile environment from [main at `8744c6b`](https://github.com/will-s-hart/rsv-seasonality/tree/8744c6b9f3f625b82364777e71ac875a9e530502). Save the diagnostic from the first grid report as `$DIAGNOSTIC`. Use the same teacher, synthetic native-week training and tuning design, demography and weather. The synthetic draw CSV has SHA-256 `9b0ea8bdcaa6af3f4b6d30e30201571122fb5bf49de444375acfb5933decf107`. [Input pins and diagnostic](https://github.com/will-s-hart/rsv-seasonality/blob/5046861d5e90ac3c351281f60039cb69dd5e03bc/reports/2026-12-17_will_pilot_positive_grid.md#reproduction)

```sh
for draw in 4 5 6; do
    OPENBLAS_NUM_THREADS=1 julia --startup-file=no --threads=1 \
        --project=environments/pilot-profile "$DIAGNOSTIC" \
        "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" \
        "$POSITIVE_SCENARIO" "$FOUR_UNIT_TEACHER" "$OUT" "$draw" || exit "$?"
done
```

For the score and response-error table, use the summary command in the first grid report with `4:6` in place of `1:3`, and point `FIXED_FITS` at the saved three-comparator refits for these draws. The diagnostic checked that the fixed-parameter replay reproduces each selected penalized training objective. For eligibility, compare the three new `selected_fit.gradient_maximum` values and the three matching reference gradients for each draw with `1e-4`. Report the selected setting's location wins and center the response error over the 1,461 training days per location. [Reproduce the three reference fits](2026-12-15_will_pilot_four_unit_recovery.md#reproduction)

Run: 2026-12-17 07:00
