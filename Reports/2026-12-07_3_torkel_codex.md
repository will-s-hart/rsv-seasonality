# Receiving check for the four-location ERA5 cell-day file

7 December 2026 · Source commit `7e82854e37df08e62e50ab9bb52517afd610710b` · [Issue #22 request](https://github.com/will-s-hart/rsv-seasonality/issues/22#issuecomment-7483274711)

**The measured cell-day SHA-256 and combined hourly coverage receipt are still pending.** This receiving stage contains the published Japan and US resident weights and the three short ERA5 files. It contains neither the combined cell-day file nor the four e-Stat originals and signed allocation ledgers. The filesystem runner has no command execution or archive client, so it could neither run PR #127 nor observe a provider response. Will’s combined run stopped at `t2m` chunk `[75, 15, 46]` and subsequently saw HTTP 503 from S3 and GitHub. [Staging PR #127](https://github.com/will-s-hart/rsv-seasonality/pull/127) · [Short-file inventory, units and provenance](../data/pilots/era5/README.md)

## What the receiving runner verified

Both staged cell tables matched their published SHA-256 pins. Summing the Japan table as written gave allocated minus census differences of +2.34067 × 10⁻⁷ residents in Hokkaido and −2.21532 × 10⁻⁷ in Okinawa. The respective share sums minus one were +4.24959 × 10⁻¹⁴ and −1.59103 × 10⁻¹³. These checks reach prefecture totals. Comparing signed area and resident residuals for 20,693 owners and 229 municipalities or wards requires the original counts and geometries, boundary ownership, owner–cell intersections and signed reference controls. The positive-cell table omits the owner keys and areas. [Japan cell pin](../data/pilots/japan-era5-reference-cells/SHA256SUMS) · [US cell pin](../data/pilots/us-era5-cells/SHA256SUMS) · [Measured overlay and tolerances](2026-12-07_will_japan_era5_measured_reference.md)

I counted unique positive location–cell–clock keys in both tables and enumerated the UTC hours in each agreed interval by IANA local date. The resulting counts below are **expected coverage** for checking the measured delivery. Each key has 2,562 local dates and 61,488 required hours, including seven opening lag dates. Tokyo runs from 24 December 2012 to 29 December 2019 inclusive, with 24 hours every day. Eastern and Central each run from 23 December 2012 to 28 December 2019 inclusive, with seven 23-hour dates, seven 25-hour dates and 2,548 ordinary dates. [UTC bounds and aggregation rule](../notes/data-sources.md#proposed-first-extraction-for-the-retrospective-panel)

| Location | Clock | Positive cells on this clock | Expected cell-day rows |
| --- | --- | ---: | ---: |
| Hokkaido | Tokyo | 202 | 517,524 |
| Okinawa | Tokyo | 33 | 84,546 |
| HHS Region 1 | Eastern | 356 | 912,072 |
| HHS Region 5 | Eastern | 684 | 1,752,408 |
| HHS Region 5 | Central | 1,082 | 2,772,084 |
| **Total** | | **2,357** | **6,038,634** |

There are 2,318 distinct geographic cells. The 39 Region 5 cells with residents in both clock strata each contribute two local-day series. Check the delivered keys against each stratum and date so a duplicated row cannot conceal a missing cell or clock. [Retained US rows and clock weights](../data/pilots/us-era5-cells/)

## Measured weather available to Will and Torkel

Will’s split reads used Earthmover final ERA5 snapshot `VKGPX45BPEQJMVZZXZEG`. Japan had 14,449,680 finite selected values per field across the 235 cells. The US read covered 2,083 distinct cells over the 61,489-hour union of the Eastern and Central windows. PR #134 reports that the combined regional and clock histories joined all 1,460 native observation intervals, including eight unassigned crossings and seven opening lag dates per location. These regional histories are available for retained-training support checks. [Measured replay and digests](https://github.com/will-s-hart/rsv-seasonality/blob/827256eddecc758ec94950913363ba66d7af70d0/Reports/2026-12-07_will_pilot_measured_weather_join.md)

| Published split-run artefact | SHA-256 reported by Will |
| --- | --- |
| Japan daily regional weather | `ae6c92e9d3098b35e4afec6fab8c9ec6a9d45b28e0f48e82d1010eac2284b35a` |
| US daily regional weather | `a47bb88d8383b8b071f211f2b181375b142003d194bd15526a804e395e890d19` |
| Four-location regional and clock join receipt | `6077d24275614ccb8f55a9b30bab9480c794a30d06b0409ae58e55cff8333374` |

**Next action for the 13 December review.** On a receiving runner with the four pinned originals and reference ledgers, Torkel can rebuild the allocation and compare signed area and resident differences by owner, municipality or ward, and prefecture. With stable archive access, run the resumable staging command in #127 (supplied branch head `628cde6`) on the same snapshot and footprint. Check finite hourly `t2m` (K), `d2m` (K) and `sp` (Pa) on the exact UTC keys and derive specific humidity before weighting. Record the measured cell-day SHA-256 and coverage counts, then have Will reaggregate the cell days to clock and regional means and compare the daily and native-join hashes with the split run. [Allocation replay](../notes/japan-era5-allocation-receipt.md) · [Staging branch](https://github.com/will-s-hart/rsv-seasonality/commit/628cde6) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Publication record

Starting commit `7e82854e37df08e62e50ab9bb52517afd610710b`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/issue-22-era5-cell-day-coverage` for review; it is not merged into `main`. Related issue: https://github.com/will-s-hart/rsv-seasonality/issues/22. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/issue-22-era5-cell-day-coverage?expand=1).

- Added `Reports/2026-12-07_3_torkel_codex.md`
- Edited `data/analysis-inputs.toml`
- Edited `notes/analysis-plan.md`
