# When can the Japan–US fit distinguish country climate responses?

4 December 2026 · Source commit `a2fa6cda5219b3599025b84e487aa7910e2c407f`

**Two countries can determine a unique shared climate response while leaving the difference between country responses unidentified.** I checked which output weights the weather can distinguish in the separate, shared and mixed versions of Torkel’s two-feature UDE. The earlier synthetic experiment considered coincident temperature and humidity features. This check allows the direction of feature variation to differ between countries and accounts for free location intercepts. [Worked example and rank table](../notes/modelling-methodology.md#what-the-training-weather-can-identify-in-the-two-feature-ude) · [Earlier pooling experiment](https://github.com/will-s-hart/rsv-seasonality/blob/b5eee04/Reports/2026-12-02_3_torkel_codex.md)

Suppose that within each Japanese location the two neural features vary in the direction (1, 1), and within each US location they vary in the direction (1, 2). Assign synthetic daily response slopes of 2 and 3 along those directions. The shared fit recovers weights (1, 1). In the mixed fit, a shared first weight of 1 and equal country weights of 1 reproduce both slopes exactly. A shared first weight of 0 and country weights of 2 for Japan and 1.5 for the US do so too. The separate fit identifies only one combination per country. Adding a second, independent feature direction in Japan identifies all three mixed weights, while the two separate US weights remain underdetermined.

I checked the ranks by reducing the within-location contrast equations. They are 2, 2 and 2 for the shared, mixed and separate designs respectively, increasing to 2, 3 and 3 with the extra Japan direction. These are exact fits to constructed daily contrasts. No Julia run, surveillance fit or empirical climate estimate was made. Weekly observations can lose information through delays and aggregation even when daily contrasts distinguish every weight. [Observation model](../src/observation_link.jl)

**Inputs and next action.** Issue #22’s public inventory is present and the manifest records `pilot_verified`. The three-week pilot covers Hokkaido, Okinawa and HHS Region 1. The existing ingestion branch covers the replay and proposed extraction, and PR #60 covers the observation and demography panel. Torkel can apply the rank check now to the existing synthetic training histories and profile the weekly likelihood along its weakest direction. The empirical check needs continuous resident-weighted daily temperature and specific humidity for those three locations and Region 5. The ingestion proposal requests hourly temperature, dewpoint and surface pressure from 24 December 2012 in Japan and 23 December 2012 in the US through the last native week of 2019, allowing seven lag days. Will and Torkel still need to agree the weights and extraction window. Fit the feature scaling and check the ranks using training histories only. [Pilot inventory](../data/pilots/era5/README.md) · [Manifest](../data/analysis-inputs.toml) · [Extraction proposal](https://github.com/will-s-hart/rsv-seasonality/blob/e0deb98/Reports/2026-12-04_torkel_codex.md) · [First panel, PR #60](https://github.com/will-s-hart/rsv-seasonality/pull/60)

No tracking issue was supplied for this modelling task. Will or Torkel can supply one and open the review PR from the runner’s branch record.

## Publication record

Starting commit `a2fa6cda5219b3599025b84e487aa7910e2c407f`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-04-climate-pooling-identifiability` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-04-climate-pooling-identifiability?expand=1).

- Added `Reports/2026-12-04_2_torkel_codex.md`
- Edited `notes/analysis-plan.md`
- Edited `notes/modelling-methodology.md`
