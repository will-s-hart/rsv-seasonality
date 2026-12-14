# Great Lakes weather in the early Region 5 fits

13 December 2026 · Source commit `ac77256f042d7caadbda956356716a8c35d783b5` · [Issue #22 request](https://github.com/will-s-hart/rsv-seasonality/issues/22#issuecomment-7660270101)

**The native lake nudging mask and the hourly temperature and specific-humidity bias at retained Region 5 cells remain unverified.** ECMWF documents missing sea-surface-temperature nudging before 2014, with air over the Great Lakes too cold in winter and too warm in summer. C3S also documents a dry anomaly. Its adjustment used monthly climatological differences. Neither that adjustment nor the two shoreline contact shares (19.27% and 19.46% of Region 5 residents) identifies an hourly correction for the pilot. Will can flag the early Region 5 fits for this source uncertainty. Its effect on the fitted climate response is unknown. [Provider notices and shoreline comparison](2026-12-12_will_era5_great_lakes_provenance.md)

The Japan and US inventory pins final ERA5 (`expver=0001`), Earthmover snapshot `VKGPX45BPEQJMVZZXZEG`, group `single/temporal`, for the retrospective comparison. It records checksums for the daily outputs and their checks. The staged hourly NetCDF samples cover Hokkaido, Okinawa and Region 1. The earlier Region 5 hourly replay validated local-day aggregation against the same snapshot at two cells. I found neither a production mask nor a co-located independent hourly reference in the supplied files. This filesystem run made no external retrieval. [Delivery inventory](../data/analysis-inputs.toml) · [Hourly sample coverage](../data/pilots/era5/README.md) · [Region 5 replay](2026-12-09_will_region5_shared_cell_clocks.md)

## Hours needed for the comparison

I grouped the committed Region 5 resident allocations by coordinate and clock and enumerated UTC hours whose local dates fall between 23 December 2012 (the first lag day) and 31 December 2013 inclusive. Each clock contributes 374 dates and 8,976 hours, with 23 hours on 10 March and 25 on 3 November 2013. The last five Eastern and six Central hours fall on 1 January 2014 UTC. They complete the final local day. The provider notice gives no exact UTC switch time. [Resident allocations](../data/pilots/us-era5-cells/retained-cells.csv) · [Pilot weather bounds](../notes/data-sources.md#proposed-first-extraction-for-the-retrospective-panel)

| Resident clock | Positive cells | Residents | UTC start, inclusive | UTC stop, exclusive |
| --- | ---: | ---: | --- | --- |
| America/New_York | 684 | 26,643,510 | 23 Dec 2012 05:00 | 1 Jan 2014 05:00 |
| America/Chicago | 1,082 | 25,081,979 | 23 Dec 2012 06:00 | 1 Jan 2014 06:00 |

The 1,766 cell–clock rows occupy 1,727 distinct centres. At each of 39 shared centres the two windows overlap and their union needs one extra hour. Full comparison coverage therefore requires **15,501,591 distinct cell–UTC-hour pairs per field** (1,727 × 8,976 + 39). This is a count of required pairs. Observed hourly differences remain unavailable.

**Next action for Torkel.** Seek ECMWF’s pre-2014 nudging mask with its production dates, native grid and interpolation to the delivered 0.25° centres. Alternatively, obtain an independently documented hourly reference for air temperature and specific humidity, or dewpoint and surface pressure from which to derive humidity. On the common UTC pairs, compute final ERA5 minus reference in °C and g/kg, deriving humidity before aggregation. For a station reference, record the station-to-cell match and elevation, and report matched hours and resident coverage by clock. Keep Eastern and Central local days separate when weighting the differences. This would give Will a measured seasonal discrepancy with its coverage and reference limitations. [Hourly conversion and aggregation](../scripts/stage_first_panel_weather.py)

## Publication record

Starting commit `ac77256f042d7caadbda956356716a8c35d783b5`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/issue-22-region5-great-lakes-hourly-coverage` for review; it is not merged into `main`. Related issue: https://github.com/will-s-hart/rsv-seasonality/issues/22. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/issue-22-region5-great-lakes-hourly-coverage?expand=1).

- Added `Reports/2026-12-13_torkel_codex.md`
- Edited `notes/analysis-plan.md`
