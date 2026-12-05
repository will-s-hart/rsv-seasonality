# Which climate fits can transfer to a held-out location or country?

5 December 2026 · Source commit `37ffe0d0890bb371b15539eda1ab0f0f59d62afe` · [Issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34#issuecomment-7407251383)

**Yes. Use the four single-location folds as pilot diagnostics and report Japan-to-US and US-to-Japan transfer separately.** Will's PR #67 established which weeks are available. This contribution answers which climate coefficients each fold can learn and how to compare blind prediction with target observation-scale calibration. [Fold proposal](https://github.com/will-s-hart/rsv-seasonality/pull/67) · [Agreed method](../notes/modelling-methodology.md#climate-transfer-in-the-four-location-pilot)

| Target held out | Retained training weeks | Retained tuning weeks | Target weeks available for scale calibration | Target evaluation weeks |
| --- | ---: | ---: | ---: | ---: |
| Hokkaido or Okinawa, one at a time | 623 | 156 | 207 | 104 |
| HHS Region 1 or 5, one at a time | 622 | 156 | 208 | 103 |
| Both US regions, train in Japan | 414 | 104 | 416 | 206 |
| Both Japan prefectures, train in the US | 416 | 104 | 414 | 208 |

I counted the 365 native seven-day intervals per location from 31 December 2012 in Japan and 30 December 2012 in the US. Requiring both endpoints in a split gives 207/52/104 training/tuning/evaluation weeks per Japan location and 208/52/103 per US location. Two weeks per location cross a boundary. These are calendar counts before observation screens. The independent panel review reconciled the eight exclusions against the staged observations. [Panel verification](2026-12-04_will_codex.md#review-and-integration)

**A country holdout leaves entire climate coefficients unobserved.** Consider the existing two-feature design with temperature feature `x` and joint temperature–humidity feature `z`. For Japan-only training, the mixed design has columns `(x, z, 0)` and the separate design has `(x, z, 0, 0)` in shared-first or Japan-first order respectively. If within-location contrasts in `(x, z)` span two dimensions across the retained histories, the shared, mixed and separate designs have ranks 2/2, 2/3 and 2/4. Exchanging the countries exchanges the missing columns. This is an algebraic upper bound attained under the stated condition. No weather history or likelihood was fitted here. [Model and design matrices](../notes/modelling-methodology.md#what-the-training-weather-can-identify-in-the-two-feature-ude)

All three fits have a candidate target curve in a single-location fold because the other location in its country remains in training. In country transfer, the shared curve is defined. A mixed fit needs an explicit value for the unseen country term, and a separate fit can supply only a borrowed source curve. If both borrow the source coefficient in this two-feature example, all three use the same two-coefficient source model under identical fitting choices. Reporting three independent transfer comparisons would overstate what the fold tests.

**Before scoring**, estimate temperature and humidity scaling and response centring on retained locations' 2013–2016 weather, then freeze them. Inspect joint weather distances against the retained training trajectories and compare them with distances across retained calendar years. Include run-in weather in the design check. Report extrapolation by location and season. Blind prediction needs a prespecified target intercept, initial state and observation model. For the separately labelled calibrated score, fit one reporting multiplier per target location on its complete 2013–2016 weeks, keeping the climate curve and dynamics fixed. Use identical evaluation weeks for the two scores. [Support metric and calibration rule](../notes/modelling-methodology.md#climate-transfer-in-the-four-location-pilot)

**Blockers and next action.** The manifest records `pilot_verified`, and the issue #22 review branch addresses resident allocation. The pilot contains three sample weeks for Hokkaido, Okinawa and Region 1. For the empirical support check Torkel needs continuous resident-weighted daily temperature and specific humidity for those locations and Region 5, from 24 December 2012 in Japan and 23 December in the US through their final local weeks in December 2019. Will can verify the dates and supply target observation parameters with an independent basis for blind prediction. Torkel can then calculate the fold distances and design ranks before scoring. No empirical transfer score or Julia run was produced. Will or Torkel can open the review PR from the runner's branch record. [ERA5 inventory](../data/pilots/era5/README.md) · [Manifest](../data/analysis-inputs.toml) · [Resident-weight handoff](https://github.com/will-s-hart/rsv-seasonality/blob/2f2e7b2/Reports/2026-12-05_torkel_codex.md)

## Publication record

Starting commit `37ffe0d0890bb371b15539eda1ab0f0f59d62afe`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-05-pilot-climate-transfer` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-05-pilot-climate-transfer?expand=1).

- Added `Reports/2026-12-05_2_torkel_codex.md`
- Edited `notes/analysis-plan.md`
- Edited `notes/modelling-methodology.md`
