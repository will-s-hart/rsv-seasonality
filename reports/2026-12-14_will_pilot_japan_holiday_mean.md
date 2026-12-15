# A weekday-holiday mean term in the Japan calendar comparator

14 December 2026 · [Starting main `a5946c768d26907d7bd45584c1a8f0fcd631185b`](https://github.com/will-s-hart/rsv-seasonality/commit/a5946c768d26907d7bd45584c1a8f0fcd631185b) · [Pilot freeze #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

A shared weekday-holiday term changed the held score by −0.223 log units with two calendar harmonics and −0.158 with four across the 414 Japan training region-weeks. Hokkaido improved slightly and Okinawa declined in both designs. Among the 96 held region-weeks containing a weekday holiday, the pooled score fell by 0.762 and 0.492 log units. This is empirical evidence from a standalone calendar model for the M4 choice of observation-law sensitivities. [Cabinet Office holiday alignment](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-06_will_japan_holiday_calendar.md) · [Previous calendar baseline](../notes/pilot/pilot-reporting-dispersion.md#calendar-baseline)

Assign each native Monday–Sunday diagnosis week to the year of its midpoint and hold one of 2013–2016 out in turn. There are 207 weeks per prefecture and 48 weeks per prefecture with at least one statutory holiday on Monday through Friday. Each model uses a log sentinel-site offset, prefecture-specific intercept and seasonal harmonics, and NB2 shape 15. The holiday model adds one shared coefficient multiplying the count of weekday holidays. Refit all coefficients within each model on the other three years. Only training-period outcomes and the pinned statutory calendar enter this comparison. [Holiday source and subset](../data/pilots/japan-holidays/) · [NB2 shape sensitivity](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-13_will_pilot_calendar_japan_shape.md)

| Harmonics | Location | Holiday minus baseline, all held | Holiday minus baseline, holiday weeks | Central 95% coverage, baseline → holiday |
| ---: | --- | ---: | ---: | ---: |
| 2 | Hokkaido | +0.794 | +0.097 | 153 → 153 of 207 |
| 2 | Okinawa | −1.016 | −0.860 | 182 → 182 of 207 |
| 2 | Both | −0.223 | −0.762 | 335 → 335 of 414 |
| 4 | Hokkaido | +0.218 | −0.183 | 142 → 143 of 207 |
| 4 | Okinawa | −0.376 | −0.310 | 184 → 184 of 207 |
| 4 | Both | −0.158 | −0.492 | 326 → 327 of 414 |

The fitted mean multiplier per weekday holiday is 0.941–0.975 with two harmonics and 0.980–0.994 with four. The combined held-score changes span less than one log unit, and the direction differs across prefectures. Statutory holidays can coincide with changes in clinic operations, diagnosis timing, contacts and care-seeking. The analysis stops at this calendar comparison. P1 uses the sentinel-site offset and estimates NB2 shape on training weeks. Will and Torkel can consider the weekday-holiday term at M4 after the M2 renewal results. [Provisional defaults](../notes/decisions.md#provisional-defaults-before-the-freeze) · [Pilot freeze #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Reproduction

Run from the original revision with the released staged panel, NumPy 2.3.5 and SciPy 1.17.0. The tool verifies the released weekly pin and Cabinet Office subset SHA-256 `82f9a55ae82c336fca71752a90636c16d994574dceeb858f3e59e719c2e7c7ea`. [Reproducer at the original revision](https://github.com/will-s-hart/rsv-seasonality/blob/0e61e51de0bfe72f4c6b3e64ad5a00b8f20da0b3/scripts/compare_pilot_japan_holiday_mean.py)

```sh
git fetch origin 0e61e51de0bfe72f4c6b3e64ad5a00b8f20da0b3
git worktree add --detach "$HOLIDAY_REPLAY" 0e61e51de0bfe72f4c6b3e64ad5a00b8f20da0b3
python3 -B "$HOLIDAY_REPLAY/scripts/compare_pilot_japan_holiday_mean.py" "$PILOT_BUNDLE"
```

The rerun on 14 December reproduced JSON SHA-256 `cb30b8c2308d42c40c0467b98d73812c4ce6f1a1c1eb60b9e0a251a50587c427`. The original independent date containment, Newton fits and log-gamma masses matched 64 held score totals within `3.72e-5` log units, the eight fitted multipliers within `1.02e-7`, and all 32 coverage counts. Substituting outcomes in each held training-year block left all 16 corresponding coefficient vectors byte-identical.
