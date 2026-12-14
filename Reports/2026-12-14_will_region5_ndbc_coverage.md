# Great Lakes buoy and coastal observations for early Region 5

14 December 2026 · [Starting main](https://github.com/will-s-hart/rsv-seasonality/commit/ea6a874a85271cdaefcdc0f9f5a11e7e2f747dd3) · [Weather provenance #22](https://github.com/will-s-hart/rsv-seasonality/issues/22)

Public NOAA archives provide air temperature, dewpoint and sea-level pressure for all **2,376 sampled winter hours** at Stannard Rock in Lake Superior and at the Sheboygan coastal station in Lake Michigan. Stannard Rock falls outside the retained Region 5 cells. Sheboygan lies in a retained cell with 78,401 Central-clock residents. Both stations have published 2013 instrument heights above the site, 35.2 m at Stannard Rock and 15.5 m at Sheboygan for air temperature. These archives support a targeted winter comparison at the reported measurement heights. The pressure field is referenced to sea level and the station pages leave historical dewpoint heights and assimilation open. [Stannard Rock archive](https://dods.ndbc.noaa.gov/thredds/catalog/data/stdmet/stdm4/catalog.html) · [Sheboygan archive](https://dods.ndbc.noaa.gov/thredds/catalog/data/stdmet/sgnw3/catalog.html) · [Earlier airport checks](2026-12-13_will_region5_hourly_station_reference.md)

| Platform | 2013 position, °N / °E | Nominal centre, °N / °E | Allocated residents in assigned clock | Temperature / dewpoint / sea-level pressure hours | All three, full / winter hours |
| --- | --- | --- | ---: | ---: | ---: |
| McQuade Harbor nearshore buoy, `45027` | 46.864 / −91.929 | 46.75 / −92.00 | 80,897 | 4,156 / 4,160 / 2 | 2 / 0 |
| West Erie buoy, `45005` | 41.677 / −82.398 | 41.75 / −82.50 | 0 | 6,585 / 0 / 6,582 | 0 / 0 |
| Duluth water-level station, `DULM5` | 46.775 / −92.093 | 46.75 / −92.00 | 80,897 | 8,939 / 0 / 8,943 | 0 / 0 |
| Cleveland water-level station, `CNDO1` | 41.540 / −81.635 | 41.50 / −81.75 | 471,950 | 8,739 / 0 / 8,739 | 0 / 0 |
| Sheboygan C-MAN, `SGNW3` | 43.750 / −87.692 | 43.75 / −87.75 | 78,401 | 8,967 / 8,962 / 8,969 | 8,962 / 2,376 |
| Stannard Rock C-MAN, `STDM4` | 47.183 / −87.225 | 47.25 / −87.25 | 0 | 8,970 / 8,963 / 8,970 | 8,963 / 2,376 |

The 2013 Stannard Rock point lies 37.88 km inside the mapped water and the Sheboygan point 0.86 km inside along the coast. The McQuade and West Erie buoy points lie 1.04 and 20.15 km inside, respectively. The two water-level stations fall outside the lake polygons within 0.31 km of the mapped boundary. [Pinned EPA shoreline and repair convention](2026-12-12_will_era5_great_lakes_provenance.md#reproduction)

The McQuade buoy shares the Duluth Sky Harbor nominal cell. Its reports in the early window run from 8 May to 30 October 2013 UTC, with no winter observations. The Cleveland water-level station shares the Burke Lakefront nominal cell. Its temperature and sea-level pressure are jointly present for all 2,376 winter hours, compared with 2,368 at the Duluth water-level station. Both lack archived dewpoint. The offshore West Erie buoy supplies 737 winter temperature and sea-level pressure hours in December 2013 and no dewpoint. [McQuade archive](https://dods.ndbc.noaa.gov/thredds/catalog/data/stdmet/45027/catalog.html) · [West Erie archive](https://dods.ndbc.noaa.gov/thredds/catalog/data/stdmet/45005/catalog.html) · [Duluth archive](https://dods.ndbc.noaa.gov/thredds/catalog/data/stdmet/dulm5/catalog.html) · [Cleveland archive](https://dods.ndbc.noaa.gov/thredds/catalog/data/stdmet/cndo1/catalog.html)

### Published instrument metadata

Each date is an archived NDBC station-page capture. Site and barometer elevations are referenced to mean sea level. Air temperature height is measured above the published site elevation. These metadata describe the instruments as published during the window. A complete dated deployment log and the precise dewpoint measurement height remain open.

| Platform | Capture date | Site / air temperature / barometer height, m | Archived response SHA-256 |
| --- | --- | --- | --- |
| Stannard Rock | [19 Feb 2013](https://web.archive.org/web/20130219224018id_/http://www.ndbc.noaa.gov/station_page.php?station=STDM4) | 182.9 / 35.2 / 211.2 | `2fb93beee5026546465ae4a61fd46c89da964090f1baa198687d9e62fcf20770` |
| Sheboygan | [3 Feb 2013](https://web.archive.org/web/20130203094310id_/http://www.ndbc.noaa.gov:80/station_page.php?station=sgnw3) | 175.9 / 15.5 / 189 | `3429871735c067cabfd23ce737263602205997a71c5084e9f32417a60b90bc85` |
| McQuade | [15 May 2013](https://web.archive.org/web/20130515230427id_/http://www.ndbc.noaa.gov/station_page.php?station=45027) | 183 / 3 / — | `04e41b3aae5edbc7620b9ce2ecc5c8ac820552e1fb7b7234a3bb73867e23722a` |
| West Erie | [2 Jun 2013](https://web.archive.org/web/20130602230739id_/http://www.ndbc.noaa.gov/station_page.php?station=45005) | 173.9 / 4 / 173.9 | `05af2d282801e0a4b13cb3f2ee66adcffe9e76e97e487c5d894c8520783e790c` |
| Duluth water-level station | [27 Feb 2013](https://web.archive.org/web/20130227030254id_/http://www.ndbc.noaa.gov/station_page.php?station=DULM5) | 185.4 / 9.1 / — | `9eeef033c2a9fa7afc79d58c74de54ef1c522d31bc4971ebd6688076caa4b6ec` |
| Cleveland water-level station | [27 Feb 2013](https://web.archive.org/web/20130227030027id_/http://www.ndbc.noaa.gov/station_page.php?station=CNDO1) | 175 / — / — | `65178020119ca69453c4ba27da9e17fb77853c34562b4352c62e95f41f33974d` |

Torkel can use the published platform IDs, times and heights when seeking the historical deployment logs, barometer reduction and ECMWF observation feedback. The provider mask and exact correction transition remain open. Will can then assess a like-for-like comparison of the delivered fields. No reanalysis value, observation likelihood or released source pin enters this coverage tally. [20 December provenance record](2026-12-13_3_torkel_codex.md) · [Provider progress handoff #387](https://github.com/will-s-hart/rsv-seasonality/pull/387)

### Reproduction

Retrieve the 18 NOAA NetCDF files in the [source ledger](../data/region5-ndbc-coverage-sources.csv). The replay used Python 3.12.14, NumPy 2.3.5 and SciPy 1.17.0. The replay checks the source bytes, field names, units and missing-value markers. A row supplies coverage to its nearest UTC hour when within ten minutes. Each hour counts once per field; a complete hour requires all three fields on one row. The Central window is 06:00 UTC on 23 December 2012 through 05:00 UTC on 1 January 2014 inclusive. The Eastern window runs from 05:00 through 04:00 UTC on those dates. Each has 8,976 hours, with 2,376 in December, January or February in the specified clock. For offshore stations outside the retained allocation, the clock represents the comparison shore. Assign the nominal cell by the 0.25° centre and look up its resident allocation separately. The NetCDF files describe pressure as `air_pressure_at_sea_level`. [Pins and native clocks](../data/pilots/us-era5-cells/) · [Prior window check](2026-12-13_3_torkel_codex.md)

```sh
python -B scripts/check_region5_ndbc_coverage.py "$NDBC_ARCHIVES" > ndbc-coverage.json
sha256sum ndbc-coverage.json
```

The JSON receipt SHA-256 is `ac9f319f227bd2d52098cc1b16056fb6582f173a364dd675ca698c39a09ecf7d`. A separate OPeNDAP ASCII read and calendar enumeration reproduced the six hourly and winter counts by station and field, including the joint availability. The station positions and quarter-degree cell memberships were checked independently against the released resident ledger. Distances to the pinned EPA lake boundaries use the repaired polygons in US Albers metres (EPSG:5070). A same-size modified archive failed its SHA-256 check before producing a receipt. Julia 1.11.2 package setup and all 356 Python fixtures passed. [NOAA OPeNDAP example](https://dods.ndbc.noaa.gov/thredds/dodsC/data/stdmet/stdm4/stdm4h2013.nc.html)
