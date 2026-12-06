# Japan census inputs for the ERA5 resident weights

6 December 2026 · Source commit `60f249282d64d8b0c0098a03fc37d7ff92c4907a` · [Issue #22 request](https://github.com/will-s-hart/rsv-seasonality/issues/22#issuecomment-7441960447)

**The allocation runner needs all four pinned e-Stat originals staged.** I checked the supplied file inventory for the 2010 Census inputs and for a measured owner–cell intersection table. Neither the originals nor the intersections were present. The runner has filesystem access only, so it sent no HTTP request and observed no provider response for any of the four files. Will’s 5 December replay records HTTP 200 and a matching SHA-256 for each. The public source list identifies the exact releases, URLs and expected hashes. [Source list at the audited commit](https://github.com/will-s-hart/rsv-seasonality/blob/7884092ff2612f51385060bc527102849f503877/data/japan-2010-small-area-sources.csv) · [Will’s source check](2026-12-05_2_will_codex.md)

| Prefecture | 2010 e-Stat file to stage | Used for |
| --- | --- | --- |
| Hokkaido (01) | Census Table 2, town/aza resident counts | Numeric owners, counts and combined-area links |
| Hokkaido (01) | Matching town/aza boundary archive | Polygon pieces for each owner and geographic coverage checks |
| Okinawa (47) | Census Table 2, town/aza resident counts | Numeric owners, counts and combined-area links |
| Okinawa (47) | Matching town/aza boundary archive | Polygon pieces for each owner and geographic coverage checks |

**Japan’s positive cells and post-intersection residuals remain unmeasured.** Will reconciled the published ownership links to 229 municipality and ward controls and to 5,506,419 residents in Hokkaido and 1,392,818 in Okinawa before intersection. Those counts provide independent population controls for the overlay. The three short ERA5 pilot files have a separate inventory covering the release, variables, units, dates and file hashes. The agreed US cell–clock rows are already available. [Ownership audit](https://github.com/will-s-hart/rsv-seasonality/blob/7884092ff2612f51385060bc527102849f503877/Reports/2026-12-05_will_japan_census_ownership.md) · [Pilot inventory](../data/pilots/era5/README.md) · [Pilot hashes](../data/pilots/era5/SHA256SUMS) · [US rows](https://github.com/will-s-hart/rsv-seasonality/tree/0bd456bdb10361d4f551dd112e1da376b5de21f5/data/pilots/us-era5-cells)

**Next action.** Will can stage the four originals and the pinned source list for Torkel’s allocation run. Torkel can then verify the bytes, dissolve each numeric owner’s direct and explicitly linked pieces, and intersect them with the full 0.25° grid, including offshore islands. No-count pieces enter the coverage check only. Publish the positive cell centres, `Asia/Tokyo` clock, fractional residents and prefecture shares. For each owner, municipality or ward, and prefecture, report summed intersected area minus source owner area on the same equal-area basis, and allocated residents minus the census count. Will can check those residuals and that each prefecture’s shares sum to one before the continuous Earthmover draw and local-date checks. [Agreed method and request bounds](../notes/data-sources.md#allocating-the-pinned-2010-resident-counts)

## Publication record

Starting commit `60f249282d64d8b0c0098a03fc37d7ff92c4907a`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/issue-22-japan-era5-allocation-inputs` for review; it is not merged into `main`. Related issue: https://github.com/will-s-hart/rsv-seasonality/issues/22. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/issue-22-japan-era5-allocation-inputs?expand=1).

- Added `Reports/2026-12-06_torkel_codex.md`
- Edited `notes/analysis-plan.md`
