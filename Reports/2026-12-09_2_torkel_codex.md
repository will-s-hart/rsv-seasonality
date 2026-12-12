# ERA5 inventory for Japan and the US and the Region 5 clock weights

9 December 2026 · Source commit `7c7ad93a9adf613f1f47c0973d735fbf65a53737` · [Issue #22](https://github.com/will-s-hart/rsv-seasonality/issues/22#issuecomment-7552314983)

**The public inventory covers Hokkaido, Okinawa and HHS Regions 1 and 5.** The manifest marks the continuous delivery `continuous_pilot_verified` and lists SHA-256 hashes for the cell, clock and regional tables, the extraction receipt, the independent cell reconciliation and the native-date join. Use `weather_daily.csv` (SHA-256 `5db82de8f5196456b5637268e15afbfd7759804475458ec26b5754a5a81093c3`) for regional training histories. For cell-level work, retain `(location_id, time_zone, latitude, longitude, date)` as the key. [Manifest and six hashes](../data/analysis-inputs.toml) · [Receiving verification](2026-12-08_will_pilot_weather_inventory.md)

**Source and coverage.** Both countries use Copernicus Climate Change Service final ERA5 hourly single-level reanalysis (`expver=0001`), Earthmover snapshot `VKGPX45BPEQJMVZZXZEG`, group `single/temporal`, on the 0.25° grid. The extraction used 2 m air temperature (`t2m`, K), 2 m dewpoint (`d2m`, K) and surface pressure (`sp`, Pa). Specific humidity was derived at each cell-hour before local-day averaging and resident weighting. The regional file gives temperature in °C and specific humidity in g/kg. Precipitation is outside this draw. The three short NetCDF pilots have a separate inventory covering the 3 December 2026 extraction, box bounds, weekly UTC windows, attribution and CC BY 4.0 terms. [Short-file provenance](../data/pilots/era5/README.md) · [NetCDF hashes](../data/pilots/era5/SHA256SUMS)

| Continuous footprint | UTC start, inclusive | UTC stop, exclusive | Local dates, inclusive |
| --- | --- | --- | --- |
| Hokkaido and Okinawa, Tokyo | 23 Dec 2012 15:00 | 29 Dec 2019 15:00 | 24 Dec 2012–29 Dec 2019 |
| Regions 1 and 5, Eastern | 23 Dec 2012 05:00 | 29 Dec 2019 05:00 | 23 Dec 2012–28 Dec 2019 |
| Region 5, Central | 23 Dec 2012 06:00 | 29 Dec 2019 06:00 | 23 Dec 2012–28 Dec 2019 |

Each clock supplies 61,488 hours and 2,562 dates including the seven opening lag dates. The independent extraction found finite values for each field at 2,318 cells over the 61,498-hour union (142,552,364 cell-hours per field). The receiving join reconciled 10,248 regional days to all 1,460 native weekly intervals, including eight unassigned crossings. [Continuous extraction](2026-12-07_department_weather_completion.md) · [Native-join replay](2026-12-08_will_pilot_weather_inventory.md)

**Why Region 5 needs the clock in its key.** I grouped the committed Region 5 allocation by cell centre and summed the positive resident counts for each clock. The 1,082 Central and 684 Eastern rows cover 1,727 centres. The 39 centres present on both clocks contain 160,308 Central and 243,498 Eastern residents, together 0.781% of the region’s 51,725,489 residents. Even assigning each shared centre to its more populous clock would put 64,952 residents on the other clock’s daily window, the sum of the smaller allocation at each centre. These counts measure resident assignment. Historical patient and laboratory catchment weights remain unknown. [US resident allocation](../data/pilots/us-era5-cells/retained-cells.csv)

Those 39 centres imply 39 × 2,562 = 99,918 paired dates. Across all four locations, (202 Hokkaido + 33 Okinawa + 356 Region 1 + 1,766 Region 5) × 2,562 gives the manifest’s 6,038,634 cell–clock days. Will’s receiving check in open PR #203 matched every shared-cell date pair. Its hourly replay at two shared cells reproduced 64 cell–clock days spanning the delivery endpoints and all 14 clock-change dates within nine-decimal rounding. Across all paired dates the median absolute Eastern–Central differences were 0.11020 °C and 0.04318 g/kg. Those medians describe differences within shared cells. Each stratum contributes its own resident-weighted mean to the single Region 5 regional row for that date. [Japan cell allocation](../data/pilots/japan-era5-reference-cells/positive_cells.csv) · [Will’s measured replay at the pinned revision](https://github.com/will-s-hart/rsv-seasonality/blob/5bda740e3d1df991d76839fc2c456aa2e4e369bd/Reports/2026-12-09_will_region5_shared_cell_clocks.md)

**Handoff.** This run checked the staged allocation tables and manifest. The weather values and file digests above come from the cited receiving runs. Weather acquisition is complete for this pilot. Torkel can use the pinned regional series when reviewing the retained-training likelihood profiles in #212. Will and Torkel still need to agree the observation and scoring choices for the joint freeze in #108 before held-out evaluation. [Training profiles](https://github.com/will-s-hart/rsv-seasonality/pull/212) · [Pilot release](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Publication record

Starting commit `7c7ad93a9adf613f1f47c0973d735fbf65a53737`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/issue-22-era5-region5-clock-weights` for review; it is not merged into `main`. Related issue: https://github.com/will-s-hart/rsv-seasonality/issues/22. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/issue-22-era5-region5-clock-weights?expand=1).

- Added `Reports/2026-12-09_2_torkel_codex.md`
- Edited `notes/analysis-plan.md`
