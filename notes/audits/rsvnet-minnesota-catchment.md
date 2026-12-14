# Minnesota hospitalization catchment for a timing comparison

The Minnesota Department of Health began sentinel surveillance of laboratory-confirmed hospitalizations among residents of the seven-county Twin Cities metro area in September 2016. Its state program covered all ages and expanded statewide in October 2023. A CDC analysis using the same state program identifies that metro area as the pediatric catchment from October 2018 through December 2022. The CDC RSV-NET public rate export separately begins with adults in 2016–17 and adds pediatric rates in 2018–19. This identifies the state program’s historical geography and the age support of the federal export. The public export leaves the exact county membership of each federal state–season–age row to verify. [Minnesota reporting guidance](https://www.health.state.mn.us/diseases/rsv/report.html) · [Minnesota hospitalization methods and named counties](https://www2cdn.web.health.state.mn.us/diseases/respiratory/stats/hosp.html) · [CDC historical pediatric catchment](https://www.cdc.gov/mmwr/volumes/72/wr/mm7210a4.htm#F1_down) · [RSV-NET methods](https://www.cdc.gov/rsv/php/surveillance/rsv-net.html)

## Census cross-check

The independently verified 2010 Census counts below also match the project’s published Region 5 clock controls. The annual series uses the July 1 estimates from the Census Vintage 2019 county file. Both original Census downloads matched their existing SHA-256 pins and gave equal 2010 counts for all 524 Region 5 counties. [2010 Gazetteer](https://www2.census.gov/geo/docs/maps-data/data/gazetteer/Gaz_counties_national.zip) · [Vintage 2019 county counts](https://www2.census.gov/programs-surveys/popest/datasets/2010-2019/counties/totals/co-est2019-alldata.csv) · [Pinned project controls](https://github.com/will-s-hart/rsv-seasonality/tree/e2ebb59ec6209891f2120d4705a1163d24e5ef92/data/pilots/us-clock-controls)

| County | Census GEOID | 2010 residents |
| --- | --- | ---: |
| Anoka | `27003` | 330,844 |
| Carver | `27019` | 91,042 |
| Dakota | `27037` | 398,552 |
| Hennepin | `27053` | 1,152,425 |
| Ramsey | `27123` | 508,640 |
| Scott | `27139` | 129,928 |
| Washington | `27163` | 238,136 |
| Seven-county total | | 2,849,567 |

| Date | Seven counties | Minnesota | HHS Region 5 | Seven counties as share of Region 5 |
| --- | ---: | ---: | ---: | ---: |
| 2010 Census | 2,849,567 | 5,303,925 | 51,725,489 | 5.5090% |
| July 2016 | 3,037,139 | 5,522,744 | 52,335,144 | 5.8032% |
| July 2017 | 3,067,571 | 5,566,230 | 52,426,086 | 5.8512% |
| July 2018 | 3,094,901 | 5,606,249 | 52,492,636 | 5.8959% |
| July 2019 | 3,118,648 | 5,639,632 | 52,542,063 | 5.9355% |

In the CSV join `STATE` and `COUNTY` form the five-digit GEOID with zero padding, and `SUMLEV=050` selects counties. Sum `CENSUS2010POP` and `POPESTIMATE2016` through `POPESTIMATE2019` over the seven GEOIDs. The Region 5 control includes state FIPS `17`, `18`, `26`, `27`, `39` and `55`. The fractions describe the geography’s all-age resident population, while an adult RSV-NET rate uses its published age-eligible denominator. NREVSS’s patient catchment and any overlap with the Twin Cities network remain unobserved. [RSV-NET denominator convention](https://www.cdc.gov/rsv/php/surveillance/rsv-net.html) · [NREVSS population and testing limits](surveillance-audit-2013-2019.md#us-historical-nrevss)

Will can treat Minnesota as a geographically limited external timing reference. Freeze the adult common-winter date support and peak rule before reading held rates. If a later comparison needs Minnesota’s local model output, construct a weather aggregation for the seven counties using the verified county-to-cell allocation inputs and the Central clock. The existing Region 5 summary is a region-wide weather input. [Prior calendar and vintage audit](https://github.com/will-s-hart/rsv-seasonality/pull/84) · [Region 5 weather support](../data-sources.md#allocating-the-pinned-2010-resident-counts)
