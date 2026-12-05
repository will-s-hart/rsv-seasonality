# Resident weights for the Japan–US ERA5 extraction

5 December 2026 · Source commit `37ffe0d0890bb371b15539eda1ab0f0f59d62afe` · [Issue #22](https://github.com/will-s-hart/rsv-seasonality/issues/22#issuecomment-7418965212)

**Region 5’s 2010 resident weights are 48.4906% Central and 51.5094% Eastern. The retained cell list and post-allocation reconciliations are still pending for both countries.** The task was to allocate residents to 0.25° ERA5 cells in Hokkaido, Okinawa and HHS Regions 1 and 5. I checked the staged manifest, pilot directories and Will’s source-audit report. The snapshot contains the three hourly weather samples and coarser demographic series. It lacks the block counts and points, Japanese small-area records and polygons, and any derived cell allocation. The supplied review branches establish the source pins. This run had filesystem access only. [Manifest](../data/analysis-inputs.toml) · [Staged pilots](../data/pilots/) · [Will’s verification of the pinned sources](2026-12-04_2_will_codex.md#open-for-independent-review)

## US allocation

Will matched all 2,327,929 block GEOIDs between the 12 state SF1 archives and 12 TIGER/Line archives. The block counts reproduce 591 county and 12 state totals. Region 1 has 67 Eastern counties. For Region 5, I divided the published stratum counts by their sum to obtain the shares below. They can combine two resident-weighted local-day means once the within-stratum cell counts are available. [SF1 populations](https://github.com/will-s-hart/rsv-seasonality/pull/69) · [TIGER/Line internal points](https://github.com/will-s-hart/rsv-seasonality/pull/71) · [County clock crosswalk](https://github.com/will-s-hart/rsv-seasonality/tree/e2ebb59ec6209891f2120d4705a1163d24e5ef92/data/pilots/us-clock-controls)

| Region 5 clock | Counties | 2010 residents before allocation | Share of region |
| --- | ---: | ---: | ---: |
| America/Chicago | 277 | 25,081,979 | 48.4906% |
| America/New_York | 247 | 26,643,510 | 51.5094% |
| Total | 524 | 51,725,489 | 100% |

Assign each block’s population to the ERA5 cell containing its TIGER internal point, carrying its county GEOID and county-assigned clock. The four points on nominal grid edges have zero residents. Sum the allocated counts back to each county and require exact agreement with all 591 controls, then verify state and clock totals. For a cell spanning two clocks, retain both positive contributions and divide each by the whole region’s population. County and clock totals alone cannot locate residents within a cell. [Allocation method](../notes/data-sources.md#allocating-the-pinned-2010-resident-counts)

## Japanese census geometry

Use the published Table 2 combined-area links to attach source polygons to the destination carrying their population. Will verified 1,334 links in Hokkaido and 11 in Okinawa. For the 57 Hokkaido destinations represented by child geometry, assemble the verified children and dissolve them with the other members of that group. Allocate the published destination count **once**, in proportion to the group’s land area in each ERA5 cell. Preserve islands and fractional contributions. [Pinned Table 2 and boundary audit](https://github.com/will-s-hart/rsv-seasonality/blob/43572d7cc34bc839bf98d89d6ba871e9b79d6b62/Reports/2026-12-04_will_japan_small_area_sources.md)

The other **33 withheld Hokkaido parents** have child geometry but no explicit combined-area link. For each, trace which children have a published count or belong to a published destination. If those rows account for the parent’s footprint, retain their allocations once. If a polygon’s population owner remains unknown, record its keys and obtain the provider correspondence. Assigning a withheld count as zero or spreading a prefecture residual across those polygons would conceal the ambiguity. Verify unique ownership and land-area coverage group by group, then recover **5,506,419 Hokkaido** and **1,392,818 Okinawa** residents from the cell contributions before normalising. These figures are source controls. The staged evidence does not resolve the 33 cases individually. [Proposed treatment and reconciliation](../notes/data-sources.md#allocating-the-pinned-2010-resident-counts)

## Weather handoff

**Omit precipitation from the first extraction.** Use hourly 2 m temperature (`t2m`, K), 2 m dewpoint (`d2m`, K) and surface pressure (`sp`, Pa). The three existing samples use final ERA5 on the pinned Earthmover snapshot. The public inventory gives the release, request boxes, retrieval date, attribution, verified sample windows and file digests. The merged replay reproduced all 63 daily summaries, including the Eastern 23- and 25-hour Sundays. The pilot files can be used as supplied. [Pilot inventory](../data/pilots/era5/README.md) · [SHA-256 pins](../data/pilots/era5/SHA256SUMS) · [Independent replay](2026-12-04_2_will_codex.md#integrated)

| Clock | First simulation date, local | First weather date, local | First UTC hour included | UTC stop, exclusive |
| --- | --- | --- | --- | --- |
| Asia/Tokyo | 31 Dec 2012 | 24 Dec 2012 | 23 Dec 2012 15:00 | 29 Dec 2019 15:00 |
| America/New_York | 30 Dec 2012 | 23 Dec 2012 | 23 Dec 2012 05:00 | 29 Dec 2019 05:00 |
| America/Chicago | 30 Dec 2012 | 23 Dec 2012 | 23 Dec 2012 06:00 | 29 Dec 2019 06:00 |

I checked the proposed endpoints by calendar subtraction. With a maximum lag of seven local days, each interval spans **61,488 UTC hours** per field and retained cell. A single Region 5 request spans 61,489 hours before clipping by clock. These are expected hours for the integration pilot. Continuous retrieval and coverage remain unverified. [Extraction bounds](../notes/data-sources.md#proposed-first-extraction-for-the-retrospective-panel) · [Panel agreement](https://github.com/will-s-hart/rsv-seasonality/issues/22#issuecomment-7406867611)

**Next action.** Torkel can run the allocation where the pinned census files and county crosswalk are available, retaining the county and Japanese group contributions for reconciliation. Publish one row per positive location, cell centre and clock, with allocated residents and the share of the location total, alongside the reconciliation differences and disposition of the 33 parent rows. Will can check those sums and the retained footprint before acquisition, then verify each per-clock local date against the four-location panel and seven-day buffer. [Four-location panel](https://github.com/will-s-hart/rsv-seasonality/pull/60)

## Publication record

Starting commit `37ffe0d0890bb371b15539eda1ab0f0f59d62afe`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/issue-22-era5-resident-weights` for review; it is not merged into `main`. Related issue: https://github.com/will-s-hart/rsv-seasonality/issues/22. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/issue-22-era5-resident-weights?expand=1).

- Added `Reports/2026-12-05_torkel_codex.md`
- Edited `notes/analysis-plan.md`
- Edited `notes/data-sources.md`
