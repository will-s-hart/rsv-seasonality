# County population controls for HHS Regions 1 and 5 weather weights

Acquired and checked on 4 December 2026. The [county table](counties.csv) contains April 1, 2010 all-resident counts and the civil clock to use for the December 2012–2019 weather window. It has one row per county from Connecticut, Maine, Massachusetts, New Hampshire, Rhode Island and Vermont in Region 1, and Illinois, Indiana, Michigan, Minnesota, Ohio and Wisconsin in Region 5. Read `county_geoid` as a five-character string with leading zeroes. The clock applies to the county part of a 15-character 2010 Census block GEOID. This table supports reconciliation of block weights and contains no ERA5 grid assignment or surveillance catchment information. [US geography agreement](https://github.com/will-s-hart/rsv-seasonality/issues/50#issuecomment-7373237792)

| HHS region | Clock | Counties | 2010 residents |
| --- | --- | ---: | ---: |
| 1 | `America/New_York` | 67 | 14,444,865 |
| 5 | `America/Chicago` | 277 | 25,081,979 |
| 5 | `America/New_York` | 247 | 26,643,510 |
| 5 | Total | 524 | 51,725,489 |

All 591 Gazetteer `POP10` counts matched the Vintage 2019 county file's `CENSUS2010POP` counts by GEOID. The 12 state sums also matched Census's separate 2010 apportionment resident-population table. Use these controls to check that the eventual block–cell join preserves every county's count. Then reconcile the two Region 5 clock strata before normalization. Residents in the Central stratum represent 48.49% of Region 5's 2010 total. A grid cell can receive contributions in both clocks.

## Clocks and provenance

Illinois, Minnesota and Wisconsin use Central, and Ohio and the six Region 1 states use Eastern. Indiana's Central counties are Gibson, Jasper, Lake, LaPorte, Newton, Perry, Porter, Posey, Spencer, Starke, Vanderburgh and Warrick. Michigan's Central counties are Dickinson, Gogebic, Iron and Menominee. The remaining Indiana and Michigan counties use Eastern. The boundaries in 49 CFR §71.5(a)–(b) matched across the eight annual editions after joining wrapped words and removing page headers. IANA tzdata `2026c` gave identical offsets for ten regional Indiana and Michigan zone histories and their assigned `America/New_York` or `America/Chicago` representative at every UTC hour from 23 December 2012 through 29 December 2019. [2012 boundary](https://www.govinfo.gov/content/pkg/CFR-2012-title49-vol1/pdf/CFR-2012-title49-vol1-sec71-5.pdf) · [2019 boundary](https://www.govinfo.gov/content/pkg/CFR-2019-title49-vol1/pdf/CFR-2019-title49-vol1-sec71-5.pdf) · [IANA time zone database](https://www.iana.org/time-zones)

The Census Bureau's Gazetteer and count tables are U.S. government public data. The county labels and `POP10` values come from the Census Bureau. The project assigned the HHS region and clock columns and omitted unrelated national rows and attributes. The raw inputs remain outside Git. [2010 Gazetteer catalogue](https://www.census.gov/geographies/reference-files/time-series/geo/gazetteer-files.2010.html) · [Vintage 2019 county tables](https://www.census.gov/data/tables/time-series/demo/popest/2010s-counties-total.html) · [Apportionment resident control, Table 2](https://www2.census.gov/programs-surveys/decennial/tables/2010/2010-apportionment/apport2010-table2.pdf)

| Source | SHA-256 |
| --- | --- |
| [2010 national county Gazetteer ZIP](https://www2.census.gov/geo/docs/maps-data/data/gazetteer/Gaz_counties_national.zip) | `592fd19e5027658a4af44be22396561907032ec56b6fbd7ea2dc65ea9ddf4118` |
| [Vintage 2019 county CSV](https://www2.census.gov/programs-surveys/popest/datasets/2010-2019/counties/totals/co-est2019-alldata.csv) | `654032fbb805bc9a7c124ba04ad47e170f5d9dc9d4974a73edfc20598fde77d8` |
| [2010 apportionment Table 2](https://www2.census.gov/programs-surveys/decennial/tables/2010/2010-apportionment/apport2010-table2.pdf) | `06aea711bf3a39be9723371d435f2516a23caab7a4ea3bed6c59afdc33569e54` |
| [49 CFR §71.5, 2012 edition](https://www.govinfo.gov/content/pkg/CFR-2012-title49-vol1/pdf/CFR-2012-title49-vol1-sec71-5.pdf) | `b705f6e1858d83461e27ef74bfa701b545ffd301d7aabf840d39637d54d3bdf1` |
| [2013](https://www.govinfo.gov/content/pkg/CFR-2013-title49-vol1/pdf/CFR-2013-title49-vol1-sec71-5.pdf) | `4c4b2633df14ad1c8f5b4ae64b6de99c14fbf8ea7dca35934b87f7c9586173dd` |
| [2014](https://www.govinfo.gov/content/pkg/CFR-2014-title49-vol1/pdf/CFR-2014-title49-vol1-sec71-5.pdf) | `639a1601fb6c1b98121e94b8b0db7d61247de2c3a8b1ed63694d32984796c259` |
| [2015](https://www.govinfo.gov/content/pkg/CFR-2015-title49-vol1/pdf/CFR-2015-title49-vol1-sec71-5.pdf) | `a41d1f7f0a4f205c243d23649c50e7c4164500eabb909a9d42e40eabfe803ad7` |
| [2016](https://www.govinfo.gov/content/pkg/CFR-2016-title49-vol1/pdf/CFR-2016-title49-vol1-sec71-5.pdf) | `34fecb0f47cdabd054e59f91bc9d7c2775934b98a2dc970053e775224e5f66be` |
| [2017](https://www.govinfo.gov/content/pkg/CFR-2017-title49-vol1/pdf/CFR-2017-title49-vol1-sec71-5.pdf) | `42637363dce18c2fc7d423cedc88bc0fde6fba4a043deeebc909488aa949c55b` |
| [2018](https://www.govinfo.gov/content/pkg/CFR-2018-title49-vol1/pdf/CFR-2018-title49-vol1-sec71-5.pdf) | `406a04c2d748ee474fd77a9bd8ee4a0e567985c52845772ef513d482bf8e93dd` |
| [2019](https://www.govinfo.gov/content/pkg/CFR-2019-title49-vol1/pdf/CFR-2019-title49-vol1-sec71-5.pdf) | `4dc359df05469267753a2e8922ebd1e0f15220c4cab172f6f8e5f7685564d3e8` |

## Reproduce the county table

Pass the unchanged Gazetteer ZIP and county CSV to the script from the repository root. It verifies both source hashes before reading and reconciles all selected county and state totals before writing.

```sh
python3 -B scripts/build_us_clock_controls.py "$GAZETTEER_ZIP" "$COUNTY_CONTROL_CSV" > /tmp/us-clock-controls.csv
cmp /tmp/us-clock-controls.csv data/pilots/us-clock-controls/counties.csv
(cd data/pilots/us-clock-controls && sha256sum -c SHA256SUMS)
```
