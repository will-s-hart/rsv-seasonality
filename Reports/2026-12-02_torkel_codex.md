# ERA5 pilot holdings for Japan and US HHS Region 1

2 December 2026 · Source commit `1c12d8c57f96e5c9898887b272c49446321777e8` · [Issue #22](https://github.com/will-s-hart/rsv-seasonality/issues/22)

Neither country has a verified ERA5 holding to link in the supplied snapshot. The public inventory records the gaps, and the manifest still marks climate as `missing`. PR #33 supplies the pilot specification. None of the other supplied branch or open PR summaries identifies an acquisition. Holdings outside the snapshot remain unknown. [Inventory gap table](../notes/data-sources.md#era5-inventory-gap-check-27-november-2026) · [Manifest](../data/analysis-inputs.toml) · [PR #33](https://github.com/will-s-hart/rsv-seasonality/pull/33)

The pilot can proceed as specified. For both countries the request is for final ERA5 hourly single levels on the 0.25° grid, from the Copernicus Climate Change Service Climate Data Store (CDS). The requested variables are `2m_temperature` (K), `2m_dewpoint_temperature` (K) and `surface_pressure` (Pa). The source note records CC BY for the catalogue entry. [CDS product](https://cds.climate.copernicus.eu/datasets/reanalysis-era5-single-levels?tab=overview) · [Pilot specification](../notes/data-sources.md#proposed-japan-and-us-era5-acquisition-pilot)

| Country and sample | Request box in degrees [north, west, south, east] | Local clock |
| --- | --- | --- |
| Japan, Hokkaido | [46, 139, 41, 147] | Asia/Tokyo |
| Japan, Okinawa | [28, 122.5, 23.5, 132] | Asia/Tokyo |
| US, HHS Region 1 | [48, −74, 40.5, −66.5] | America/New_York |

I checked the expected hour counts by subtracting the UTC endpoints in the specification. Each interval includes its start and excludes its stop. The counts apply to each field at each retained grid cell.

| Sample week | Japan UTC interval, both prefectures | Expected hours | Region 1 UTC interval | Expected hours |
| --- | --- | ---: | --- | ---: |
| 2013 W01, opening | 2012-12-30 15:00 to 2013-01-06 15:00 | 168 | 2012-12-30 05:00 to 2013-01-06 05:00 | 168 |
| 2013 W11, spring clock change | 2013-03-10 15:00 to 2013-03-17 15:00 | 168 | 2013-03-10 05:00 to 2013-03-17 04:00 | 167 |
| 2013 W45, autumn clock change | 2013-11-03 15:00 to 2013-11-10 15:00 | 168 | 2013-11-03 04:00 to 2013-11-10 05:00 | 169 |

**Acquisition blocker.** The staged files contain no ERA5 originals for Japan or the US, and this run has no CDS retrieval tool. For all three boxes, the acquired release, returned grid, native field names and units, actual UTC coverage, retrieval date, file attribution and SHA-256 remain unverified. [Will’s calendar check](2026-12-02_will_codex.md) · [Data conventions](../data/README.md)

**Next action.** Torkel can check existing holdings against the three boxes and intervals, then retrieve any missing samples through CDS. For each preserved file, record its SHA-256, acquisition metadata, returned grid and full UTC extent. Within each sample, verify one value per expected UTC hour for every field and retained cell, including both occurrences of the autumn repeated local hour. Publish the verified metadata and clipped coverage for each country. Before the full acquisition, Will and Torkel still need to agree the empirical footprints, weights and clock strata, precipitation, and the first simulated day that uses weather plus the maximum lag. [Analysis plan](../notes/analysis-plan.md#decision-gates-and-immediate-actions)

## Publication record

Starting commit `1c12d8c57f96e5c9898887b272c49446321777e8`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/issue-22-era5-pilot-inventory` for review; it is not merged into `main`. Related issue: https://github.com/will-s-hart/rsv-seasonality/issues/22. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/issue-22-era5-pilot-inventory?expand=1).

- Added `Reports/2026-12-02_torkel_codex.md`
- Edited `notes/analysis-plan.md`
