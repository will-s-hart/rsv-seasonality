# Why does the US PCR reporting law change the evidence for a shared climate response?

11 December 2026 · Source commit `dc13652b8566e1d108b23bf0a93e58ae852e14b4` · [Climate identifiability #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)

**Hokkaido accounts for 93% of the reduction in the training penalty for sharing the Japan and US joint temperature–humidity weight under the wide opening-history bound, and 90% under the narrow bound.** Only the US PCR reporting law changes between the paired model specifications. Both use the same Japanese negative-binomial law (NB2, shape 15). The joint refit changes the predicted Japanese weekly means, so the effect of the US reporting assumption can appear in the Japanese scores. [Prefecture scores](2026-12-10_will_pilot_japan_profile_scores.md) · [Four-location scores](2026-12-10_will_pilot_joint_training_scores.md)

The comparison uses the 830 complete 2013–2016 training intervals in Hokkaido, Okinawa and HHS Regions 1 and 5, with contemporaneous weather and reported PCR tests as the common background. Both designs share the temperature-feature weight. At country equality the joint-feature weight is also shared. At the other points on the direct country-contrast grid that weight can differ between Japan and the US. For each PCR law, the **equality penalty** is the best saved log score on that grid (index 4 for both laws) minus its score at equality (index 1). All entries below are training log units calculated from the published receiving runs. [Training keys and exposures](2026-12-09_will_profile_training_key_receipt.md) · [Receiving fits](2026-12-09_6_will_codex.md#independent-receiving-replay-of-the-first-training-profiles)

| Opening-history ceiling | Binomial penalty | Beta-binomial penalty | Reduction | Hokkaido contribution | Okinawa contribution | Regions 1 and 5 combined |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 0.020 | 278.05 | 128.06 | 149.99 | +139.39 | −1.11 | +11.71 |
| 0.005 | 279.97 | 122.76 | 157.21 | +141.18 | −0.86 | +16.88 |

For each prefecture, take its beta-binomial-fit score minus its binomial-fit score at equality, then subtract the same difference at index 4. For Hokkaido under the wide bound this gives `138.659 − (−0.732) = 139.391` log units. The combined US contribution is the total reduction less the two prefecture contributions, calculated before rounding the displayed cells. Okinawa’s negative entries mean its score moves slightly against the overall reduction. These shares describe the change in the penalty across the two reporting laws. Estimating what the fit would do with Hokkaido omitted requires a new fit. [Prefecture differences at both grid points](2026-12-10_will_pilot_japan_profile_scores.md) · [Direct-grid totals](2026-12-10_will_pilot_joint_training_scores.md)

**Verification and limits.** I checked the arithmetic against both published tables. The receiving fits exceed their maximum-gradient criterion of `1e-4` at wide binomial equality (`3.62e-3`) and the narrow beta-binomial grid maximum (`1.36e-4`). The stage contains the verified four-location ERA5 inventory for #22, but no original `run.toml`, `weekly.csv` or `weather_daily.csv`. This calculation uses rounded empirical training summaries. No Julia fit or held-out score was run here. [Fit diagnostics](2026-12-10_will_pilot_profile_start_receipt.md) · [ERA5 manifest](../data/analysis-inputs.toml) · [Original output request](https://github.com/will-s-hart/rsv-seasonality/issues/65#issuecomment-7606566890)

**Next action.** Torkel can repeat the paired direct-contrast profiles with Hokkaido held out, fitting on Okinawa and both US regions. Recompute scaling and the contrast grid from those retained locations, keep the two PCR laws, opening bounds and reported-test background paired, and compare equality penalties on the same 623 retained training intervals. This tests whether the sensitivity persists when Hokkaido contributes neither fit observations nor weather scaling. Will can verify the native keys and the three location scores. The original producing records and selected score files are still needed to repeat the four-location decomposition at full precision against the producer’s published digests. [Retained folds](../notes/pilot/pilot-geographic-holdouts.md) · [Joint score verifier](../scripts/verify_pilot_joint_profile_scores.py) · [Pilot freeze #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Publication record

Starting commit `dc13652b8566e1d108b23bf0a93e58ae852e14b4`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-11-hokkaido-climate-equality-penalty` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-11-hokkaido-climate-equality-penalty?expand=1).

- Added `Reports/2026-12-11_2_torkel_codex.md`
- Edited `notes/analysis-plan.md`
