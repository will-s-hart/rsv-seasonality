# How far should the first RSV likelihood profile move the climate weights?

9 December 2026 · Source commit `702c5ecfdaba0ac22a71f8fbbb7b67827da2c7ba` · [Climate identifiability #65](https://github.com/will-s-hart/rsv-seasonality/issues/65) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

**With Hokkaido held out, the separate fit needs a coefficient step of 0.396 to change the retained daily climate response by 0.010 root mean square (RMS) along its weakest supported direction. The shared fit needs 0.122.** A common coefficient grid would give the two models daily perturbations differing by a factor of 3.25. I calculated the steps below from the published lag-zero singular values for measured ERA5 and the retained location-day counts. They set the scale for a weekly likelihood comparison. [Measured spectra and calendars](2026-12-08_will_fixed_lag_weather_support.md)

| Held out | Retained location-days | Shared step | Mixed step | Separate step |
| --- | ---: | ---: | ---: | ---: |
| None | 5,838 | 0.132 | 0.169 | 0.199 |
| Hokkaido | 4,382 | 0.122 | 0.187 | 0.396 |
| Okinawa | 4,382 | 0.139 | 0.171 | 0.297 |
| HHS Region 1 | 4,375 | 0.128 | 0.168 | 0.260 |
| HHS Region 5 | 4,375 | 0.127 | 0.167 | 0.236 |
| Both Japanese prefectures | 2,926 | 0.133 | 0.133 | 0.133 |
| Both US regions | 2,912 | 0.126 | 0.126 | 0.126 |

**Calculation.** Let `X` be the daily feature matrix after subtracting each retained location’s mean, `N` its row count, and `v` a unit right singular vector with singular value `s`. A coefficient displacement `h*v` changes the within-location contribution to log reproduction by `X*(h*v)`, with RMS `abs(h)*s/sqrt(N)`. Each retained Japanese location contributes 1,456 days and each US location 1,463, including its opening crossing. For example, `0.010*sqrt(4382)/1.671` gives the Hokkaido-held separate step. Use the full-precision singular value in a run. The table uses the smallest positive singular value rounded in the source. In either country holdout, the absent country’s coefficients give zero columns in the mixed and separate designs. No finite step in those columns changes the retained trajectory. [Feature definitions](../notes/modelling-methodology.md#what-the-training-weather-can-identify-in-the-two-feature-ude)

**Which country contrast does the mixed profile test?** In the all-location fit, the published weak vector is approximately `(−0.573, 0.545, 0.612)` for the shared temperature feature and the Japanese and US joint temperature–humidity features. Its projection onto the unit US-minus-Japan joint-weight contrast is only `(0.612 − 0.545)/√2 ≈ 0.047`. A 0.169 step changes the two joint weights in the same direction and their difference by only about 0.011. A flat weekly likelihood along this vector would therefore leave the country difference unresolved as a question. Profile the difference directly, including equality at zero, and refit the common joint-weight component and shared temperature weight at each point. The vector calculation uses the measured weather summaries alone. It supplies no uncertainty interval for the country difference. [Published mixed direction](2026-12-08_will_fixed_lag_weather_support.md)

**First profile proposed for review.** Start with the published `baseline` screen and contemporaneous weather. Use signed grid coordinates of −0.020, −0.010, 0, +0.010 and +0.020 in daily RMS units along each supported weak axis. Use the binomial-PCR training fit for that design and fold as the common coefficient origin for the paired reporting comparison. At each coordinate, refit the other supported climate directions, each retained location’s transmission intercept, native opening and reporting scale. Pair conditional binomial PCR with a beta-binomial fit using one concentration fitted across retained US regions. Hold the Japan observation specification, immunity, delays and PCR background rule common across the pair. Fit both laws on identical native weeks with the reported test totals. Record boundary optima. The signed coordinate describes the imposed component of the climate change before the orthogonal refit. Repeat lag seven and the published 100-test screen separately as sensitivities. [Proposed method and donor rule](../notes/modelling-methodology.md#first-weekly-profile-on-measured-weather) · [Synthetic reporting recovery](https://github.com/will-s-hart/rsv-seasonality/pull/189)

Advance the daily state through every crossing and excluded observation week without resetting it. Omit only the ineligible weekly likelihood terms. Under the 100-test screen this keeps the daily history for 36 omitted Region 1 weeks. Keep the fixed training-calendar reference for scaling and the main target-distance comparison. For the screened sensitivity also report distances to lagged predictor dates inside eligible retained weeks. The existing branches cover target distances, screen-specific weather spectra and synthetic reporting recovery. The table above converts the measured geometry to profile steps across the three pooling designs. [Distance comparison #165](https://github.com/will-s-hart/rsv-seasonality/pull/165) · [Screened spectra #181](https://github.com/will-s-hart/rsv-seasonality/pull/181) · [Synthetic seed extension #190](https://github.com/will-s-hart/rsv-seasonality/pull/190)

**Inputs and next action.** The current manifest answers issue #22 for Japan and the US. It records the continuous four-location ERA5 delivery as `continuous_pilot_verified`, pins the 10,248 regional days and covers both Region 5 clocks. The staged snapshot lacks the pinned `weather_daily.csv`, `weekly.csv` and full-precision `directions.csv`. This run calculated the grid from published summaries. It did not execute Julia, fit surveillance outcomes or emit likelihood keys. Torkel can use the existing verified bundle, agree the remaining nuisance settings with Will, and run the baseline profile, starting with the 830-week all-location fold. At the point where the likelihood sums its weekly terms, export `target,location_id,week_start,week_end`. Will can verify that file with `--screen baseline --target none --training-denominators`. The expected training exposures are 29,519 and 7,035 site-weeks for Hokkaido and Okinawa, and 53,365 and 344,733 PCR tests for Regions 1 and 5. The joint freeze remains pending. [ERA5 inventory](../data/analysis-inputs.toml) · [Receiving instructions](../data/README.md#receiving-check-for-the-four-location-pilot) · [Key and denominator verification](2026-12-09_will_pilot_training_denominators.md)

## Publication record

Starting commit `702c5ecfdaba0ac22a71f8fbbb7b67827da2c7ba`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-09-weather-scaled-likelihood-profiles` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-09-weather-scaled-likelihood-profiles?expand=1).

- Added `Reports/2026-12-09_torkel_codex.md`
- Edited `notes/analysis-plan.md`
- Edited `notes/modelling-methodology.md`
