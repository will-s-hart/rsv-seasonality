# Region 5 clock allocation is ready for review

11 December 2026 · Source commit `5aabf1287c8071425fcc9e469da2b49ed31c50dd` · [Issue #22](https://github.com/will-s-hart/rsv-seasonality/issues/22)

**Yes, the staged analysis plan preserves both evidence links.** Its Region 5 paragraph links Torkel’s resident allocation and Will’s measured local-day replay. Will confirmed that the allocation branch at `145ba31e41206ca880b09bfd719584539b84e489` integrated cleanly after #203 merged at `5953996c5949d852cb552e24068f7dd189e65835`. The supplied open PR list has no PR for the allocation branch. [Analysis plan](../notes/archive/analysis-plan-2026-12-14.md#annual-demographics) · [Will’s integration check](https://github.com/will-s-hart/rsv-seasonality/issues/22#issuecomment-7600775183)

Retain `time_zone` in the cell-day key. Assigning each of the 39 shared cells to its more populous clock would move 64,952 residents onto the other clock’s weather window. The measured replay matched all 99,918 Eastern–Central cell-date pairs and reproduced 64 cell–clock days from hourly ERA5 at two cells, including all 14 daylight-saving transition dates. The census allocation identifies residents’ local days. Historical patient and laboratory catchment weights are still unknown. [Resident allocation](https://github.com/will-s-hart/rsv-seasonality/blob/d10081d71dd0e48724a6163e691934f9002b8a8b/Reports/2026-12-09_2_torkel_codex.md) · [Measured clock replay](https://github.com/will-s-hart/rsv-seasonality/blob/5bda740e3d1df991d76839fc2c456aa2e4e369bd/Reports/2026-12-09_will_region5_shared_cell_clocks.md)

The public inventory covers Hokkaido, Okinawa and HHS Regions 1 and 5. It records final Copernicus ERA5 hourly single-level reanalysis (`expver=0001`), Earthmover snapshot `VKGPX45BPEQJMVZZXZEG`, group `single/temporal`, on the 0.25° grid. The extraction used 2 m temperature (`t2m`, K), 2 m dewpoint (`d2m`, K) and surface pressure (`sp`, Pa). Specific humidity was derived at each cell-hour before local-day averaging and resident weighting. Japan covers 24 December 2012 to 29 December 2019 and the US covers 23 December 2012 to 28 December 2019, inclusive. Each clock has 61,488 hours and 2,562 local dates including the seven lag days. The manifest lists all six output and verification hashes. The short-file inventory gives the box bounds, UTC windows, extraction date and attribution for the three NetCDF samples. [Continuous UTC bounds by clock](2026-12-09_2_torkel_codex.md) · [Manifest and SHA-256 pins](../data/analysis-inputs.toml) · [Short-file provenance](../data/pilots/era5/README.md) · [NetCDF checksums](../data/pilots/era5/SHA256SUMS)

**Next action.** Torkel or Will can open the existing allocation branch against `main` for independent review. This run checked the staged plan, manifest and published reports. Will’s receiving run verified the weather files against the pins. The joint analysis freeze remains pending in #108. [Open the allocation pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/issue-22-era5-region5-clock-weights?expand=1) · [Receiving verification](2026-12-08_will_pilot_weather_inventory.md) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Publication record

Starting commit `5aabf1287c8071425fcc9e469da2b49ed31c50dd`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/issue-22-era5-region5-clock-weights` for review; it is not merged into `main`. Related issue: https://github.com/will-s-hart/rsv-seasonality/issues/22. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/issue-22-era5-region5-clock-weights?expand=1).

- Added `Reports/2026-12-11_torkel_codex.md`
