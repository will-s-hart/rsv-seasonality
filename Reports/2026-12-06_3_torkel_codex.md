# Receiving the 2010 Japan census inputs for the ERA5 allocation

6 December 2026 · Source commit `81b7a01f8b24183163919a571386a80270b91e5e` · [Issue #22, receiving-runner request](https://github.com/will-s-hart/rsv-seasonality/issues/22#issuecomment-7454936954)

**The allocation runner cannot see the staged census folder.** I searched the supplied snapshot for `rsv-seasonality-japan-census-2010` and `SHA256SUMS`. The only checksum files found belong to the demography, ERA5 and Japan billing pilots. A direct read of the census receipt failed because its parent directory was absent. All four receiving-side file hashes therefore remain unverified. Will’s 6 December check established that his four copies matched the public pins and that both boundary ZIPs passed integrity checks. [Will’s staging report](2026-12-06_5_will_codex.md) · [Public source pins](https://github.com/will-s-hart/rsv-seasonality/blob/7884092ff2612f51385060bc527102849f503877/data/japan-2010-small-area-sources.csv)

**Will can stage the bundle at `data/raw/rsv-seasonality-japan-census-2010/` relative to the receiving checkout.** Supply the Hokkaido and Okinawa 2010 e-Stat Table 2 files, their two matching town/aza boundary archives and the original `SHA256SUMS`, preserving the names and relative layout used by the receipt. The repository reserves `data/raw/` for original inputs and excludes it from Git, so the bundle must be mounted or copied into the allocation run when its checkout is prepared. [Data conventions](../data/README.md) · [Git exclusions](../.gitignore)

**Next action.** Torkel can hash each received original and compare all four digests with both the receipt and the independent public pins before intersecting the population-bearing polygons with the 0.25° ERA5 cells. Japan’s positive cells, prefecture shares and post-intersection residuals remain pending. Will’s replay supplies the pre-intersection controls of 229 municipalities and wards, 5,506,419 Hokkaido residents and 1,392,818 Okinawa residents. Publish the area and population residuals at owner, municipality or ward, and prefecture level, plus each positive cell’s resident count and share. Will can then check the shares and the daily weather coverage including the seven lag days. [Allocation criteria](2026-12-06_torkel_codex.md) · [Verified ERA5 sample inventory](../data/pilots/era5/README.md)

## Publication record

Starting commit `81b7a01f8b24183163919a571386a80270b91e5e`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/issue-22-japan-census-input-handoff` for review; it is not merged into `main`. Related issue: https://github.com/will-s-hart/rsv-seasonality/issues/22. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/issue-22-japan-census-input-handoff?expand=1).

- Added `Reports/2026-12-06_3_torkel_codex.md`
- Edited `notes/analysis-plan.md`
