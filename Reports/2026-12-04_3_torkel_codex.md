# Census inputs for the Japan–US ERA5 extraction

4 December 2026 · Source commit `ac1e179ee9fdf4f843c1c9c847d2a49337999753` · [Issue #22](https://github.com/will-s-hart/rsv-seasonality/issues/22)

**The first continuous extraction can omit precipitation. Its UTC bounds are specified, but the inhabited cells have yet to be established.** The latest request was to pin the 2010 SF1 and TIGER/Line inputs for all 12 US states and reconcile residents before and after assigning blocks to ERA5 cells. The staged manifest records a verified three-box weather pilot. The snapshot contains neither the US block inputs nor a cell allocation, and this run had no provider retrieval tool. [Manifest](../data/analysis-inputs.toml) · [Extraction specification](../notes/data-sources.md#proposed-first-extraction-for-the-retrospective-panel)

## Population pins and reconciliation

Will reconciled 591 county GEOIDs and all 12 state totals in PR #64. For Indiana he also matched the SF1 geographic header population to segment 01 for all 267,071 blocks and recovered all 92 county totals. His published SHA-256 pins below identify the **extracted members**. The Indiana TIGER/Line header response establishes reachability only. [County crosswalk and controls](https://github.com/will-s-hart/rsv-seasonality/tree/e2ebb59ec6209891f2120d4705a1163d24e5ef92/data/pilots/us-clock-controls) · [Will’s member digests](2026-12-04_will_codex.md#runner-access) · [Indiana replay](https://github.com/will-s-hart/rsv-seasonality/issues/22#issuecomment-7407174662)

| Indiana 2010 Census SF1 member | SHA-256 reported by Will |
| --- | --- |
| `ingeo2010.sf1` | `8e459c2ef3a282defa9722a4bbfccdb7c562d67165c974249cfe0a35fdb330ee` |
| `in000012010.sf1` | `8c23d0988dbc26f00bb4163f8b43aca49d9ba24d0b832d3310d675c3ae610b5e` |

| Region 5 control | Central | Eastern | Total |
| --- | ---: | ---: | ---: |
| Counties | 277 | 247 | 524 |
| 2010 residents | 25,081,979 | 26,643,510 | 51,725,489 |
| Indiana residents included above | 1,181,995 | 5,301,807 | 6,483,802 |

The clock totals imply 48.4906% Central and 51.5094% Eastern. They fix the regional shares once each stratum's resident-weighted local-day mean is available. Many spatial allocations satisfy the same totals. Region 1's remaining 67 counties all use Eastern time. [Clock controls](https://github.com/will-s-hart/rsv-seasonality/pull/64)

**Missing inputs.** SF1 geographic header and segment 01 member pins are outstanding for CT, ME, MA, NH, RI and VT in Region 1 and IL, MI, MN, OH and WI in Region 5. Archive-level SHA-256 pins are outstanding for the SF1 and 2010 TIGER/Line tabulation-block ZIPs for all twelve states, including Indiana. Hokkaido and Okinawa also need pinned 2010 census town/aza resident tables and matching e-Stat boundaries, including combined reporting areas and inhabited islands. The committed population series provide no within-location allocation. [US and Japan source choices](../notes/data-sources.md#proposed-first-extraction-for-the-retrospective-panel) · [Committed demography](../data/pilots/demography/README.md)

## Weather coverage

The three supplied NetCDF files cover the opening, spring and autumn sample weeks. The inventory gives the request boxes, UTC windows, units, release, retrieval date and attribution. Will reproduced all 63 daily summaries, including Region 1's 23- and 25-hour Sundays. The samples can be used as supplied. [ERA5 inventory](../data/pilots/era5/README.md) · [File SHA-256 pins](../data/pilots/era5/SHA256SUMS) · [Independent replay](https://github.com/will-s-hart/rsv-seasonality/issues/22#issuecomment-7406867611)

Use hourly `t2m` and `d2m` (K) and `sp` (Pa) on the 0.25° grid to derive temperature and specific humidity. For the integration pilot the first simulation days are 31 December 2012 in Japan and 30 December 2012 in the US, with at most seven preceding local days of weather. Each interval below requires 61,488 distinct UTC hours per field and retained cell. A single Region 5 request spans their 61,489-hour union and must be clipped for each clock before local-day averaging. These are requested bounds. Continuous coverage and provider authorisation remain unverified. [Panel and lag agreement](https://github.com/will-s-hart/rsv-seasonality/issues/22#issuecomment-7406867611)

| Clock | First UTC hour included | UTC stop, exclusive |
| --- | --- | --- |
| Japan | 23 Dec 2012 15:00 | 29 Dec 2019 15:00 |
| Eastern | 23 Dec 2012 05:00 | 29 Dec 2019 05:00 |
| Central | 23 Dec 2012 06:00 | 29 Dec 2019 06:00 |

**Next action.** Torkel can retrieve the public state archives, hash the original bytes and repeat Indiana’s SF1 check for each state. Join SF1 residents to TIGER internal points one-to-one by 15-digit block GEOID. Carry the five-digit county GEOID through allocation to the 0.25° grid, then sum back to each county and require zero difference from its control. Sum the same rows by region, cell and county-assigned clock, retaining every positive-resident pair, including both clocks where they share a cell. Verify the table totals against PR #64 and publish the aggregate cell coordinates, clocks and resident counts before requesting weather. For Japan, reconcile land-area allocations to each prefecture's census total. Will can then check the daily rows against the panel and lag dates. An earlier simulation start would require extending the opening bounds. [Allocation specification](../notes/data-sources.md#proposed-first-extraction-for-the-retrospective-panel) · [Four-location panel](https://github.com/will-s-hart/rsv-seasonality/pull/60)

## Publication record

Starting commit `ac1e179ee9fdf4f843c1c9c847d2a49337999753`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/issue-22-era5-pilot-ingestion` for review; it is not merged into `main`. Related issue: https://github.com/will-s-hart/rsv-seasonality/issues/22. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/issue-22-era5-pilot-ingestion?expand=1).

- Added `Reports/2026-12-04_3_torkel_codex.md`
- Edited `notes/analysis-plan.md`
- Edited `notes/data-sources.md`
