# Receiving check of Japan’s ERA5 resident weights

7 December 2026 · Source commit `e215e108445b18dfa202d23115da84723a35b75f` · [Issue #22 request](https://github.com/will-s-hart/rsv-seasonality/issues/22#issuecomment-7472602022)

**The receiving runner verified the merged 235-cell table and both prefecture weight sums.** The staged CSV matches the published SHA-256 `299c5565be8cf6778e6061d55ccd43028cb0f66428ced701b019a4d7375218eb`. Every prefecture–cell key is unique, every centre lies on the 0.25° grid and every row uses `Asia/Tokyo`. All resident counts and shares are positive. Each share agrees with the cell’s residents divided by its prefecture census count at double precision. [Measured cell table](../data/pilots/japan-era5-reference-cells/positive_cells.csv) · [Published digest](../data/pilots/japan-era5-reference-cells/SHA256SUMS)

| Prefecture | Positive cells | 2010 census residents | Allocated minus census (residents) | Sum of shares minus one | Expected cell-hours |
| --- | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | 202 | 5,506,419 | +2.34067 × 10⁻⁷ | +4.24959 × 10⁻¹⁴ | 12,420,576 |
| Okinawa | 33 | 1,392,818 | −2.21532 × 10⁻⁷ | −1.59103 × 10⁻¹³ | 2,029,104 |

I summed the decimals as written in the received CSV before rounding the signed differences above. Both prefectures pass the reference tolerances of 5 × 10⁻⁷ resident and 10⁻¹² in share. Will’s overlay reconciled 20,693 owners and 229 municipality or ward controls. Will reported a largest absolute owner area residual of 0.001410172 m² and a largest absolute municipal resident residual of 0.0000002262. [Measured overlay report](2026-12-07_will_japan_era5_measured_reference.md)

**The signed owner and municipal residuals still need a receiving replay.** The four e-Stat originals, boundary ownership table, owner–cell intersection ledger and signed group residuals are absent from the supplied stage. The aggregate CSV has no owner keys or areas from which to recover them. A receiving comparison needs the four originals at their published pins and the reference ledgers in the allocation runner’s private input bundle. Torkel can then rebuild the overlay, keep no-count pieces for coverage checks, and compare cell keys, fractional residents, shares and signed area and resident differences at each control. [Census source pins](../data/japan-2010-small-area-sources.csv) · [Allocation replay](../notes/audits/japan-era5-allocation-receipt.md)

**Japan’s continuous weather coverage is still unverified.** The agreed Earthmover final ERA5 snapshot is `VKGPX45BPEQJMVZZXZEG`, group `single/temporal`. The Japan interval starts at 15:00 UTC on 23 December 2012 and ends just before 15:00 UTC on 29 December 2019. Subtracting the endpoints gives 61,488 required hours per cell, covering 2,562 Tokyo dates from 24 December 2012 to 29 December 2019 inclusive. The first seven dates supply the lag for the 31 December model start. Across the 235 cells this requires 14,449,680 distinct cell-hours, each with finite `t2m` (K), `d2m` (K) and `sp` (Pa). The stage holds only the short ERA5 pilots. This filesystem runner has no archive client and sent no network request. The HTTP 503 at archive metadata was observed in Will’s later four-location attempt. [Short-file inventory and provenance](../data/pilots/era5/README.md) · [Continuous request bounds](../notes/data-sources.md#proposed-first-extraction-for-the-retrospective-panel) · [Will’s staging report](https://github.com/will-s-hart/rsv-seasonality/blob/afddff67f86d79c295324fd22220e2ccedde5db7/Reports/2026-12-07_will_first_panel_weather.md)

**Next action for #108.** On the pinned snapshot, Torkel can use the staging command in PR #127 to check the exact UTC sequence and all three fields at every retained Japan cell, derive specific humidity at each cell-hour before weighting, and deliver the measured daily CSV and output digests. The first draw omits precipitation. Will’s completed US read cleared the earlier pressure segment and covered 2,083 cells over 61,489 hours in the union of the two clock windows. It yielded 5,124 regional days and 7,686 clock-days, preserving Region 5 Eastern and Central separately. With the Japan values in hand, Will can replay the native-date join on the delivered four-location file against all 1,460 weekly intervals, retaining the eight crossings and seven lag dates per location. The measured four-location join remains open for the 13 December review. [Staging PR #127](https://github.com/will-s-hart/rsv-seasonality/pull/127) · [Release check #108](https://github.com/will-s-hart/rsv-seasonality/issues/108#issuecomment-7472600333)

## Publication record

Starting commit `e215e108445b18dfa202d23115da84723a35b75f`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/issue-22-japan-era5-weight-verification` for review; it is not merged into `main`. Related issue: https://github.com/will-s-hart/rsv-seasonality/issues/22. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/issue-22-japan-era5-weight-verification?expand=1).

- Added `Reports/2026-12-07_torkel_codex.md`
- Edited `notes/analysis-plan.md`
