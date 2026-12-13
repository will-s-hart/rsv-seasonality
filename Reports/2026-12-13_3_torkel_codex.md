# Japan and US ERA5 provenance for the 20 December review

13 December 2026 · Source commit `f8f76c1182c025a17509a54fba6e9ab4d2890239` · [Issue #22 steering decision](https://github.com/will-s-hart/rsv-seasonality/issues/22#issuecomment-7671813457)

**Retain the verified final ERA5 release for Hokkaido, Okinawa and HHS Regions 1 and 5.** The public manifest pins the continuous delivery used by the retrospective pilot. Early Region 5 training fits carry the pre-2014 Great Lakes caveat. The hourly coverage and seven-station comparison are now on the supplied main in #350 and #355. The evidence supports flagging those fits. The magnitude of any regional weather correction remains unknown. [Input manifest](../data/analysis-inputs.toml) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Hourly coverage #350](https://github.com/will-s-hart/rsv-seasonality/pull/350) · [Station comparison #355](https://github.com/will-s-hart/rsv-seasonality/pull/355)

## Weather used by the pilot

Copernicus Climate Change Service final ERA5 hourly single levels (`reanalysis-era5-single-levels`, DOI `10.24381/cds.adbb2d47`, `expver=0001`) came from Earthmover’s public Icechunk mirror, snapshot `VKGPX45BPEQJMVZZXZEG`, group `single/temporal`, on the regular 0.25° grid. The extraction used 2 m air temperature (`t2m`, K), 2 m dewpoint temperature (`d2m`, K) and surface pressure (`sp`, Pa). Specific humidity was derived from dewpoint and pressure at each cell-hour before local-day averaging and resident weighting. The daily outputs give air temperature in °C and specific humidity in g/kg. Precipitation is outside this release. The three short NetCDF samples were extracted on 3 December 2026. Their inventory gives the request boxes, exact UTC windows, CC BY 4.0 attribution and file hashes. The continuous extraction completed on 7 December. [Pilot source and sample inventory](../data/pilots/era5/README.md) · [Sample SHA-256 pins](../data/pilots/era5/SHA256SUMS) · [Continuous extraction](2026-12-07_department_weather_completion.md)

| Locations and resident clock | Native weather dates, inclusive | First model day | First UTC hour | Exclusive UTC stop |
| --- | --- | --- | --- | --- |
| Hokkaido and Okinawa · Asia/Tokyo | 24 Dec 2012–29 Dec 2019 | 31 Dec 2012 | 23 Dec 2012 15:00 | 29 Dec 2019 15:00 |
| Regions 1 and 5 · America/New_York | 23 Dec 2012–28 Dec 2019 | 30 Dec 2012 | 23 Dec 2012 05:00 | 29 Dec 2019 05:00 |
| Region 5 · America/Chicago | 23 Dec 2012–28 Dec 2019 | 30 Dec 2012 | 23 Dec 2012 06:00 | 29 Dec 2019 06:00 |

Each of the five location–clock series contains 61,488 UTC hours and 2,562 local days, including seven opening lag days. The 2010 census weights retain 202 Hokkaido cells, 33 Okinawa cells, 356 Region 1 cells and 1,727 distinct Region 5 cells. Keep `time_zone` in the cell-day key. Both clocks contribute at 39 Region 5 centres. The hourly extraction verified 142,552,364 finite cell-hours per field across 2,318 distinct cells. The native join preserves Japan’s Monday–Sunday and the US Sunday–Saturday intervals, all 1,460 weeks including eight unassigned crossings. [Japan weights](../data/pilots/japan-era5-reference-cells/positive_cells.csv) · [US weights](../data/pilots/us-era5-cells/retained-cells.csv) · [Shared-clock replay](2026-12-09_will_region5_shared_cell_clocks.md) · [Native joins](2026-12-08_will_pilot_weather_inventory.md)

### Output and verification receipts

The receiving inventory records 6,038,634 cell–clock days, 12,810 location–clock days and 10,248 location-days. Its weekly input has SHA-256 `bd99a425b5c5701c1c2f4b3483902e384de0be847c0547f66fd63bad91a2fe1e`. The six pins below identify the received delivery. The full bundle receiving receipt is `60e89dbd835529d18cd3d9e52e445cd5d65ea44908e461c2a3e1344740921d46`. This review checked the committed pins and published replays. The continuous weather bytes were not rehashed here. [Manifest](../data/analysis-inputs.toml) · [Receiving check](2026-12-08_will_pilot_bundle_receiving.md)

| Delivered file | SHA-256 |
| --- | --- |
| `cell_daily.csv.gz` | `2b5649d3fbde4c0e3764d1c292d85728517c07c79ed361337363b4273707136a` |
| `clock_daily.csv` | `4b6afd78c8e09944a891ad4d7ae5bd2330bfc755bfe10bbd26557020b39ae717` |
| `weather_daily.csv` | `5db82de8f5196456b5637268e15afbfd7759804475458ec26b5754a5a81093c3` |
| `receipt.json` | `a52ec902f858970c84154ae36d19505fd97fc21e42745666020fc87a3ed9651f` |
| `independent-cell-reconciliation.json` | `298f2df89300438f28ddb43414542a73e54d4d326977f25ae3043642356a7459` |
| `native-join.json` | `4e8302d5a32eab2c5353b14ffa0b8d3c4a4d7956016ea97bdf2c4529439aad8b` |

## Early Region 5 evidence and provider status

ECMWF documents missing sea-surface-temperature nudging over the Great Lakes before 2014, with winter air temperatures too cold and summer temperatures too warm. C3S also describes a dry anomaly and a monthly climatological adjustment. Two shoreline products identify contact with nominal cells carrying 19.27% and 19.46% of Region 5 residents, respectively, and zero contact in Region 1. The native production footprint and the hourly effect on delivered cells remain unresolved. [Provider notices and shoreline audit](2026-12-12_will_era5_great_lakes_provenance.md)

For 23 December 2012 through 31 December 2013 local time, each Region 5 clock needs 374 dates and 8,976 hours. Including the union of hours at shared centres gives 15,501,591 distinct cell–UTC-hour pairs per field. NOAA’s seven routine airport series supplied 51,655 complete matches within ten minutes, four exactly on the hour. I joined the seven published station cell centres to the committed Region 5 allocation by latitude, longitude and clock. The four Central rows sum to 1,391,808 of 25,081,979 residents (5.55%). The three Eastern rows sum to 628,395 of 26,643,510 (2.36%). Together these cells carry 3.91% of the region’s resident weight. This describes the selected cells’ allocation. Station representativeness also depends on surface, instrument height and timing. [Comparison window](2026-12-13_torkel_codex.md) · [Station coordinates and matches](2026-12-13_will_region5_hourly_station_reference.md) · [Allocation used for the sums](../data/pilots/us-era5-cells/retained-cells.csv)

At Duluth Sky Harbor and Cleveland Burke Lakefront, whose matched centres lie inside mapped water, winter ERA5 minus airport temperature averaged −1.23 and −0.45 °C respectively. Winter specific-humidity differences had opposite signs (−0.092 and +0.027 g/kg). The hourly ERA5 reads reproduced all 2,618 corresponding delivered cell-days. That verifies the local-day values at the sampled cells. Inferring a regional adjustment still requires evidence on which model cells were affected and how representative the observations are. [Measured station replay](2026-12-13_will_region5_hourly_station_reference.md)

| Owner and provider | Evidence available on 13 December | Missing input for the 20 December review |
| --- | --- | --- |
| Torkel · ECMWF/C3S | Archived and current notices document the fault. The delivered static land–sea mask and shoreline polygons describe geography. | Obtain the versioned native nudging mask or affected grid-point identifiers, production stream and effective start/stop times in UTC, and the interpolation to the delivered 0.25° cells. The end of the 2013 local window includes five Eastern or six Central hours on 1 January 2014 UTC. |
| Torkel · NOAA NCEI and Great Lakes observing operators, including NOAA NDBC | ISD station histories and routine reports support the airport pairs. The published elevations locate the stations. | Identify an offshore or co-located deployment overlapping the early window. Verify dated positions, sensor heights above water or ground, pressure reference, observation times, gaps and quality flags for air temperature, dewpoint or humidity, and pressure. Winter coverage matters for the reported cold anomaly. |
| Torkel · ECMWF observation feedback | The NOAA archives identify the observations. Their use by ERA5 is unverified. | Match platform and report identifiers, variables and UTC times to production feedback showing which reports were assimilated, rejected or unused. Independence remains unknown where the feedback is missing. |

This filesystem review found no production mask, deployment history or assimilation feedback for those checks and made no provider request. For 20 December, Torkel will record any dated provider evidence or the outstanding input. Will or delivery review can independently match a new source to the pinned hours and cells, check temperature and derived humidity on common UTC pairs, and report coverage by season and resident clock before interpreting the early fits. Historical predictor availability at each forecast origin has its own decision under #34. The joint analysis freeze remains pending under #108. [Provenance decision](https://github.com/will-s-hart/rsv-seasonality/issues/22#issuecomment-7671813457) · [Historical availability #34](https://github.com/will-s-hart/rsv-seasonality/issues/34) · [Freeze #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Publication record

Starting commit `f8f76c1182c025a17509a54fba6e9ab4d2890239`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/issue-22-era5-provenance-review` for review; it is not merged into `main`. Related issue: https://github.com/will-s-hart/rsv-seasonality/issues/22. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/issue-22-era5-provenance-review?expand=1).

- Added `Reports/2026-12-13_3_torkel_codex.md`
- Edited `notes/analysis-plan.md`
