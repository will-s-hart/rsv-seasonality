# Testing whether Japan and the US need separate temperature weights

10 December 2026 · Source commit `a1e95f4e60bb3ee14cebaccfe101ffec3b890bf8` · [Climate identifiability #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)

The first mixed UDE fit lets the Japanese and US joint temperature–humidity weights differ while sharing the temperature-feature weight. Its country-equality profile therefore already contains the fully shared readout. The remaining comparison asks whether allowing **the temperature-feature weight to differ as well** improves the weekly training fit. I added a Julia command that puts this second difference on the same daily log-reproduction scale as the first. It uses the 5,838 propagated location-days behind the 830 complete training intervals in Hokkaido, Okinawa and HHS Regions 1 and 5. [Grid command](../scripts/pilot_pooling_contrast_grid.jl) · [Training dates and exposures](2026-12-09_will_profile_training_key_receipt.md)

| Comparison | US-minus-Japan weight fixed at each grid point | Evidence at equality |
| --- | --- | --- |
| Shared within mixed | Joint temperature–humidity feature | In the receiving replay, equality cost 278.05 binomial and 128.06 beta-binomial training log units with the wide opening-history bound. With the narrow bound the losses were 279.97 and 122.76. |
| Mixed within separate | Temperature feature, with both joint-feature weights free | Equality embeds the fitted mixed model exactly when all other settings match. The weekly gain from freeing this weight is still unmeasured. |

The first row gives measured training-profile results from draft #212 and its receiving replay. The wide binomial equality fit in the replay had a maximum gradient component of `3.62e-3`, above its `1e-4` criterion. The reporting law changes the size of the equality loss under both opening bounds. These losses alone cannot establish whether temperature weights also differ or how either model transfers to a held location. [Receiving fits and gradient checks](2026-12-09_6_will_codex.md#independent-receiving-replay-of-the-first-training-profiles) · [Producing report](https://github.com/will-s-hart/rsv-seasonality/blob/07bca164a5f9bc36e8a0a685e7e514f387d9a3df/Reports/2026-12-09_department_training_likelihood_profiles.md)

## Scale of the second comparison

For the separate design, order the coefficients as Japan temperature, Japan joint, US temperature and US joint. The contrast vector is then `c = (−1, 0, 1, 0)`. Let `X` be the four-column daily design after removing location means. For a displacement `h`, the daily RMS change is `‖Xh‖₂/√N`. Writing `X = U S V′`, the largest contrast change per unit RMS is `√N ‖S⁻¹ V′c‖₂` by Cauchy–Schwarz. It is attained when `S V′h` is parallel to `S⁻¹ V′c`. This allows the other three climate coefficients to adjust. A grid along the weakest singular vector alone tests a different displacement. [Nested readout definitions](../notes/modelling-methodology.md#comparing-the-nested-fixed-feature-readouts)

The measured all-location separate design has rank four and a smallest singular value reported as 3.835. Hence a 0.010 RMS step changes the temperature contrast by **less than 0.282 coefficient units**, using `0.010 √(2 × 5,838) / 3.8345` to allow for rounding. This is an upper bound on grid spacing. The exact step needs the orientation of the contrast in the measured design. For the mixed design, the established 0.010 RMS joint-weight step is 0.04067, which provides an independent numerical check on the command. [Measured singular values](2026-12-08_will_fixed_lag_weather_support.md) · [Independent mixed-grid calculation](2026-12-09_will_pilot_country_contrast_grid.md)

## Replay and next fit

```sh
julia --startup-file=no --project=. scripts/check_setup.jl
julia --startup-file=no --project=. test/runtests.jl
julia --startup-file=no --project=. scripts/pilot_pooling_contrast_grid.jl "$REGIONAL_WEATHER"
```

The command checks the regional CSV against its published SHA-256 and writes five signed coordinates through equality for each comparison. Both use contemporaneous weather, the same retained-location scaling and continuous daily propagation through the opening crossing. Issue #22's inventory is already on this branch. The manifest records the four-location delivery as `continuous_pilot_verified`, including both Region 5 clocks. The staged snapshot contains the inventory but lacks `weather_daily.csv`, `weekly.csv` and the producing profile files. This filesystem runner could check the bound and the synthetic fixture arithmetic but could not execute Julia or refit a weekly likelihood. In the fixture the independent residual sums of squares are 2 and 8, giving a contrast change of √5 per unit RMS over eight constructed days. [ERA5 manifest and pins](../data/analysis-inputs.toml) · [Synthetic fixture](../test/pilot_pooling_contrast_grid.jl)

Torkel can run the command on the verified regional file and check that the mixed step rounds to 0.04067. For each PCR law and opening bound, copy the saved mixed temperature weight to both country slots. Keep each joint weight, local nuisance value, reported-test background and concentration where applicable. Before refitting, verify that the equality point reproduces all 830 mixed weekly predictions and log contributions on their native keys. Then refit at equality and on both sides, retain the embedded mixed solution as a candidate, and extend the grid if a maximum is at an edge. Will can reconcile the regional contributions and exposures on those keys. The original run members are still needed to bind this comparison to the producing fits. Held scoring awaits the joint freeze. [Producing-file handoff](https://github.com/will-s-hart/rsv-seasonality/issues/65#issuecomment-7571353175) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Publication record

Starting commit `a1e95f4e60bb3ee14cebaccfe101ffec3b890bf8`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-10-pilot-temperature-contrast-grid` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-10-pilot-temperature-contrast-grid?expand=1).

- Added `Reports/2026-12-10_2_torkel_codex.md`
- Edited `notes/analysis-plan.md`
- Edited `notes/modelling-methodology.md`
- Added `scripts/pilot_pooling_contrast_grid.jl`
- Added `test/pilot_pooling_contrast_grid.jl`
- Edited `test/runtests.jl`
