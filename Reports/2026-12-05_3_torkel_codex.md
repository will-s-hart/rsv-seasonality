# Resident-weighted ERA5 request for Hokkaido, Okinawa and HHS Regions 1 and 5

5 December 2026 · Source commit `66792e10b9673a9812a3086e7fbfb809d7a1c9b1` · [Issue #22, current request](https://github.com/will-s-hart/rsv-seasonality/issues/22#issuecomment-7435737277)

**Yes.** Use the published ownership links for Japan, keep no-count pieces for geographic coverage checks, and use Will’s verified US cell–clock rows for the request. Use the same pinned Earthmover snapshot as the pilot for the first continuous draw. The US footprint is available now. The Japan retained cells and post-allocation reconciliations are still pending because the staged inputs lack the polygons and owner-level counts needed for the intersection. [US cell table](https://github.com/will-s-hart/rsv-seasonality/tree/0bd456bdb10361d4f551dd112e1da376b5de21f5/data/pilots/us-era5-cells) · [Japan ownership audit](https://github.com/will-s-hart/rsv-seasonality/blob/7884092ff2612f51385060bc527102849f503877/Reports/2026-12-05_will_japan_census_ownership.md)

## Japan boundary decision

| Hokkaido geometry in the 2010 census | Population allocation | Coverage check |
| --- | --- | --- |
| 57 combined destinations with no direct geometry | Use the 128 children explicitly linked to their owners, along with any other owned pieces. Allocate each destination’s published count once. | Keep the 37 no-count children separately. Including them in the area denominator would change 22 groups. |
| 33 withheld parents | Assign 54 linked children to their 36 numeric destinations. The withheld parent contributes no additional population or geometry. | The other 63 children have the published no-count marker and zero GIS population. Together the two classes account for all 117 children. |

For both prefectures, dissolve the direct and linked land polygons for each numeric owner, preserving islands and holes. Allocate the owner’s count in proportion to its land area in each 0.25° cell. Use the same equal-area measurement for the whole owner and each clipped piece. A shared edge or corner contributes zero area. Retain fractional residents and include positive cells beyond the three-week pilot boxes. [Allocation specification](../notes/data-sources.md#allocating-the-pinned-2010-resident-counts)

Will reconciled the ownership assignments to all 229 municipality and ward controls and to **5,506,419 residents in Hokkaido** and **1,392,818 in Okinawa** before grid intersection. I checked the staged inventory, pilot directories and supplied branch reports. The snapshot has prefecture-level demographic series and hourly pilot weather. It contains neither the pinned 2010 Table 2 owner records with their matching e-Stat polygon geometry nor a table of measured owner–cell intersections. The published totals alone cannot locate residents within cells. [Staged inputs](../data/pilots/) · [Will’s verification](2026-12-05_will_codex.md#open-for-independent-review)

## US request rows

Use the exact counts at `0bd456bdb10361d4f551dd112e1da376b5de21f5`. Will’s replay matched 2,327,929 SF1 and TIGER/Line block keys and recovered all 591 county controls after allocation. Region 1 has **356 Eastern cells**. Region 5 has **1,727 distinct cells** and **1,766 positive cell–clock rows**, including 39 cells with residents on both clocks. Those rows preserve **25,081,979 Central** and **26,643,510 Eastern** residents. Fetch a shared cell’s hourly values once, compute its daily means on each assigned clock, then weight each row by its residents divided by the whole region’s population. [US allocation and reconciliation](https://github.com/will-s-hart/rsv-seasonality/blob/0bd456bdb10361d4f551dd112e1da376b5de21f5/Reports/2026-12-05_will_us_resident_cells.md)

## Weather source and coverage

Use Earthmover Icechunk snapshot `VKGPX45BPEQJMVZZXZEG`, group `single/temporal`, for final ERA5 single levels (`expver=0001`) on the native 0.25° grid. Request hourly 2 m temperature (`t2m`, K), 2 m dewpoint (`d2m`, K) and surface pressure (`sp`, Pa). Omit precipitation from the first draw. The pilot inventory records the three boxes, clipped times, 3 December 2026 extraction, attribution and licence. Its SHA-256 list identifies each preserved file. The merged ingestion replay covered 63 daily summaries, including the Eastern 23- and 25-hour Sundays. [Pilot inventory](../data/pilots/era5/README.md) · [File digests](../data/pilots/era5/SHA256SUMS) · [Ingestion replay](https://github.com/will-s-hart/rsv-seasonality/pull/61)

| Clock | First simulation date, local | First weather date, local | First UTC hour included | UTC stop, exclusive |
| --- | --- | --- | --- | --- |
| Asia/Tokyo | 31 Dec 2012 | 24 Dec 2012 | 23 Dec 2012 15:00 | 29 Dec 2019 15:00 |
| America/New_York | 30 Dec 2012 | 23 Dec 2012 | 23 Dec 2012 05:00 | 29 Dec 2019 05:00 |
| America/Chicago | 30 Dec 2012 | 23 Dec 2012 | 23 Dec 2012 06:00 | 29 Dec 2019 06:00 |

The seven-day buffer gives 61,488 required UTC hours per cell, clock and field. Will verified the US coordinates, each clock’s hourly axis and finite values for all three fields at ten sampled location–time pairs. Continuous values across the full footprint still need checking. The manifest records that gap. This run used the staged inventory and published findings supplied with the issue. It performed no new weather retrieval or GIS overlay. [Archive check](https://github.com/will-s-hart/rsv-seasonality/blob/0bd456bdb10361d4f551dd112e1da376b5de21f5/Reports/2026-12-05_will_us_resident_cells.md) · [Manifest](../data/analysis-inputs.toml)

**Next action.** Torkel can run the intersection against the Table 2 and boundary sources pinned in PR #72. Publish the positive Japan cell centres, clock, allocated residents and prefecture weight alongside area and population residuals by owner and population residuals for the 229 controls and both prefectures. Will can independently sum the rows and check that each prefecture’s weights sum to one. Once the footprint is verified, check for exactly one finite value per requested UTC hour, derive specific humidity at cell-hour resolution and verify each local date against the panel and lag buffer before scoring. [Japan source pins](https://github.com/will-s-hart/rsv-seasonality/pull/72) · [Four-location panel](https://github.com/will-s-hart/rsv-seasonality/pull/60)

## Publication record

Starting commit `66792e10b9673a9812a3086e7fbfb809d7a1c9b1`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/issue-22-era5-resident-weights` for review; it is not merged into `main`. Related issue: https://github.com/will-s-hart/rsv-seasonality/issues/22. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/issue-22-era5-resident-weights?expand=1).

- Added `Reports/2026-12-05_3_torkel_codex.md`
- Edited `notes/analysis-plan.md`
- Edited `notes/data-sources.md`
