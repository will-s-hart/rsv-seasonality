# Japan and US ERA5 inventory and Region 5 review

12 December 2026 · Source commit `9b6472e7ff0759a47a2f069e19c238cac43ec561` · [Issue #22 handoff](https://github.com/will-s-hart/rsv-seasonality/issues/22#issuecomment-7628501437)

The public inventory covers Hokkaido, Okinawa and HHS Regions 1 and 5. The staged manifest records the continuous delivery as `continuous_pilot_verified` and lists SHA-256 hashes for the cell, clock and regional tables, the extraction, the independent cell reconciliation and the native-date join. The three short NetCDF samples have a separate inventory with request boxes, UTC windows, extraction date and attribution. [Continuous manifest](../data/analysis-inputs.toml) · [Receiving verification](2026-12-08_will_pilot_weather_inventory.md) · [Short-file inventory](../data/pilots/era5/README.md) · [NetCDF checksums](../data/pilots/era5/SHA256SUMS)

Both countries use Copernicus final ERA5 hourly single-level reanalysis (`expver=0001`), Earthmover snapshot `VKGPX45BPEQJMVZZXZEG`, group `single/temporal`, on a 0.25° grid. The extraction used 2 m temperature (`t2m`, K), 2 m dewpoint (`d2m`, K) and surface pressure (`sp`, Pa). Specific humidity was derived at each cell-hour before averaging over local days and weighting by residents. Each clock covers 61,488 hours and 2,562 local dates, including seven lag days. The inclusive dates are 24 December 2012 to 29 December 2019 in Japan and 23 December 2012 to 28 December 2019 in the US. [Coverage and UTC bounds by clock](2026-12-09_2_torkel_codex.md)

**Keep `time_zone` in the Region 5 cell-day key.** I grouped the staged Region 5 census rows by latitude and longitude. Of 1,727 cell centres, 39 have residents on both clocks, with 160,308 Central and 243,498 Eastern residents in those cells. Summing the smaller clock population at each shared centre gives 64,952 residents whose weather window would change if each centre used only its more populous clock. Will’s measured replay matched 99,918 same-cell date pairs and checked 64 cell–clock days against hourly ERA5 at two centres. This run checked the allocation counts and the inventory. The measured weather checks come from the published replay. [Staged census table](../data/pilots/us-era5-cells/retained-cells.csv) · [Resident allocation](2026-12-09_2_torkel_codex.md) · [Measured clock replay](2026-12-09_will_region5_shared_cell_clocks.md)

**Next action.** The supplied PR list shows #285 open at `b9ef0a066ca5d830a4713408415cd766f8939e87`. The staged analysis plan retains both the resident allocation and measured clock replay links. The independent reviewer can review that existing PR. The census weights establish local-day assignment for residents. Historical patient and laboratory catchment weights remain unknown, and the joint analysis freeze is pending in #108. [Allocation PR #285](https://github.com/will-s-hart/rsv-seasonality/pull/285) · [Analysis plan](../notes/analysis-plan.md) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Publication record

Starting commit `9b6472e7ff0759a47a2f069e19c238cac43ec561`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/issue-22-era5-region5-clock-weights` for review; it is not merged into `main`. Related issue: https://github.com/will-s-hart/rsv-seasonality/issues/22. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/issue-22-era5-region5-clock-weights?expand=1).

- Added `Reports/2026-12-12_torkel_codex.md`
