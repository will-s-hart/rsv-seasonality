# Great Lakes ERA5 mask and offshore observations for the 20 December review

14 December 2026 · Source commit `3b641ae8f95cc1c44b46d0509b943d71e567e099` · [Issue #22 request](https://github.com/will-s-hart/rsv-seasonality/issues/22#issuecomment-7676707115)

**Neither requested delivery is documented in the 14 December snapshot.** ECMWF’s notices confirm that the Great Lakes lacked sea-surface-temperature nudging before 2014. The effective UTC hour and the affected native grid points remain unknown. The station evidence covers seven airports. The project has yet to verify an offshore deployment with dated sensor heights and matching ERA5 assimilation feedback. This check used the staged inventory, reports and issue history. No provider was contacted during this run. [Provider notices and shoreline comparison](2026-12-12_will_era5_great_lakes_provenance.md) · [Station comparison](2026-12-13_will_region5_hourly_station_reference.md)

**Retain final ERA5 for the retrospective pilot and flag early Region 5 fits.** The #360 handoff merged on 13 December. I matched its Earthmover snapshot `VKGPX45BPEQJMVZZXZEG` and all six published output and receipt hashes to the current manifest. The handoff gives the exact native dates and UTC bounds for Tokyo, Eastern and Central, including both clocks in Region 5. It documents final single-level ERA5 (`expver=0001`), the 0.25° grid, 2 m temperature and dewpoint (K), and surface pressure (Pa). The delivery derives specific humidity at each cell-hour before averaging and reports daily temperature in °C and humidity in g/kg. This was a comparison of published pins. The original receiving checks cover the weather bytes. [Merged review](2026-12-13_2100_will_codex.md) · [Dated windows and output hashes](2026-12-13_3_torkel_codex.md) · [Current manifest](../data/analysis-inputs.toml)

| Provider and record | What Torkel needs for 20 December |
| --- | --- |
| ECMWF/C3S production | Obtain the versioned nudging mask or affected native grid-point identifiers, the production stream, the last affected and first corrected UTC hours, and the interpolation to the delivered grid. The final local date, 31 December 2013, includes 00:00–04:00 UTC on 1 January 2014 in Eastern time and 00:00–05:00 UTC in Central time. The year in the notice cannot classify those hours. |
| NOAA NDBC or the platform operator | Identify a deployment in or co-located with a retained cell during 23 December 2012–31 December 2013 local time. Obtain the platform identifier, dated position and deployment intervals, air-temperature and humidity sensor heights above water, pressure reference, UTC observation times and quality flags. Check winter coverage explicitly. |
| ECMWF observation feedback | Match that platform’s report identifiers, variables and UTC times to final ERA5 feedback showing which observations were used, rejected or unused. A missing match leaves assimilation status unknown. |

The existing winter measurements give Will two specific cells to check. Duluth Sky Harbor lies 4.52 km from its matched centre and Cleveland Burke Lakefront lies 7.34 km from its centre. Both centres fall inside mapped lake water. For the 99 winter dates in the comparison, the published ten-minute matches cover 2,299 of 2,376 hours at Duluth and 1,923 of 2,376 at Cleveland. ERA5 minus airport temperature averaged −1.23 and −0.45 °C respectively, while the specific-humidity differences had opposite signs. Station elevations do not establish the height of either sensor above water. These comparisons leave the regional bias unresolved. [Station geometry, seasonal pairs and differences](2026-12-13_will_region5_hourly_station_reference.md)

Torkel owns the provider follow-up. Will or delivery review can match any supplied records to the pinned cells and UTC hours, derive humidity on common hours and report coverage by season and resident clock. The full early window has 15,501,591 distinct cell–hour pairs per field, including the union at 39 dual-clock centres. Until the affected cells or representative hourly discrepancies can be verified, the evidence supports a caveat on 2013 Region 5 scores and supplies no regional correction. Historical predictor availability remains a separate question under #34. [Hourly comparison window](2026-12-13_torkel_codex.md) · [Pilot decision #108](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Historical availability #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

## Publication record

Starting commit `3b641ae8f95cc1c44b46d0509b943d71e567e099`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/issue-22-great-lakes-era5-provider-status` for review; it is not merged into `main`. Related issue: https://github.com/will-s-hart/rsv-seasonality/issues/22. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/issue-22-great-lakes-era5-provider-status?expand=1).

- Added `Reports/2026-12-14_torkel_codex.md`
- Edited `notes/analysis-plan.md`
