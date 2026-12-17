**Ready for review**

# Keep harmonics and linear weather primary in the RSV pilot

**The best shared-neural setting missed the 2017 threshold by 2.56 log units.** Four hidden units with L2 0.1 passed the separate recovery check. Both tests are required under the [M3 proposal](../notes/decisions.md#proposed) and the [approved M4 wording](https://github.com/will-s-hart/rsv-seasonality/issues/108#issuecomment-7769698502).

**[M3 #425](https://github.com/will-s-hart/rsv-seasonality/issues/425) · Minimum tuning gain for promotion.** This branch, `torkel/2026-12-16-m3-neural-promotion-rule` ([#436](https://github.com/will-s-hart/rsv-seasonality/pull/436)), replaces the conflicting branch of [#430](https://github.com/will-s-hart/rsv-seasonality/pull/430#issuecomment-7782446558). Base `main` at `8744c6b`, starting commit `faf388ef5eb337718c2bbf4c9d0e0ae892daf4e9`.

I moved the [16 December report](2026-12-16_torkel_codex.md), removed the duplicate README row, cited #436 in [results](../notes/results.md#m3-recovery-on-the-pilot-weather) and updated the evidence. I placed M3 earlier in the Proposed section to avoid a conflict with #411. The code and criteria are unchanged.

| Evidence | Result |
| --- | --- |
| [Empirical 2017 tuning](2026-12-14_will_pilot_comparator_scores.md) | Linear beat harmonics everywhere. Against linear, the leading neural setting gained 62.61 in Hokkaido and lost 67.75 in Okinawa, 11.04 in Region 1 and 2.56 in Region 5. |
| [Synthetic nulls on pilot weather](2026-12-15_will_pilot_neural_promotion.md) | Seven of ten grids qualified per scenario. The maxima were −1.305 under harmonics and −5.948 with a Japanese reporting shift. This sets the threshold at zero. |
| [Synthetic neural control on pilot weather](2026-12-15_will_pilot_four_unit_recovery.md) | On nine matched draws, four units with L2 0.1 had lower median RMSE than both simple fits at every location, centring log responses over 1,461 training days per location. |

**Promotion rule.** Require a maximum absolute training gradient ≤ `1e-4` for all six fits. For each neural setting (2 or 4 units, L2 0.1 or 1), subtract the better simple log score at each location over 52 common weeks. Take the best gain in each country, then the smaller of the two. The grid maximum must strictly exceed both null maxima and zero. The winning setting must also beat both simple models on median centred response error at every location in matched, converged neural controls. Missing evidence keeps the simple models primary.

**What a pass means.** In [Will’s ten-draw fitted-linear control](https://github.com/will-s-hart/rsv-seasonality/blob/d369db379dceef64cc825bf26df477a20305d389/reports/2026-12-16_will_fitted_linear_promotion_extension.md), four of eight eligible grids cleared zero. Linear recovered the response more closely in 126 of 128 comparisons across settings, locations and eligible draws. Draws 9 and 10 selected the setting that passed the neural control, with gains of +0.334 and +0.538. On draw 10 its response error was 8.02–9.72 times linear’s. Both criteria can therefore be met even when the true response is linear. These draws illustrate the limitation and do not set the threshold. [Matched comparisons and sensitivities](../notes/synthetic/synthetic-linear-promotion.md#what-happens-when-the-generating-response-is-linear)

**Fully synthetic replay.** On constructed linear draws 2 and 7, all 12 fits converged. The winners gained +0.4914 and +0.0557 while incurring 6.40–17.56 and 4.16–7.24 times the linear fit’s response error, respectively. Each fit used 830 training weeks and eight starts. Run each draw separately.

Set `OUT` to a fresh directory and, outside Git, export `RSV_SOURCE_COMMIT` as the starting commit above. Use the [Julia summary](../notes/synthetic/synthetic-linear-promotion.md#reproducing-the-constructed-comparisons) with draw list `2 7`. The pilot reports above give their own commands.

```sh
julia --startup-file=no --threads=4 --project=environments/pilot-profile \
  scripts/synthetic_linear_promotion.jl "$OUT" 2 2
julia --startup-file=no --threads=4 --project=environments/pilot-profile \
  scripts/synthetic_linear_promotion.jl "$OUT" 7 7 202612162
```

**Checks and limits.** Julia 1.13.5 passed `make check` and `make test-profile`, including [58 fixture assertions](../test/synthetic_linear_promotion.jl). The [reviewer’s draw 2 replay](https://github.com/will-s-hart/rsv-seasonality/pull/430#issuecomment-7748416924) on the manifest’s Julia 1.12.6 reproduced +0.4914 with a largest best-three objective spread of 0.3513 versus 0.3106 here. `make docs` and `git diff --check` passed in a disposable Git copy. A three-way merge of the decision file preserved the [approved text](https://github.com/will-s-hart/rsv-seasonality/blob/b04ea3b5a69f333cf15bdcf57c4542ca49f30d33/notes/decisions.md#pilot-freeze-m4-proposal-15-december-2026) verbatim.

I recalculated the empirical gains from the published rounded scores. A fresh pilot fit would need the regional weather and weekly exports. No 2018–2019 outcomes were used.

**Next action.** Will can re-review [#436](https://github.com/will-s-hart/rsv-seasonality/pull/436#issuecomment-7784749393) alongside [#411](https://github.com/will-s-hart/rsv-seasonality/pull/411). M5 awaits the merged proposal and tagged configurations.

Run: 2026-12-17 07:00

## Publication record

Starting commit `faf388ef5eb337718c2bbf4c9d0e0ae892daf4e9`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-16-m3-neural-promotion-rule` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-16-m3-neural-promotion-rule?expand=1).

- Edited `README.md`
- Removed `Reports/2026-12-16_torkel_codex.md`
- Edited `notes/decisions.md`
- Edited `notes/results.md`
- Edited `notes/synthetic/synthetic-linear-promotion.md`
- Added `reports/2026-12-16_torkel_codex.md`
- Added `reports/2026-12-17_torkel_codex.md`
