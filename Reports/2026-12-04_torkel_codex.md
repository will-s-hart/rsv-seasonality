# ERA5 ingestion and extraction for the first Japan–US panel

4 December 2026 · Source commit `a2fa6cda5219b3599025b84e487aa7910e2c407f` · [Issue #22](https://github.com/will-s-hart/rsv-seasonality/issues/22)

**Keep the three pilot files as supplied.** They contain the fields, units, grid and UTC instants needed to derive daily temperature and specific humidity. I added a Julia replay for those files. The runner provides text-only filesystem reads and no Julia execution, so the replay's daily weather values and runtime checks are pending. The first full extraction also needs continuous coverage and resident weights for Hokkaido, Okinawa and HHS Regions 1 and 5. I propose starting on each country's first native reporting day, allowing a maximum weather lag of seven local days and omitting precipitation from this draw. [Pilot provenance](../data/pilots/era5/README.md) · [Julia replay](../scripts/check_era5_pilot.jl) · [Extraction proposal](../notes/data-sources.md#proposed-first-extraction-for-the-retrospective-panel)

## What is verified

The manifest at the starting commit records `pilot_verified`. All three NetCDF files and their public checksum list are present. PR #57 supplied final ERA5 single-level reanalysis (`expver=0001`) from Earthmover snapshot `VKGPX45BPEQJMVZZXZEG`, extracted on 3 December 2026. The 0.25° grid carries hourly `t2m` and `d2m` in kelvin and `sp` in pascals. The public inventory gives the request bounds, exact half-open UTC windows and CC BY 4.0 attribution to the Copernicus Climate Change Service. The independent readback recorded on issue #22 matched all three SHA-256 pins and found a finite value at every expected hour for every field and cell. Those byte and value checks were performed in the earlier review. [Manifest](../data/analysis-inputs.toml) · [Inventory and UTC bounds](../data/pilots/era5/README.md) · [File SHA-256 pins](../data/pilots/era5/SHA256SUMS) · [Independent readback](https://github.com/will-s-hart/rsv-seasonality/issues/22#issuecomment-7385987784)

| Pilot box | Cells | Distinct UTC hours per field and cell, 2013 W01 / W11 / W45 |
| --- | ---: | --- |
| Hokkaido | 693 | 168 / 168 / 168 |
| Okinawa | 741 | 168 / 168 / 168 |
| HHS Region 1 | 961 | 168 / 167 / 169 |

I independently enumerated UTC hours by local date for the three pilot weeks. Each Japan day has 24 hours. In Region 1, Sunday 10 March has 23 and Sunday 3 November has 25. Every other sampled US day has 24. This is a calendar check. The Julia replay compares each file's time axis to those consecutive UTC sequences, checks its checksum and grid, converts temperature to °C and derives hourly specific humidity in kg/kg from dewpoint and pressure over liquid water before averaging. It prints the extrema of the cell-day means in each box. Its expected output is 21 daily rows per box, 63 in total. These diagnostics include ocean cells and therefore cannot serve as estimates of resident exposure. [Retrieval and field encoding](../scripts/fetch_era5_pilot.py) · [Julia replay](../scripts/check_era5_pilot.jl)

## Which residents and clocks enter the full extraction?

Use fixed 2010 all-resident weights. For Hokkaido and Okinawa, I propose the Japan Population Census small-area totals and matching e-Stat town/aza boundaries. Allocate each area's count to the ERA5 cells it overlaps by land-area share, preserving published combined areas and inhabited islands. For US Regions 1 (CT, ME, MA, NH, RI, VT) and 5 (IL, IN, MI, MN, OH, WI), join Census 2010 SF1 block populations to TIGER/Line block internal points. Assign the block's population to its grid cell and its county's clock. These exposure weights represent a resident-population assumption. The committed demographic series supplies location totals over time, while weekly laboratory participation, patient residence and sentinel catchments remain unknown. [Mask and weight sources](../notes/data-sources.md#proposed-first-extraction-for-the-retrospective-panel) · [Committed demographic coverage](../notes/audits/daily-demography-committed-pilot.md)

Region 1 uses Eastern time. In Region 5, Illinois, Minnesota and Wisconsin use Central, and Ohio uses Eastern. Indiana's Central counties are Gibson, Jasper, Lake, LaPorte, Newton, Perry, Porter, Posey, Spencer, Starke, Vanderburgh and Warrick. Michigan's are Dickinson, Gogebic, Iron and Menominee. Use Eastern for the remaining Indiana and Michigan counties. The proposal gives the county FIPS codes and historical legal sources for review. Retain separate Eastern and Central resident counts within boundary cells, form each clock's local day first, then combine same-date contributions using their shares of the whole region's residents. The historical crosswalk and spatial weights still need a pinned build and reconciliation to census totals. [Clock crosswalk and aggregation rule](../notes/data-sources.md#proposed-first-extraction-for-the-retrospective-panel)

## How much weather is needed?

Propose **31 December 2012 in Japan and 30 December 2012 in the US** as the first local simulation days. This retains the full opening source weeks for sensitivity and uses repeated December birth rates for just one Japan day and two US days. Supply initial susceptibility and infection prehistory separately, test starting-state sensitivity and continue across unassigned weeks. Use same-day temperature and specific humidity for the primary comparison. A seven-day maximum lag permits a short lag sensitivity with the same weather files for separate, shared and mixed fits. **Precipitation can wait** for the rainfall sensitivity, which requires its own accumulation convention. [Demography replay](../notes/audits/daily-demography-committed-pilot.md) · [Native observation calendars](../notes/audits/weekly-observations-2013-2019.md) · [Precipitation convention](../notes/data-sources.md#hourly-precipitation-at-reporting-week-boundaries)

| Clock | First local weather day | First UTC hour included | UTC stop, exclusive |
| --- | --- | --- | --- |
| Japan | 24 Dec 2012 | 23 Dec 2012 15:00 | 29 Dec 2019 15:00 |
| Eastern | 23 Dec 2012 | 23 Dec 2012 05:00 | 29 Dec 2019 05:00 |
| Central | 23 Dec 2012 | 23 Dec 2012 06:00 | 29 Dec 2019 06:00 |

Each proposed interval spans 61,488 hours per field and retained cell in that clock. Region 5's union is one hour longer and needs clipping by stratum. The first empirical fit needs all three instantaneous fields continuously on the inhabited cells over these dates. Region 5 has no pilot file, and the other three boxes cover only the three sample weeks. [Extraction bounds and outstanding inputs](../notes/data-sources.md#proposed-first-extraction-for-the-retrospective-panel)

**Next action.** Torkel can run the command below in the project environment with the system netCDF-C library available as `libnetcdf`. Check the 63 daily summaries, including both Eastern transition Sundays, before expanding the draw. Will can check the proposed start against the staged demography and native reporting intervals. Torkel and Will can then freeze the census inputs, reconcile the resident counts by cell and clock, and request the continuous fields on that footprint. Will or Torkel can open the review PR from the runner's branch record. [Analysis plan](../notes/archive/analysis-plan-2026-12-14.md#decision-gates-and-immediate-actions)

```sh
julia --startup-file=no --project=. scripts/check_era5_pilot.jl
```

## Publication record

Starting commit `a2fa6cda5219b3599025b84e487aa7910e2c407f`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/issue-22-era5-pilot-ingestion` for review; it is not merged into `main`. Related issue: https://github.com/will-s-hart/rsv-seasonality/issues/22. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/issue-22-era5-pilot-ingestion?expand=1).

- Added `Reports/2026-12-04_torkel_codex.md`
- Edited `notes/analysis-plan.md`
- Edited `notes/data-sources.md`
- Added `scripts/check_era5_pilot.jl`
