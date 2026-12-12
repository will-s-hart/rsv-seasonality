# Keep both sources for Region 5’s local-day weather

10 December 2026 · Source commit `d0a63eba1c040a88bb670ecb81bc6a7856329189` · [Issue #22 request](https://github.com/will-s-hart/rsv-seasonality/issues/22#issuecomment-7559947312)

Yes. The analysis plan now links Torkel’s resident allocation at `d10081d` and Will’s measured clock replay at `5bda740` together beside the US block-to-grid reconciliation. Moving the allocation paragraph there leaves the insertion point immediately after the continuous weather inventory available for #203. [Updated plan](../notes/analysis-plan.md) · [Resident allocation](https://github.com/will-s-hart/rsv-seasonality/blob/d10081d71dd0e48724a6163e691934f9002b8a8b/Reports/2026-12-09_2_torkel_codex.md) · [Measured clock replay in #203](https://github.com/will-s-hart/rsv-seasonality/blob/5bda740e3d1df991d76839fc2c456aa2e4e369bd/Reports/2026-12-09_will_region5_shared_cell_clocks.md)

The allocation answers how many residents use each clock. Across the 39 shared cells, 160,308 residents use Central time and 243,498 use Eastern time. Assigning each cell to its more populous clock would give 64,952 residents the other clock’s weather. The replay answers whether the two local-day windows are present in the delivered file. It matched all 99,918 pairs and reproduced 64 cell–clock days from hourly ERA5 at two shared cells, including all 14 clock-change dates. Retain `time_zone` in the cell-day key when forming resident-weighted regional means. Historical patient and laboratory catchment weights remain unknown.

The staged manifest records the four-location Japan and US delivery as `continuous_pilot_verified` and pins six output and verification files for Earthmover snapshot `VKGPX45BPEQJMVZZXZEG`. Torkel can use the pinned regional series for retained-training review. The allocation report gives the ERA5 release, fields, units and UTC bounds for each clock. [Manifest and hashes](../data/analysis-inputs.toml) · [ERA5 coverage](2026-12-09_2_torkel_codex.md) · [Training profiles](https://github.com/will-s-hart/rsv-seasonality/pull/212)

This documentation check used the staged plan, allocation report and manifest. The weather measurements come from the cited replay. The supplied snapshot lists #203 as open, and a Git merge check is pending. Once #203 has an applicable independent review, Will can recheck the allocation topic against the reviewed head and current base and confirm that both citations survive integration. [PR #203](https://github.com/will-s-hart/rsv-seasonality/pull/203)

## Publication record

Starting commit `d0a63eba1c040a88bb670ecb81bc6a7856329189`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/issue-22-era5-region5-clock-weights` for review; it is not merged into `main`. Related issue: https://github.com/will-s-hart/rsv-seasonality/issues/22. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/issue-22-era5-region5-clock-weights?expand=1).

- Added `Reports/2026-12-10_torkel_codex.md`
- Edited `notes/analysis-plan.md`
