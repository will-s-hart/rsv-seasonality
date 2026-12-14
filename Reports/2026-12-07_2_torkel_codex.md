# Setting the target transmission intercept and opening state from retained locations

7 December 2026 · Source commit `e215e108445b18dfa202d23115da84723a35b75f` · [Will’s question in #108](https://github.com/will-s-hart/rsv-seasonality/issues/108#issuecomment-7461339600)

**Use the other location in the target’s country for a single-location holdout. For a country holdout, give each of the two source locations half the weight.** This is a proposed blind prediction rule for the four-location retrospective pilot. It specifies the target dynamics before target outcomes enter any observation-scale calibration. The equal weights give the two source locations equal influence even when one has a larger population or contributes more tests. [Method proposal](../notes/modelling-methodology.md#proposed-target-transmission-intercept-and-opening-state)

| Target | Donors for the target dynamics | Complete training weeks available to those donors before screens |
| --- | --- | ---: |
| Hokkaido | Okinawa | 207 |
| Okinawa | Hokkaido | 207 |
| HHS Region 1 | HHS Region 5 | 208 |
| HHS Region 5 | HHS Region 1 | 208 |
| US, both regional targets | ½ Hokkaido + ½ Okinawa | 414 |
| Japan, both prefectural targets | ½ HHS Region 1 + ½ HHS Region 5 | 416 |

For each candidate UDE, fit the donors’ transmission intercepts, susceptible fractions and constant pre-opening daily infections per resident on eligible retained training weeks. The intercept is on the log reproduction scale with climate centred on the retained training reference. Transfer each quantity with the weights above. Multiply the opening fractions by the target’s day-one population, fill the daily infection history for the required delay lags, and derive the infected and recovered compartments under the common recovery distribution. Japan opens on 31 December 2012 and the US on 30 December 2012. Match prehistory by days before opening. The seven earlier weather dates supply the climate lag. [Renewal implementation](../src/renewal.jl) · [Native-date check](../scripts/check_pilot_weather_join.py)

The rule applies to separate, shared and mixed climate fits. In a single-location fold the target country contributes to training. In each country holdout, apply the shared curve or, for the mixed and separate benchmarks, carry over the retained country’s fitted curve. An absent country’s climate deviation cannot be estimated on retained outcomes. Use the same dynamics for the blind prediction and the separately calibrated prediction. Only the latter fits one target reporting multiplier on complete 2013–2016 target weeks. [Transfer protocol](../notes/modelling-methodology.md#climate-transfer-in-the-four-location-pilot) · [Fitting and exposure exports](../notes/pilot/pilot-geographic-holdouts.md#observation-files-for-fitting-and-tuning)

**Checks on the supplied snapshot.** I enumerated the native seven-day intervals contained in 2013–2016 and reproduced the donor counts above. The joint climate fits retain 623 weeks when a Japan location is held and 622 when a US region is held, before screens. I also read the first population anchors and summed the six states in each HHS preset. With the default staging command’s flat extension, the opening populations are 5,431,000 in Hokkaido, 1,415,000 in Okinawa, 14,733,282 in Region 1 and 52,289,731 in Region 5. For example, carrying a Hokkaido opening fraction to Okinawa multiplies its corresponding count by 1,415,000 / 5,431,000, or 0.26054. A fit using the optional December supplement must take its day-one populations from that build. These checks used calendar and demographic inputs only. [Pilot builder](../scripts/stage_first_panel.py) · [Population inputs and region presets](../scripts/build_daily_demography.jl) · [Demographic subset](../data/pilots/demography/) · [Opening supplement comparison](../notes/audits/daily-demography-committed-pilot.md#december-2012-opening-replay)

**Evidence and limits.** In Will’s six synthetic fits, a fixed generic native opening put every climate-scale estimate at the search ceiling of 2.0. Fitting the opening state on training weeks recovered 0.9375–1.0625 around the planted 1.0. That comparison supports profiling donor states. It supplies no estimate of how well opening states transfer between regions. This run fitted no model and used no target outcomes. [Synthetic fit and independent replay](2026-12-05_will_opening_nuisance_profile.md)

**Blockers and next action.** The public inventory and manifest document the short ERA5 pilots. Torkel’s preceding branch checked Japan’s 235 reference cells, and Will’s weather branch reports the measured US daily series. The measured Japan series and four-location join are still pending. Once the join passes, Torkel can profile the donor intercepts and opening fractions on the same retained weeks for all three fits and compare the two single-donor predictions in each country direction. Will and Torkel can then review the transport assumption, target reporting links, dispersion and US PCR background before freezing the scores. Will or Torkel can open the review PR for this proposal from the runner’s branch record. [Short-file inventory](../data/pilots/era5/README.md) · [Manifest](../data/analysis-inputs.toml) · [Japan receiving check](https://github.com/will-s-hart/rsv-seasonality/blob/6a03cb2/Reports/2026-12-07_torkel_codex.md) · [Weather staging PR #127](https://github.com/will-s-hart/rsv-seasonality/pull/127)

## Publication record

Starting commit `e215e108445b18dfa202d23115da84723a35b75f`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-07-pilot-target-opening-transfer` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-07-pilot-target-opening-transfer?expand=1).

- Added `Reports/2026-12-07_2_torkel_codex.md`
- Edited `notes/analysis-plan.md`
- Edited `notes/modelling-methodology.md`
