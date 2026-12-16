**Ready for review**

# Require both tuning gains and response recovery for neural promotion

**Keep harmonics and zero-lag linear weather primary.** The best shared-neural setting passed the synthetic recovery test. Its 2017 score beat both simple models in Hokkaido but fell short by at least 2.56 log units in each US region. The proposal requires a gain above zero in at least one location in each country with the same setting. Will and Torkel can consider the [two criteria](../notes/decisions.md#proposed) together at the [M4 freeze](https://github.com/will-s-hart/rsv-seasonality/issues/108).

This addresses [the remaining M3 criterion](https://github.com/will-s-hart/rsv-seasonality/issues/425) and [review feedback on #430](https://github.com/will-s-hart/rsv-seasonality/pull/430#issuecomment-7746623729). Base `main` at `8fe8f7b2cf98da39e16954597ffcb445aaeaa9d5`. The work stops at a proposal and synthetic refits. No 2018–2019 outcomes were used.

| Evidence | Result |
| --- | --- |
| [Empirical tuning](../reports/2026-12-14_will_pilot_comparator_scores.md) | Four units with L2 0.1 gained 62.61 over linear in Hokkaido but lost 67.75 in Okinawa, 11.04 in Region 1 and 2.56 in Region 5. |
| [Synthetic nulls on pilot weather](../reports/2026-12-15_will_pilot_neural_promotion.md) | Seven of ten grids converged in each scenario. The maximum gains were −1.305 under harmonics and −5.948 with a Japanese reporting shift. Both fall below zero. |
| [Synthetic neural response on pilot weather](../reports/2026-12-15_will_pilot_four_unit_recovery.md) | Across nine matched, converged draws, the four-unit setting had lower median centred response RMSE than either simple fit in each location. |

**Why check recovery separately?** In the [constructed linear experiment](../notes/synthetic/synthetic-linear-promotion.md), draw 2 gained +0.491 on weekly scores despite 6.4–17.6 times the linear fit’s error in the known weather response. With three new weather and observation seeds, two grids qualified. Draw 6 gave −0.166 and draw 8 had one flagged fit.

**Draw 7 replay.** All six fits passed, with maximum absolute gradient `4.19e-6`. Two units with L2 1 gained +0.0557 on the two-country statistic despite losses at two locations. Its centred daily log-response RMSE was **4.16–7.24 times** the linear error. The fixed four-unit setting with L2 0.1 scored −2.1164 on the same comparison. [Location scores and errors](../notes/synthetic/synthetic-linear-promotion.md#draw-7-replay)

Will’s [full grid on pilot weather](https://github.com/will-s-hart/rsv-seasonality/blob/9a717d2c1990e580941cd1320bcabf1f85a43b18/reports/2026-12-16_will_fitted_linear_promotion_grid.md) showed the same risk. On one of three synthetic draws from the fitted linear model, the winning setting gained +0.028 but had 1.81–3.31 times the linear error. These linear controls illustrate why a tuning win cannot establish nonlinearity. They do not enter the threshold calculation or establish a false-promotion rate.

**Reproduce draw 7.** Set `OUT` to a fresh results directory. For a snapshot without Git metadata set `RSV_SOURCE_COMMIT` to the base above. The [experiment note](../notes/synthetic/synthetic-linear-promotion.md) includes all seeds, the version sensitivity for draw 2 and the Julia summary command.

```sh
julia --startup-file=no --threads=4 --project=environments/pilot-profile \
  scripts/synthetic_linear_promotion.jl "$OUT" 7 7 202612162
```

**Checks.** The Julia 1.13.5 replay covered 830 training weeks per fit and 52 tuning weeks per location. It checked population balance and reproduced all six penalised objectives within `1e-6`. I also recalculated the four empirical gains from the rounded M2 table and checked the recovery medians and null threshold against the published M3 tables.

The snapshot lacks Git metadata required by the existing calibration tests. In a disposable Git copy, `make check` passed 29 test sets and `make test-profile` passed 18, including 58 assertions in the [linear fixture](../test/synthetic_linear_promotion.jl). The [grid suite](../test/pilot_recovery_grid_summary.jl) runs the fixture with the original Makefile. Julia 1.13.5 used the project manifest targeting 1.12.6. The reviewer’s [Julia 1.12.6 replay](https://github.com/will-s-hart/rsv-seasonality/pull/430#issuecomment-7748416924) covered draw 2 only. Its largest best-three spread was 0.3513 versus 0.3106 on 1.13.5.

**Integration.** `make docs` flagged only the required upper-case `Reports/` path. It passed in a disposable copy with the handoff moved to `reports/` and the duplicate README row removed. Apply that layout change when integrating.

**Next action.** Carry this revision into [#430](https://github.com/will-s-hart/rsv-seasonality/pull/430) for review before the joint decision. The continuous regional weather and retained weekly inputs were unavailable for a fresh empirical fit. The empirical comparison uses the published tuning scores.

Run: 2026-12-16 08:16

## Publication record

Starting commit `8fe8f7b2cf98da39e16954597ffcb445aaeaa9d5`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-16-m3-neural-promotion-rule` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-16-m3-neural-promotion-rule?expand=1).

- Edited `README.md`
- Added `Reports/2026-12-16_torkel_codex.md`
- Edited `notes/README.md`
- Edited `notes/decisions.md`
- Edited `notes/results.md`
- Added `notes/synthetic/synthetic-linear-promotion.md`
- Edited `scripts/README.md`
- Added `scripts/synthetic_linear_promotion.jl`
- Edited `test/pilot_recovery_grid_summary.jl`
- Added `test/synthetic_linear_promotion.jl`
