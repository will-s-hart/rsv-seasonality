# Tuning selection in the late four-unit positive-control draws

The four-unit, L2-0.1 setting won both gradient-qualified synthetic grids and had positive two-country tuning gains. It outscored both simple models and recovered the generating response more closely in all eight location–draw comparisons. All 12 new fits returned, completing the four late grids.

This extends the M3 tuning-win and response-recovery evidence for the proposed promotion rule. The teacher is the fixed four-unit shared response with L2 0.1. Every draw reuses its harmonic, linear and fixed four-unit fits. Each new fit uses eight seeded starts on the synthetic training observations and scores 52 complete 2017-equivalent weeks per location with fixed parameters. The comparison stops at tuning scores and centered response errors. [M3](https://github.com/will-s-hart/rsv-seasonality/issues/425) · [Promotion proposal](https://github.com/will-s-hart/rsv-seasonality/pull/436)

The tuning gain subtracts the higher of the harmonic and linear scores in each location. For each setting, take the better location gain within each country, then the smaller of those two gains. The tuning winner maximizes this statistic. Qualification requires all six fits to have a maximum absolute training gradient at most `1e-4`. Response error is the RMSE of the fitted and generating centered log responses over 1,461 training-weather days per location.

| Draw | 2 / 0.1 | 2 / 1 | 4 / 1 | 4 / 0.1 | Tuning winner | Qualification |
| ---: | ---: | ---: | ---: | ---: | --- | --- |
| 7 | +2.950 | +3.228 | -2.259 | +3.694 | 4 / 0.1 | Pass |
| 8 | +1.633 | +1.574 | -0.958 | +2.874 | 4 / 0.1 | Gradient flag |
| 9 | +1.982 | +2.552 | -4.045 | +1.787 | 2 / 1 | Gradient flag |
| 10 | -2.834 | -2.639 | -2.652 | +1.957 | 4 / 0.1 | Pass |

Draw 8 exceeded the gradient threshold for 4 / 1 at `0.00025411`.

Draw 9 exceeded the gradient threshold for 4 / 0.1 at `0.00013528`.

Draw 9 uses the original fixed four-unit fit for qualification. The previously reported Newton continuation qualifies that fit in a separate sensitivity. Using its polished score rows leaves the two-unit, L2-1 tuning winner at +2.552 log units and the fixed four-unit setting at +1.787. The tuning winner has lower centered response error than both simple models in Okinawa and HHS Region 5. The fixed four-unit setting recovers the response more closely in all four locations. [Draw 9 convergence diagnostic](https://github.com/will-s-hart/rsv-seasonality/blob/210ee0c8d953c5a76eccaa51f9059fbb7db37284/reports/2026-12-17_will_four_unit_draw9_convergence.md)

Median errors and wins across the qualified late draws. The selected column uses each draw’s tuning winner. The promotion rule compares candidate settings on their own matched response errors.

| Location | Tuning wins | Lower error than both simple fits | Harmonic RMSE | Linear RMSE | Fixed four-unit RMSE | Selected RMSE |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | 2/2 | 2/2 | 0.2395 | 0.2331 | 0.0502 | 0.0502 |
| Okinawa | 2/2 | 2/2 | 0.2412 | 0.2172 | 0.0424 | 0.0424 |
| HHS Region 1 | 2/2 | 2/2 | 0.3005 | 0.2864 | 0.0525 | 0.0525 |
| HHS Region 5 | 2/2 | 2/2 | 0.2600 | 0.2483 | 0.0466 | 0.0466 |

The late draws share one fitted teacher and the same synthetic observation design.

## Reproduction

Use Julia 1.12.6 and the pinned profile environment at [`8744c6b`](https://github.com/will-s-hart/rsv-seasonality/tree/8744c6b9f3f625b82364777e71ac875a9e530502), with the default 0.02 opening prehistory ceiling. Save the diagnostic from the first grid report as `$DIAGNOSTIC`. Use the same teacher, synthetic native-week training and tuning design, demography and weather. The synthetic draw CSV digest is `9b0ea8bdcaa6af3f4b6d30e30201571122fb5bf49de444375acfb5933decf107`. [Prior grid and input pins](https://github.com/will-s-hart/rsv-seasonality/blob/5046861d5e90ac3c351281f60039cb69dd5e03bc/reports/2026-12-17_will_pilot_positive_grid.md#reproduction)

```sh
for draw in 7 8 9 10; do
    OPENBLAS_NUM_THREADS=1 julia --startup-file=no --threads=1 \
        --project=environments/pilot-profile "$DIAGNOSTIC" \
        "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" \
        "$POSITIVE_SCENARIO" "$FOUR_UNIT_TEACHER" "$OUT" "$draw" || exit "$?"
done
```

Use the first-grid summary command with `1:3` replaced by `[7, 8, 9, 10]` and `FIXED_FITS` pointing to the saved harmonic, linear and fixed four-unit fits from #416 in `replicate-N/locations.csv` directories. For each new fit, the fixed-parameter score replay matched the selected penalized training objective to `1e-6`. The paired summary kept the same native synthetic training and tuning periods, and compared 52 complete tuning weeks and 1,461 training-weather days per location. [Reference fits](2026-12-15_will_pilot_four_unit_recovery.md#reproduction)

Run: 2026-12-17 07:00
