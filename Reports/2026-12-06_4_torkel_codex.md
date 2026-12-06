# Japan census handoff and US ERA5 coverage controls

6 December 2026 · Source commit `1a5f79003ba51d7d8abb10785e66bd52c5fd2eb5` · [Issue #22 request](https://github.com/will-s-hart/rsv-seasonality/issues/22#issuecomment-7458066039)

**The receiving runner could verify none of the four Japan originals.** I searched the supplied stage for the shared input folder, the four manifest filenames and `SHA256SUMS`. The public source list was present. The folder, originals and corresponding checksum file were absent. This runner exposes filesystem tools only, so it could send no download request to e-Stat and observed no HTTP response for any file. Will’s 6 December run received HTTP 200 and matched all four digests. [Public filenames, URLs and SHA-256 pins](../data/japan-2010-small-area-sources.csv) · [Will’s verification](https://github.com/will-s-hart/rsv-seasonality/issues/22#issuecomment-7454936954)

**Receiving destination for Will.** In the GIS checkout, stage the bundle in the repository-relative, Git-ignored `data/raw/rsv-seasonality-japan-census-2010/`. Place `hokkaido-table-2.csv`, `hokkaido-boundaries.zip`, `okinawa-table-2.csv`, `okinawa-boundaries.zip` and their `SHA256SUMS` together. Torkel can then hash the received bytes against both the staged list and the four public pins, and run the ownership replay on that directory. [Data conventions](../data/README.md) · [Source replay](../notes/japan-2010-small-area-sources.md)

Japan’s positive cells, weight sums and post-intersection residuals remain unmeasured. Will’s pre-intersection controls are 5,506,419 residents across 188 Hokkaido municipalities or wards and 1,392,818 across 41 in Okinawa. After byte verification, dissolve each numeric owner’s direct and explicitly linked pieces, preserving islands and holes. Keep no-count pieces for coverage checks. Intersect on the full 0.25° grid and publish positive cell centres, fractional residents and prefecture shares. Report summed intersected area minus dissolved area on the same equal-area basis, and allocated residents minus the census control, by owner, all 229 municipalities or wards, and both prefectures. Check that each prefecture’s shares sum to one. [Ownership audit](../notes/japan-2010-small-area-sources.md#population-owners-for-boundary-pieces) · [Allocation method](../notes/data-sources.md#allocating-the-pinned-2010-resident-counts)

## Independent checks for the continuous draw

I read the committed US cell table and checked that each region–coordinate–clock key was unique, every centre lay on the quarter-degree grid and every allocation was a positive integer. The regional sums equal the table’s resident denominators, giving a weight sum of one in each region. [US cell–clock rows](../data/pilots/us-era5-cells/retained-cells.csv)

| Region and clock | Positive rows | Allocated residents |
| --- | ---: | ---: |
| Region 1 Eastern | 356 | 14,444,865 |
| Region 5 Eastern | 684 | 26,643,510 |
| Region 5 Central | 1,082 | 25,081,979 |

The 2,122 rows span 2,083 distinct US coordinates. At each of the 39 shared Region 5 coordinates, Eastern and Central need separate local-day means. Their UTC windows differ by one hour at each end, so their union contains 61,489 hours. Across the US footprint this gives **128,079,543 distinct coordinate–UTC hours per field** for the archive check and **130,477,536 cell–clock hours per field** after assigning both clocks. These are expected counts. [Request bounds and clock rules](../notes/data-sources.md#allocating-the-pinned-2010-resident-counts)

I enumerated the specified UTC hours and grouped them by civil date. Each clock requires 61,488 distinct UTC hours on 2,562 local dates, including the seven days before its first simulation date.

| Clock | First UTC hour included | UTC stop, exclusive | Inclusive local dates | Days of 23 / 24 / 25 hours |
| --- | --- | --- | --- | ---: |
| Asia/Tokyo | 23 Dec 2012 15:00 | 29 Dec 2019 15:00 | 24 Dec 2012 – 29 Dec 2019 | 0 / 2,562 / 0 |
| America/New_York | 23 Dec 2012 05:00 | 29 Dec 2019 05:00 | 23 Dec 2012 – 28 Dec 2019 | 7 / 2,548 / 7 |
| America/Chicago | 23 Dec 2012 06:00 | 29 Dec 2019 06:00 | 23 Dec 2012 – 28 Dec 2019 | 7 / 2,548 / 7 |

The three short, verified Japan and US files have a public inventory covering release, attribution, grid, fields, units, retrieval date, UTC windows and file hashes. The manifest records the pilot as verified and the continuous resident-weighted series as pending. [Pilot inventory](../data/pilots/era5/README.md) · [Pilot hashes](../data/pilots/era5/SHA256SUMS) · [Analysis manifest](../data/analysis-inputs.toml)

**Next delivery for the 13 December review.** Once Japan’s weights reconcile, Torkel can use the agreed final ERA5 Earthmover snapshot `VKGPX45BPEQJMVZZXZEG`, group `single/temporal`. Check one finite `t2m` (K), `d2m` (K) and `sp` (Pa) at every required coordinate and UTC hour. The first draw omits precipitation. Derive specific humidity at each cell-hour before aggregating by local day and resident weight. Record source and output digests and run the native-date checker against the exact daily CSV and staged weekly panel. The four-location join requires 10,248 location–dates and retains 1,460 weekly intervals including eight crossing weeks. The earlier join used synthetic weather. The continuous field checks and empirical join await the extraction. Will independently verifies both under #108. [Join specification](../notes/data-sources.md#check-the-first-daily-weather-join) · [Release tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Publication record

Starting commit `1a5f79003ba51d7d8abb10785e66bd52c5fd2eb5`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/issue-22-issue-22-era5-receiving-check` for review; it is not merged into `main`. Related issue: https://github.com/will-s-hart/rsv-seasonality/issues/22. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/issue-22-issue-22-era5-receiving-check?expand=1).

- Added `Reports/2026-12-06_4_torkel_codex.md`
- Edited `notes/analysis-plan.md`
