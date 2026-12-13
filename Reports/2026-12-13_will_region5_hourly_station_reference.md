# Check an hourly station reference for early Region 5 weather

13 December 2026 · [Starting main `364ff94fec16d47f0ce8dfccc4889e395214ec28`](https://github.com/will-s-hart/rsv-seasonality/commit/364ff94fec16d47f0ce8dfccc4889e395214ec28) · [Weather provenance #22](https://github.com/will-s-hart/rsv-seasonality/issues/22)

Seven US airport stations supply **51,655 of 62,832** possible temperature, dewpoint and station-pressure pairs within ten minutes of the matching ERA5 hours. Only four complete pairs land on the exact UTC hour. At the two nominal cell centres inside the mapped Great Lakes, ERA5 is cooler than the airport records in the sampled winter and warmer in summer. Winter humidity discrepancies have opposite signs at the two sites. These airport-to-cell differences also reflect differences in ground cover, elevation and observation time. [ERA5 lake warning](2026-12-12_will_era5_great_lakes_provenance.md) · [Region 5 hourly window #350](https://github.com/will-s-hart/rsv-seasonality/pull/350)

## Station placement and coverage

The sample covers Superior, Michigan, Huron and Erie, with two Duluth stations at different elevations and comparison sites around Lake Michigan. Each station is matched to the 0.25° centre of its nominal cell using the station-history coordinates. Distances to the mapped lake shoreline use the repaired EPA polygons projected to US Albers (EPSG:5070). Cell heights use the snapshot's surface geopotential divided by 9.80665 m/s². Cell weights describe the sampled census allocations. [NOAA station history](https://www.ncei.noaa.gov/pub/data/noaa/isd-history.csv) · [EPA shoreline](https://services.arcgis.com/cJ9YHowT8TU7DUyn/arcgis/rest/services/Great_Lakes_MAP_ALL__5/FeatureServer) · [Region 5 resident weights](../data/pilots/us-era5-cells/retained-cells.csv)

| Station and NOAA ID | Clock | Matched cell (°N, °E) | Station to centre, km | Station to shore, km | Station / cell height, m | Cell clock residents | Complete hours within 10 / 15 min |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: |
| Duluth Sky Harbor (KDYT), `727456-04919` | Central | 46.75, −92.00 | 4.52 | 0.04 | 185.9 / 268.3 | 80,897 | 8,763 / 8,842 |
| Duluth International (KDLH), `727450-14913` | Central | 46.75, −92.25 | 11.50 | 9.37 | 433.4 / 329.7 | 57,120 | 8,492 / 8,492 |
| Milwaukee Mitchell (KMKE), `726400-14839` | Central | 43.00, −88.00 | 9.21 | 4.59 | 203.3 / 230.9 | 873,691 | 8,844 / 8,846 |
| Muskegon County (KMKG), `726360-14840` | Eastern | 43.25, −86.25 | 8.85 | 4.77 | 190.3 / 198.8 | 134,903 | 8,471 / 8,471 |
| Gary/Chicago (KGYY), `725337-04807` | Central | 41.50, −87.50 | 14.73 | 2.70 | 180.1 / 209.0 | 380,100 | 1,286 / 7,318 |
| Alpena County (KAPN), `726390-94849` | Eastern | 45.00, −83.50 | 9.50 | 9.61 | 208.3 / 216.5 | 21,542 | 8,880 / 8,885 |
| Cleveland Burke Lakefront (KBKL), `725245-04853` | Eastern | 41.50, −81.75 | 7.34 | 0.18 | 177.5 / 231.6 | 471,950 | 6,919 / 6,921 |

Six nominal cell boxes intersect the EPA lake polygons. The Sky Harbor and Burke Lakefront cell centres lie inside the mapped water and have ERA5 land–sea mask values of 0.539 and 0.649. Gary’s station is 2.70 km from the mapped shore and its assigned box has zero contact. The static ERA5 mask leaves the pre-2014 lake nudging mask and its mapping open. [ERA5 single-level fields](https://doi.org/10.24381/cds.adbb2d47) · [Existing shoreline audit](2026-12-12_will_era5_great_lakes_provenance.md)

Use only routine METARs (`FM-15`). Keep present values with NOAA codes 0, 1, 4 or 5, and accept its documented whole-degree AWOS temperature and dewpoint code C. Read station pressure from the second value in `MA1`. Select one complete report nearest each nominal UTC hour, using the earlier report for a time tie and omitting a tied timestamp with conflicting recorded values or AWOS status. The station-clock window runs from 23 December 2012 through 31 December 2013 local time, with 8,976 hours per clock. At Gary, many routine reports were 15 minutes before the nominal hour. Widening the match to 15 minutes materially changes that station’s coverage and its summer humidity difference, from +0.13 to +0.53 g/kg. [NOAA ISD field definitions](https://www.ncei.noaa.gov/pub/data/noaa/isd-format-document.pdf)

## Seasonal temperature and humidity differences

All entries use the same complete hourly triples within ten minutes. Differences are ERA5 minus station, with specific humidity calculated from each source’s dewpoint and its own surface or station pressure before pairing. Season is assigned in the cell’s resident clock. The sampled December–February window includes 23–31 December 2012, January–February 2013 and December 2013.

| Station | DJF hours | DJF temperature, °C | DJF humidity, g/kg | JJA hours | JJA temperature, °C | JJA humidity, g/kg |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Sky Harbor | 2,299 | −1.23 | −0.092 | 2,144 | +1.35 | +0.947 |
| Duluth International | 2,141 | −0.24 | +0.010 | 2,200 | −0.57 | +0.917 |
| Milwaukee | 2,325 | −0.04 | −0.008 | 2,202 | +0.27 | +0.277 |
| Muskegon | 2,138 | −0.48 | +0.093 | 2,194 | +0.16 | +0.975 |
| Gary | 223 | −1.24 | −0.144 | 418 | −0.43 | +0.132 |
| Alpena | 2,365 | +0.15 | +0.035 | 2,145 | +0.52 | +0.349 |
| Burke Lakefront | 1,923 | −0.45 | +0.027 | 2,202 | +0.12 | +0.255 |

The station archives do not establish which observations entered the reanalysis. The locations are also too sparse to establish the region-wide sign or magnitude of the discrepancy. Torkel can seek the production mask and use offshore or co-located observations with documented assimilation status and instrument heights to assess the over-water signal. Will can interpret the early Region 5 fits once that comparison establishes coverage and a regional sensitivity. The retrospective pilot continues to use the pinned ERA5 delivery. [Weather provenance #22](https://github.com/will-s-hart/rsv-seasonality/issues/22)

## Reproduce

Retrieve `isd-history.csv` and the three archive years 2012–2014 for each station ID above from NOAA NCEI’s `pub/data/noaa` directory. The filename is `STATION-ID-YYYY.gz` and the subdirectory is `YYYY` in UTC. The 21 compressed files total 16,675,742 bytes and their sorted `sha256sum` lines, with basenames, hash to `8a1c436aefae7e4e8aacdc0cf0f164031894ff4c254d04dfb8219932ea007903`. A second retrieval matched each of the 21 archive bodies and the station history. The station history has SHA-256 `1994747ab4af1b97e63adb434b4d0d022f2daee76f0c144ea9ab46be2d906604`. The EPA geometry matched the existing `2145a6c316f199b12a622f17ffe19ddc118596145e9031cfa8ca1fd98eb1a39d` pin. The 2013 Burke Lakefront CSV from the NOAA AWS mirror independently matched all 8,760 routine times and all primary temperature, dewpoint and `MA1` tuples in the fixed-width file. [Example NOAA gzip](https://www.ncei.noaa.gov/pub/data/noaa/2013/725245-04853-2013.gz) · [NOAA CSV mirror](https://noaa-global-hourly-pds.s3.amazonaws.com/2013/72524504853.csv) · [NOAA reuse terms](https://registry.opendata.aws/noaa-isd/)

Use the repository’s pinned ERA5 Python setup, the released cell-day bundle and the exact NOAA inputs. The command retrieves the hourly values and static model heights from the pinned snapshot, verifies the 2,618 selected delivery cell-days to within `5.00e-10` in each displayed unit, then prints the station and seasonal comparison receipt. Its SHA-256 on NumPy 2.5.5 and xarray 2026.12.0 is `9c7616d0e1d323e62e16cb7eb733746d15ce33ecb3621edfae8c3db0805a2f39`. A separate ERA5 retrieval reproduced all 21 hourly field digests. An independent nearest-time join and humidity calculation reproduced all 56 station–season summaries across the two tolerances. ERA5 results incorporate Copernicus Climate Change Service information. [ERA5 preparation](../data/pilots/era5/README.md) · [Delivery pins](../data/analysis-inputs.toml)

```sh
python -B scripts/check_region5_great_lakes_reference.py \
    "$ISD_ARCHIVES" "$WEATHER_BUNDLE/cell_daily.csv.gz" > station-reference.json
```
