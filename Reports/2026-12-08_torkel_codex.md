# Japan and US ERA5 inventory and retained training dates

8 December 2026 · Source commit `6ea89b4bae620091f10eabdd28700e6e1c1e6313` · [Issue #22](https://github.com/will-s-hart/rsv-seasonality/issues/22#issuecomment-7501951948)

**The continuous weather delivery is complete for Hokkaido, Okinawa and HHS Regions 1 and 5.** The public inventory in open PR #147 identifies the snapshot and gives all six verified output and receipt hashes. At the starting commit, the manifest still says `pilot_verified` and describes continuous extraction as pending. Use the inventory at Will’s pinned commit for the handoff. The scheduled and department runs agreed byte for byte on the cell, clock and regional files. The joint analysis freeze remains pending in #108. [Pinned inventory](https://github.com/will-s-hart/rsv-seasonality/blob/a48904f2ae4ded09189d24dc03dbace9521b6fe4/data/analysis-inputs.toml) · [Verification report](https://github.com/will-s-hart/rsv-seasonality/blob/a48904f2ae4ded09189d24dc03dbace9521b6fe4/Reports/2026-12-08_will_pilot_weather_inventory.md) · [Starting manifest](../data/analysis-inputs.toml)

The source is Copernicus final ERA5 hourly single-level reanalysis (`expver=0001`), Earthmover snapshot `VKGPX45BPEQJMVZZXZEG`, group `single/temporal`, on the regular 0.25° grid. The extraction used 2 m temperature (`t2m`, K), 2 m dewpoint (`d2m`, K) and surface pressure (`sp`, Pa). Specific humidity was derived at each cell-hour before local-day aggregation and resident weighting. The regional series supplies temperature in °C and specific humidity in g/kg. The original three NetCDF samples, extracted on 3 December, have a separate inventory with boxes, UTC windows, attribution, CC BY 4.0 terms and file hashes. [Short-file inventory](../data/pilots/era5/README.md) · [Short-file hashes](../data/pilots/era5/SHA256SUMS) · [Continuous extraction](https://github.com/will-s-hart/rsv-seasonality/pull/127#issuecomment-7496001996)

| Continuous clock and locations | UTC start (inclusive) | UTC stop (exclusive) | Local dates (inclusive) |
| --- | --- | --- | --- |
| Tokyo · Hokkaido and Okinawa | 23 Dec 2012 15:00 | 29 Dec 2019 15:00 | 24 Dec 2012–29 Dec 2019 |
| Eastern · Regions 1 and 5 | 23 Dec 2012 05:00 | 29 Dec 2019 05:00 | 23 Dec 2012–28 Dec 2019 |
| Central · Region 5 | 23 Dec 2012 06:00 | 29 Dec 2019 06:00 | 23 Dec 2012–28 Dec 2019 |

Each clock covers 61,488 hours and 2,562 local dates, including seven opening lag days. The two runs verified 142,552,364 selected cell-hours per field across 2,318 distinct cells. The 6,038,634 cell-day rows have SHA-256 `2b5649d3fbde4c0e3764d1c292d85728517c07c79ed361337363b4273707136a`. The 10,248 regional rows have SHA-256 `5db82de8f5196456b5637268e15afbfd7759804475458ec26b5754a5a81093c3`. The final native-join receipt, `4e8302d5a32eab2c5353b14ffa0b8d3c4a4d7956016ea97bdf2c4529439aad8b`, covers both Region 5 clocks and all 1,460 native intervals, including eight unassigned crossings. [Department verification](https://github.com/will-s-hart/rsv-seasonality/blob/fb32bcc63b5142d4adaa872621f89e6a43ff85d6/Reports/2026-12-07_department_weather_completion.md) · [Native-join replay](https://github.com/will-s-hart/rsv-seasonality/pull/147)

## Calendar check for the retained-training analysis

I enumerated the native seven-day intervals wholly within 2013–2016. In each Japanese prefecture the baseline keys run every Monday–Sunday from 7–13 January 2013 through 19–25 December 2016 (207 weeks). In each US region they run every Sunday–Saturday from 6–12 January 2013 through 25–31 December 2016 (208 weeks). For the booked native start and maximum seven-day lag, the candidate weather history extends from the first lag date through the last scored training day, including the opening crossing. That gives 1,463 location-days per Japanese prefecture and 1,470 per US region. Region 5 contributes one resident-weighted regional observation per day. [Native fold definitions](../notes/pilot-geographic-holdouts.md) · [Weather reference and run-in rule](../notes/modelling-methodology.md#climate-transfer-in-the-four-location-pilot)

| Held out | Baseline retained location-weeks | Location-days from first lag to last training endpoint | Weight per retained location-date for scaling |
| --- | ---: | ---: | ---: |
| None | 830 | 5,866 | 1/5,844 |
| Hokkaido or Okinawa, separately | 623 | 4,403 | 1/4,383 |
| Region 1 or Region 5, separately | 622 | 4,396 | 1/4,383 |
| Both Japanese prefectures | 416 | 2,940 | 1/2,922 |
| Both US regions | 414 | 2,926 | 1/2,922 |

The scaling denominator gives equal weight to each retained location and each of its 1,461 calendar dates from 1 January 2013 through 31 December 2016. The weather-history column answers a different question. It includes December 2012 inputs that can drive training predictions and ends at each location’s last complete training week. The table is a calendar calculation before additional reporting screens.

**Blocker and next action.** The supplied stage contains the short pilots and the resident cell tables. It lacks the measured regional file `weather_daily.csv`. This run therefore establishes the calendar support only. To complete #65, Torkel needs the existing four-location regional CSV at the digest above. On those bytes, compute fold-specific temperature–humidity distances and within-location singular values and directions for the shared, mixed and separate designs. Supply Will with the contributing native keys and weights for comparison with the observation-screen receipt before empirical scoring. [Retained-training request](https://github.com/will-s-hart/rsv-seasonality/issues/65#issuecomment-7506706276) · [Joint freeze](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Publication record

Starting commit `6ea89b4bae620091f10eabdd28700e6e1c1e6313`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/issue-22-era5-inventory-training-calendar` for review; it is not merged into `main`. Related issue: https://github.com/will-s-hart/rsv-seasonality/issues/22. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/issue-22-era5-inventory-training-calendar?expand=1).

- Added `Reports/2026-12-08_torkel_codex.md`
- Edited `notes/analysis-plan.md`
