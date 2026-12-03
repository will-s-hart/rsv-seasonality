# ERA5 pilot inventory for Hokkaido, Okinawa and HHS Region 1

3 December 2026 · Source commit `3329a282a0ab8fb69658dbbb2ea3ca5461d8336e` · [Issue #22](https://github.com/will-s-hart/rsv-seasonality/issues/22)

**No verified ERA5 holding is available to link for any of the three boxes.** The public inventory records the gaps for Japan and the US. The manifest still lists climate as `missing`, the staged snapshot contains no pilot files, and the supplied branch and open PR summaries identify no subsequent acquisition. Holdings outside the snapshot remain unknown. This run had filesystem access only and could not retrieve samples from the Copernicus Climate Data Store (CDS). [Public inventory](../notes/data-sources.md#era5-inventory-gap-check-27-november-2026) · [Manifest](../data/analysis-inputs.toml) · [Previous branch report](https://github.com/will-s-hart/rsv-seasonality/blob/752c812ba6489d834d01df83754958040aa9d7d4/Reports/2026-12-02_torkel_codex.md)

**Requested product.** Both countries use the same specification for final ERA5 hourly reanalysis on single levels (`reanalysis-era5-single-levels`) on the regular 0.25° grid. The requested fields are `2m_temperature` (K), `2m_dewpoint_temperature` (K) and `surface_pressure` (Pa). The source note identifies the Copernicus Climate Change Service as provider and CC BY as the catalogue licence. [Pilot specification and UTC bounds](../notes/data-sources.md#proposed-japan-and-us-era5-acquisition-pilot) · [CDS catalogue](https://cds.climate.copernicus.eu/datasets/reanalysis-era5-single-levels?tab=overview)

| Area | Request bounds in degrees (north, west, south, east) | Clock | Expected UTC hours per field and cell (2013 W01 / W11 / W45) |
| --- | --- | --- | --- |
| Japan, Hokkaido | 46, 139, 41, 147 | Asia/Tokyo | 168 / 168 / 168 |
| Japan, Okinawa | 28, 122.5, 23.5, 132 | Asia/Tokyo | 168 / 168 / 168 |
| US, HHS Region 1 | 48, −74, 40.5, −66.5 | America/New_York | 168 / 167 / 169 |

I checked the hour counts by subtracting each inclusive UTC start from its exclusive stop in the specification. The windows cover the week opening in December 2012 and the March and November 2013 US clock changes. For all three boxes, the acquired release, returned grid, native field names and units, actual UTC coverage, retrieval date, file attribution and SHA-256 are unverified. Per-cell completeness also awaits the preserved files. [Calendar replay](2026-12-02_will_codex.md)

**Next action.** Torkel can compare existing originals with these boxes and windows in a CDS-capable environment and retrieve any missing samples. For each preserved file, calculate its SHA-256, record the provenance above and report both its full UTC extent and its coverage after clipping. For each field and retained cell, compare the clipped timestamps with the exact expected UTC sequence and require one non-missing value per hour. This catches a duplicate masking a gap and preserves both UTC instants for the repeated autumn local hour.

Keep the three-box pilot scope. The primary US surveillance panel uses Regions 1 and 5. Region 5 follows the pilot and needs a versioned sub-state Eastern/Central clock crosswalk and population weights for combining local-day weather. Before the full extraction, Will and Torkel still need to agree the empirical footprints, weighting and precipitation choice, and set the first local simulation day that consumes weather and the maximum lag. [Geography decision](https://github.com/will-s-hart/rsv-seasonality/issues/50#issuecomment-7373237792) · [Weekly observation panel](https://github.com/will-s-hart/rsv-seasonality/pull/52)

## Publication record

Starting commit `3329a282a0ab8fb69658dbbb2ea3ca5461d8336e`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/issue-22-issue-22-era5-pilot-holdings` for review; it is not merged into `main`. Related issue: https://github.com/will-s-hart/rsv-seasonality/issues/22. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/issue-22-issue-22-era5-pilot-holdings?expand=1).

- Added `Reports/2026-12-03_2_torkel_codex.md`
- Edited `notes/analysis-plan.md`
