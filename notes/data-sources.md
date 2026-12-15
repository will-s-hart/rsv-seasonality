# Data sources and feasibility

Assessed 18 November 2026. Small official CSV/API responses were inspected; no analysis datasets have been saved in this repository. See [literature](literature-review.md), [methodology](modelling-methodology.md), and [analysis plan](analysis-plan.md).

## Initial joint panel: Japan and the United States

**Recommend Japan + US from the outset, targeting 2013–2019.** Japanese prefectures supply the summer/winter contrast; US HHS regions supply a well documented winter comparator, substantial climate variation, and verified historical test denominators. Fit both countries jointly, with country-specific observation models and adaptation/context effects. Canada is a good alternative or third country; UK inclusion is optional. Country choice should follow data quality, climate support and seasonality, rather than a commitment to the UK.

### Japan: official IDWR paediatric surveillance

Use **JIHS/NIID's final NESID annual workbooks** for 2013–2019. Table 8-1 supplies weekly counts, table 14-1 supplies paediatric sentinel denominators, and table 12-1 supplies annual age counts. The final files were checked across all 47 prefectures and diagnosis weeks. They reconcile to 96,625 national reports in 2013. Use provisional IDWR as a separate release vintage when needed. [Final annual archive](https://id-info.jihs.go.jp/surveillance/idwr/annual/2024/archive/index.html), [2013 week 52 provisional archive](https://id-info.jihs.go.jp/niid/ja/data/4172-idwr-sokuho-data-j-1352.html), [2013–2019 surveillance audit](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/audits/surveillance-audit-2013-2019.md).

For later extensions, the provisional 2024 week 52 CSV was retrieved and has 47 prefectures plus a national total, Japanese multilevel headers and CP932 encoding. [2024 provisional archive](https://id-info.jihs.go.jp/surveillance/idwr/provisional/2024/index.html), [2024 week 52 CSV](https://id-info.jihs.go.jp/surveillance/idwr/provisional/2024/52/2024-52-teiten.csv).

Cases are clinically suspected **and test-diagnosed**, reported through paediatric sentinels; they are not all infections. Antigen-test reimbursement expanded in October 2011. From 2025 week 15, sentinel selection changed and site numbers fell from about 3,000 to 2,000. Per-sentinel rates do not remove changes in site selection, and rounded rates cannot reconstruct exact denominators. Prefer 2013–2019 initially; treat pandemic and 2025 changes separately. [Official methods/epidemiology](https://id-info.jihs.go.jp/surveillance/idwr/article/rsv/010/index.html). Record original [JIHS reuse terms](https://id-info.jihs.go.jp/usage-contract.html), attribution, revisions, and missing-value conventions.

An optional convenience input is the [published author CSV](https://github.com/parksw3/perturbation/blob/main/data/japan_rsv.csv): inspected 26,978 records, 47 prefectures, 2013–2023. It can accelerate data checking independently of any published model; pin its commit and reconcile against official reports before analysis. Its repository licence does not replace original data terms.

Separate hospital studies and national claims diagnoses provide timing references for selected places and periods. Public NDB billing workbooks are a potential measure of broader testing volume. The [Japan comparability audit](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/audits/japan-observation-comparability-2013-2019.md) records the availability limits, varying ages among NESID notifications and requirements for using the billing workbooks.

### US: historical NREVSS — recommended winter comparator

The historical public-use file provides **weekly RSV-positive and total tests by diagnostic method and 10 HHS regions, July 2010–June 2020**. For 2013–2019, PCR has all 365 weekly rows per region with positive test denominators. Antigen has 81 absent rows and eight zero-test rows across the ten regions. The audit records which regions and weeks are affected, the coverage evidence from CDC studies, and the need to review source outlier flags individually. [CDC public-use dataset](https://data.cdc.gov/Laboratory-Surveillance/Respiratory-Syncytial-Virus-Laboratory-Data-NREVSS/52kb-ccu2/about_data), [2013–2019 surveillance audit](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/audits/surveillance-audit-2013-2019.md).

```text
https://data.cdc.gov/resource/52kb-ccu2.json?$limit=20000
https://data.cdc.gov/resource/52kb-ccu2.csv?$limit=20000&$order=:id
```

The eight fields are `testtype`, `season`, `repweekcode`, `repweekdate`, `hhs_region`, `rsvpos`, `rsvtest` and `outlier`. The date is a string such as `10JUL2010` and weeks end Saturday. Use the ordered CSV for the audited input and verify it against the existing SHA-256 pin. The JSON route is available for inspection. Use PCR primarily and antigen as a separate sensitivity stream. The catalogue lists **Public Domain U.S. Government** licensing and unrestricted public access. Retain CDC's requested citation and source metadata. [Release provenance and order check](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/audits/surveillance-audit-2013-2019.md#us-release-provenance)

[CDC surveillance](https://www.cdc.gov/rsv/php/surveillance/index.html) describes usual autumn/winter circulation and regional exceptions. A simple source-validation calculation pooling 2013–2019 PCR tests by calendar month placed peak positivity in December for HHS regions 1–6 and February for 7–10; this is descriptive, not a transmission estimate. Include regional heterogeneity rather than treating the US as homogeneous.

NREVSS is voluntary; lab participation, diagnostic use and tested populations change. Multiple specimens can represent one person; patient demographics and catchment populations are unavailable. Positive tests/total tests support a sampling model, **not a population incidence denominator**. HHS regions are large, may include labs receiving out-of-region specimens, and need spatial-exposure sensitivity analyses. [Dataset limitations](https://data.cdc.gov/Laboratory-Surveillance/Respiratory-Syncytial-Virus-Laboratory-Data-NREVSS/52kb-ccu2/about_data). For later years, the [dashboard overlap audit](#historical-pcr-and-raw-dashboard-overlap) checks comparable fields and the consequences of substituting the dashboard release.

#### Historical PCR and raw dashboard overlap

The NREVSS dashboard export `rgnm-fkqb` supplies same-week `tests`, `detections` and `percent_pos` for national and HHS-region RSV NAAT observations beginning with the week ending 6 July 2019. CDC includes PCR in its current NAAT category. State-level moving averages and the separate `3cxc-4k8q` centered regional series use different observation intervals. The comparison uses the dashboard's regional same-week fields and the historical `52kb-ccu2` PCR fields. [Dashboard metadata](https://data.cdc.gov/api/views/rgnm-fkqb), [centered-series metadata](https://data.cdc.gov/api/views/3cxc-4k8q).

The 27 November 2026 dashboard posting contains all 520 HHS-region keys from 6 July 2019 to 27 June 2020, one row per region and Saturday. The 52 national rows have no counterpart in the historical regional export. Both count fields are `*` on 102 regional rows, each with a numeric `percent_pos`. The paired count comparisons retain the other 418 rows. Each retained dashboard percentage agrees with its own counts to within 0.005 percentage points. [Historical export pin](../python/surveillance_sources.sha256), [dashboard field definitions](https://data.cdc.gov/api/views/rgnm-fkqb).

| Region-week scope | All paired keys | Both dashboard counts numeric | Both counts equal | Historical → dashboard tests | Historical → dashboard detections |
| --- | ---: | ---: | ---: | ---: | ---: |
| All regions, complete overlap | 520 | 418 | 22 | 944,225 → 1,006,210 | 72,143 → 78,048 |
| All regions, 2019 week endings | 260 | 212 | 4 | 362,240 → 387,226 | 32,527 → 35,478 |
| Regions 1, 2 and 5, complete overlap | 156 | 137 | 22 | 415,467 → 427,524 | 28,763 → 29,969 |

Dashboard tests exceed the historical totals in 394 of the 418 numeric pairs and equal them in 24. Detections agree in 151 pairs. The mean absolute count-derived positivity difference is 0.201 percentage points, and the largest is 4.679 percentage points in Region 6 for the week ending 26 October 2019. Count-pooled positivity on the same 418 keys is 7.640% in the historical file and 7.757% in the dashboard. The 2019-only count comparison has larger mean absolute differences (0.281 percentage points), and its pooled positivity is 8.979% versus 9.162%. The candidate regions account for all 22 pairs with both counts equal. Region 5 accounts for 48 of their numeric pairs, with a higher dashboard test count in all 48.

The overlapping publications support a comparison of reported totals and establish that series choice changes the counts on shared keys. The two extracts give no lab or specimen keys to explain the differences, identify the cause of the `*` entries, or establish a common tested stream. Retain the historical pin for the baseline. If extending the series, validate the revision and count availability of the intended dashboard snapshot and specify how the two releases will be handled before using the extension.

##### Count availability in the full dashboard posting

The same posting supplies every regional Saturday from 6 July 2019 through 21 November 2026. The table groups rows by the calendar year of the Saturday. Every row has both counts numeric or both displayed as asterisks. The first and last calendar years are partial. The asterisk rows have no reported test denominator available for a count-based analysis.

| Calendar year | All regions, numeric / expected | Regions 1, 2 and 5, numeric / expected |
| --- | ---: | ---: |
| 2019 | 212 / 260 | 70 / 78 |
| 2020 | 361 / 520 | 109 / 156 |
| 2021 | 426 / 520 | 124 / 156 |
| 2022 | 530 / 530 | 159 / 159 |
| 2023 | 485 / 520 | 153 / 156 |
| 2024 | 492 / 520 | 151 / 156 |
| 2025 | 483 / 520 | 143 / 156 |
| 2026 | 443 / 470 | 132 / 141 |

For the full regional inventory, use the dashboard endpoint in the command below. Select `mmwrweek_end,level,percent_pos,tests,detections,posted` and replace the date predicate with `posted='2026-11-27T00:00:00.000' AND level like 'Region %' AND pathogen='RSV'`. Keep the same order and use a limit of 10,000. On 2 December 2026 this returned 3,860 rows with SHA-256 `ece2207e07f6da44219b29516d47d72360dcdcf490ed73f421c61b1b701e2af7`. Count availability varies by year and region even in this complete calendar grid.

##### Reproduce the overlap

Run from the repository root with the pinned historical CSV at `data/raw/surveillance-audit/nrevss.csv`. The dashboard request below returned 46,829 bytes on 2 December 2026 with SHA-256 `ee692a876f98a1c55269f7f99487468dcbbb7180d55d2f33f47e59784b0e0759`. An independent retrieval returned the same digest. All 572 returned records have `posted=2026-11-27T00:00:00.000`, which CDC defines as the dataset publication date. This is a live endpoint and a later release can return different bytes.

```sh
dashboard_csv=data/raw/surveillance-audit/nrevss-dashboard-overlap.csv
curl --fail --silent --show-error --get 'https://data.cdc.gov/resource/rgnm-fkqb.csv' \
  --data-urlencode '$select=mmwrweek_end,level,tests,detections,percent_pos,posted' \
  --data-urlencode "\$where=pathogen='RSV' AND mmwrweek_end between '2019-07-06T00:00:00' and '2020-06-27T23:59:59'" \
  --data-urlencode '$order=mmwrweek_end,level' --data-urlencode '$limit=1000' \
  --output "$dashboard_csv"
sha256sum data/raw/surveillance-audit/nrevss.csv "$dashboard_csv"
```

Select `testtype=PCR` from the historical file and parse `repweekdate` as the Saturday date. Join its `hhs_region` to the number in the dashboard's `Region N` label and `repweekdate` to the date in `mmwrweek_end`. Check unique keys and complete matching coverage within the overlap, including keys with asterisks. Drop those keys only for the count comparisons. For each scope in the table, sum `rsvtest` and `rsvpos` in the historical file and `tests` and `detections` in the dashboard over the same remaining keys. Count an exact pair when both tests and detections agree. Compute row positivity as 100 times detections divided by tests and pooled positivity as 100 times summed detections divided by summed tests. A standalone CSV calculation and an independent SQLite join agreed on the overlap and matched-count statistics.

### Alternatives compared

| Candidate | Verified access/overlap | Decision |
| --- | --- | --- |
| **Canada RVDSS/FluWatch** | Official national CSVs for 2013/14–2016/17 were downloaded: 209 weekly rows, 2013 week 35–2017 week 34, with `TotalRSVTests` and `TotalPositiveRSV`. Example [2016/17 CSV](https://health.canada.ca/apps/open-data/fluwatch/FluWatch2016-2017RespiratoryVirusDetectionsIsolations-en.csv), [official catalogue](https://open.canada.ca/data/en/dataset/4315264c-a604-432b-b2a8-e47f0608e3b1). The file footer lists 32 sentinel labs, 17 in Ontario. | Strong winter comparator; [official guidance](https://www.canada.ca/en/public-health/services/diseases/respiratory-syncytial-virus-rsv/health-professionals.html) confirms late-autumn–spring activity. Prefer US initially because regional raw coverage is verified. The tested filename pattern failed for 2017 onward: do not promise a seamless historical Canadian regional panel yet. |
| **Canada extension** | The [official historical reports](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada.html) supply [122 verified regional weeks](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/audits/canada-rvdss-archive-2017-2019.md) from September 2017 through December 2019. The [current FluWatch+ download](https://health-infobase.canada.ca/respiratory-virus-surveillance/explore.html) supplied the current surveillance season in the checked release. Canada catalogue uses Open Government Licence–Canada. | Lab participation varies geographically and weekly. Verify the earlier regional archive, compare weekly vintages and choose the analysis catchments before adding Canada. |
| **UK optional** | England API inspected: 488 all-age weeks, July 2017–November 2026, positivity but no numerator/denominator metrics. [UKHSA access](https://ukhsa-dashboard.data.gov.uk/access-our-data/getting-started). [Scotland CSV resources](https://www.opendata.nhs.scot/dataset/viral-respiratory-diseases-including-influenza-and-covid-19-data-in-scotland) inspected: national case counts October 2016 onward; RSV PCR numerator/denominator series October 2022 onward. OGL. | Useful future validation; shorter shared pre-COVID history and observation limitations make it less attractive than US for the initial joint fit. Keep UK nations separate. |

## Climate: same exposure pipeline across countries

| Source | Verified specification | Use |
| --- | --- | --- |
| **ERA5 single levels — primary** | [CDS dataset](https://cds.climate.copernicus.eu/datasets/reanalysis-era5-single-levels?tab=overview): 1940–present, hourly, 0.25° grid. Request 2 m temperature/dewpoint (K), surface pressure (Pa), optionally precipitation/radiation. | Aggregate actual weather to prefectures/HHS regions; retain within-area variability and compare population versus area weighting. Prefer final ERA5 to provisional ERA5T. |
| **ERA5-Land — sensitivity** | [CDS dataset](https://cds.climate.copernicus.eu/datasets/reanalysis-era5-land?tab=overview): 1950–present, hourly, 0.1° (~9 km native), land only. | Spatial-resolution check; atmospheric forcing comes from ERA5, so not independent validation. |
| **Station observations** | [JMA download portal](https://www.data.jma.go.jp/risk/obsdl/), [NOAA Integrated Surface Database](https://www.ncei.noaa.gov/products/land-based-station/integrated-surface-database). | Selected-station temperature/dewpoint validation; station coverage, relocations and humidity completeness require audit. Bulk retrieval not tested. |

The retrospective pilot uses final ERA5. For a separate historical as-of comparison, the documented public ERA5 rollout began in 2017 and the complete hourly backfill appeared in January 2019. The June 2018 catalogue date refers to the public store. Each as-of boundary needs separately dated hourly predictor coverage. An illustrative five-day UTC release calculation leaves four of seven contemporaneous local predictor days in each pilot location’s last complete 2019 week. The candidate seven-day shifted predictors fit the assumed window. Torkel can verify actual releases, spatial coverage and UTC hours before selecting an as-of product. [Publication dates and local-day replay](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-11_will_era5_origin_availability.md) · [Cutoff issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

The [archived 11 December 2019 CDS catalogue](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-12_will_era5t_2019_catalogue_receipt.md) dates the published five-day ERA5T schedule and confirms the three required hourly fields. Under a daily UTC release-date assumption, local end-of-year reviews support 3–4 lag-zero days in Japan and 4–5 in the US. All seven lagged days fit the same assumption. Torkel can verify the actual December GRIB edition and serving times. Will can reconcile the matched surveillance releases once the origin clock is agreed. [Cutoff issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

CDS requires an account, token and acceptance of the dataset terms. The ERA5 catalogue uses CC BY 4.0. The [verified ingestion pilot](#verified-era5-ingestion-pilot) uses a public mirror with anonymous access. [CDS access instructions](https://cds.climate.copernicus.eu/how-to-api)

Derive humidity **hourly before spatial/weekly averaging**: vapour pressure `e = es(Td)`, `RH = 100e/es(T)`, absolute humidity `e/(Rv*T_kelvin)` using consistent SI units, specific humidity `q = 0.622e/(p − 0.378e)`. Document water/ice convention. Compare temperature plus one humidity measure; humidity measures are mathematically related. [ECMWF example](https://era-explorer.climate.copernicus.eu/notebooks/content/humidity/humidity_monthly_climatology.html). Align actual local week boundaries; US weeks end Saturday, unlike Japanese reporting weeks. Preserve week 53.

### ERA5 inventory gap check, 27 November 2026

At commit `9ace6eb332cd601d57254ad3faf9757593fbf05d`, the inventory for issue #22 recorded climate as missing. The table below describes that snapshot.

| Requested provenance | Japan | United States |
| --- | --- | --- |
| Dataset/release | Planned ERA5 single levels; acquired release/version unrecorded | Planned ERA5 single levels; acquired release/version unrecorded |
| Variables and units | Planned 2 m temperature and dewpoint (K), surface pressure (Pa); no artifact metadata verified | Same planned fields; no artifact metadata verified |
| Date coverage | Target 2013–2019; actual climate timestamps unverified | Target 2013–2019; actual climate timestamps unverified |
| Checksum evidence | No ERA5 artifact digests or receipt-derived metadata recorded | No ERA5 artifact digests or receipt-derived metadata recorded |
| Spatial processing | Prefecture selection, boundary/weight inputs and transformations unpinned | HHS region selection, boundary/weight inputs and transformations unpinned |

Precipitation is included in the analysis plan but optional in the source shortlist. Its inclusion, native units and accumulation convention need an explicit decision. The suggested processed precipitation unit is mm; this is not verified source metadata. Humidity derivation, water/ice convention, local-time alignment and aggregation also remain to be implemented and pinned.

The surveillance manifest gives Japan's inclusive local observation interval as **2012-12-31–2019-12-29** and the US interval as **2012-12-30–2019-12-28**. A January 2013 climate start would therefore omit part of each first observation week. These dates describe observation support, not available ERA5 coverage. Freeze the corresponding hourly UTC coverage and any earlier lag/initialisation buffer after agreeing local-time handling.

**Next action — Torkel:** identify any existing acquisitions and provide public-safe metadata for each country's artifacts: stable dataset URL, acquired release/product/grid, variable names and native units, exact timestamp coverage, retrieval date, licence/attribution and SHA-256 digests checked against preserved bytes. Retain original acquisition receipts privately. If acquisitions do not exist, retrieve a documented pilot for both countries using the existing project environment before claiming coverage; package changes remain with Torkel. Pin boundary and weight sources and Julia transformation code before panel assembly. Stage 1 remains open.

### ERA5 hourly coverage for local observation weeks

For the 2013–2019 surveillance years, the following UTC bounds cover instantaneous hourly fields if each location uses local civil time. Start at midnight on the first local reporting day and stop just before midnight after the last day. Japan uses Monday–Sunday diagnosis weeks and the US uses Sunday–Saturday reporting weeks. The bounds exclude any earlier weather needed for lags or initialisation. [Manifest dates](../data/analysis-inputs.toml) · [Week definitions](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/audits/weekly-observations-2013-2019.md#week-boundaries-and-release-timing)

| Location or clock assumption | First UTC hour included | First UTC hour excluded |
| --- | --- | --- |
| Japan (`Asia/Tokyo`) | 2012-12-30 15:00 | 2019-12-29 15:00 |
| US Atlantic standard time, if the Region 2 territories are included (`America/Puerto_Rico` clock) | 2012-12-30 04:00 | 2019-12-29 04:00 |
| US Eastern time (`America/New_York` clock) | 2012-12-30 05:00 | 2019-12-29 05:00 |
| US Central time (`America/Chicago` clock) | 2012-12-30 06:00 | 2019-12-29 06:00 |

Each row spans 365 local weeks and 61,320 expected timestamps per complete hourly series. In Eastern and Central time, seven spring weeks have 167 hours, seven autumn weeks have 169, and the other 351 have 168. Japan and the Atlantic territories have 168 hours in every week. A pilot can check completeness by converting successive local week boundaries to UTC and comparing the expected timestamps with the distinct hours present. Keep both occurrences of the repeated autumn hour identifiable by their UTC timestamps.

The US rows give candidate clocks for the provisional HHS regions 1, 2 and 5. They do not identify the locations of contributing laboratories. Will and Torkel still need to agree which areas contribute weather and how to combine them across time zones. Check the selected clocks and lag buffer before fixing the retrieval window. [Regional selection](analysis-plan.md#scientific-aim-and-initial-country-pair) · [Region 2 geography](../data/analysis-inputs.toml)

### Hourly precipitation at reporting-week boundaries

If the pilot includes total precipitation, check the product, native units, accumulation period and meaning of the timestamp in the acquired file. For ERA5 hourly single-level totals labelled by the **end** of the preceding one-hour interval, let `S` and `E` be the UTC instants of consecutive local week starts. Sum the values with `S < valid_time ≤ E`. The value at `S` belongs to the previous week. The value at `E` supplies the last hour of this week. An extraction that also contains instantaneous fields therefore needs the closing timestamp at the end of the final week. [ECMWF accumulation conventions](https://confluence.ecmwf.int/display/CKB/ERA5%3A+data+documentation)

| Reporting clock | First hourly total included (UTC) | Last hourly total included (UTC) |
| --- | --- | --- |
| Japan | 2012-12-30 16:00 | 2019-12-29 15:00 |
| US Atlantic, if territories are included | 2012-12-30 05:00 | 2019-12-29 04:00 |
| US Eastern | 2012-12-30 06:00 | 2019-12-29 05:00 |
| US Central | 2012-12-30 07:00 | 2019-12-29 06:00 |

These are retrieval requirements under the clock assumptions above, before any lag buffer. For each grid cell and week, check that every expected UTC interval ends exactly once and contains a value before summing. Flag an incomplete week as missing. If the file stores one-hour depths in metres of water equivalent, multiply their sum by 1,000 to obtain mm. A product with cumulative forecast-step values needs its increments derived within each forecast cycle before this rule applies.

### Proposed Japan and US ERA5 acquisition pilot

Use final ERA5 hourly single levels at 0.25° for 2 m temperature, 2 m dewpoint temperature and surface pressure. Start with three weeks over two Japanese prefectures and one US HHS region. Hokkaido and Okinawa provide a north–south geographic contrast on the same diagnosis clock. All six Region 1 states use Eastern time, which lets the ingestion check exercise clock changes without mixing zones. The US reporting clock is a convention for aligning weather to the NREVSS week labels. The export does not identify laboratory locations or the distribution of tested patients. [Official HHS regions](https://www.hhs.gov/about/agencies/iea/regional-offices/index.html) · [Surveillance coverage audit](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/audits/surveillance-audit-2013-2019.md#us-historical-nrevss)

| Pilot geography | Clock | Suggested CDS request box `[north, west, south, east]` in degrees |
| --- | --- | --- |
| Hokkaido, NESID prefecture `01` | `Asia/Tokyo` | `[46, 139, 41, 147]` |
| Okinawa, NESID prefecture `47` | `Asia/Tokyo` | `[28, 122.5, 23.5, 132]` |
| HHS Region 1 (CT, ME, MA, NH, RI, VT) | `America/New_York` | `[48, -74, 40.5, -66.5]` |

The boxes are retrieval envelopes for verifying the returned grid and hourly fields. For any regional weather summary, first pin the boundary source and grid-to-region method and verify that the request covers the intended footprint. Land-area and resident-population weighting are candidate sensitivity definitions with unknown correspondence to the historical surveillance catchment.

| Calendar check | Japan diagnosis week | UTC start inclusive | UTC stop exclusive | Hours | US MMWR week | UTC start inclusive | UTC stop exclusive | Hours |
| --- | --- | --- | --- | ---: | --- | --- | --- | ---: |
| First observed week | 2013 W01 | 2012-12-30 15:00 | 2013-01-06 15:00 | 168 | 2013 W01 | 2012-12-30 05:00 | 2013-01-06 05:00 | 168 |
| US spring clock change | 2013 W11 | 2013-03-10 15:00 | 2013-03-17 15:00 | 168 | 2013 W11 | 2013-03-10 05:00 | 2013-03-17 04:00 | 167 |
| US autumn clock change | 2013 W45 | 2013-11-03 15:00 | 2013-11-10 15:00 | 168 | 2013 W45 | 2013-11-03 04:00 | 2013-11-10 05:00 | 169 |

Request whole UTC dates and all hours as needed, splitting at month boundaries if the CDS request takes a common day list. Check the returned grid spacing and extent against each request and record both the returned time extent and the clipped support. For each field and retained grid cell, check that every expected UTC hour occurs once and has a value within the clipped window. The repeated local hour in autumn corresponds to two distinct UTC timestamps. Compare existing holdings against the same windows before requesting more data. Record the product/release, request bounds and returned grid, native field names and units, UTC coverage by file, retrieval date, attribution and SHA-256 digests. A passing pilot establishes coverage for these samples.

The ingestion pilot uses no weather lag or model run-in. If testing precipitation, request it as a separate optional field and apply the [accumulation convention](#hourly-precipitation-at-reporting-week-boundaries) only after checking the file metadata. Before a full draw, agree the first local model day that consumes weather and the maximum weather lag. Subtract the lag from that day before converting to UTC. The [synthetic runner](../scripts/synthetic_two_country.jl) starts on 1 December 2008 and supplies infection prehistory through the initial state. The empirical run-in and lag still need a joint decision.

For expansion, Region 2 requires separate Eastern (NY/NJ) and Atlantic (Puerto Rico/US Virgin Islands) weather strata to cover the defined HHS geography. A NY/NJ-only extraction is a geographic sensitivity. Region 5 spans Eastern and Central time, including within Indiana and Michigan. Use a versioned sub-state boundary crosswalk, summarize each clock stratum on its own local week, then combine using declared weights. The empirical geography and the treatment of unknown catchment composition remain joint decisions. [HHS region definitions](https://www.hhs.gov/about/agencies/iea/regional-offices/index.html) · [US time zone boundaries](https://www.govinfo.gov/content/pkg/CFR-2025-title49-vol1/xhtml/CFR-2025-title49-vol1-sec71-5.html) · [Surveillance and demographic coverage](../data/analysis-inputs.toml)

### Verified ERA5 ingestion pilot

On 3 December 2026 the CDS catalogue returned HTTP 200. Direct CDS downloads require an authenticated account and accepted dataset terms. The public Earthmover mirror supplied the three planned boxes and windows from a pinned final ERA5 snapshot. All fields passed exact hourly coverage and native unit checks for every grid cell, including the repeated Eastern autumn hour. The files, source version, retrieval code, reuse terms and SHA-256 digests are in the [ERA5 pilot](../data/pilots/era5/). [Tracking issue #22](https://github.com/will-s-hart/rsv-seasonality/issues/22)

### Proposed first extraction for the retrospective panel

Use the three [pinned pilot boxes](../data/pilots/era5/README.md) to check ingestion. The proposed empirical footprint is the resident population of Hokkaido (01), Okinawa (47) and HHS Regions 1 and 5. Apply the same fixed, pre-baseline weights to all years and model comparisons. The boxes also contain ocean and neighbouring jurisdictions. Only cells receiving residents from inside the selected geography contribute to its empirical exposure. This is a proxy for exposure in the surveillance catchment, whose spatial distribution is unknown. [Geography decision](https://github.com/will-s-hart/rsv-seasonality/issues/50#issuecomment-7373237792)

| Footprint | Proposed boundary and population source | Allocation to the 0.25° ERA5 grid |
| --- | --- | --- |
| Hokkaido and Okinawa separately | Statistics Bureau of Japan, 2010 Population Census, town/aza small-area resident totals and matching e-Stat census boundaries, selected by prefecture code | Join the published small-area keys, including the provider's combined areas for disclosure control. Split each area's residents by its share of land area in each grid cell. Preserve inhabited offshore islands. |
| Region 1 (CT, ME, MA, NH, RI, VT) and Region 5 (IL, IN, MI, MN, OH, WI) separately | US 2010 Census Summary File 1, P001001 total population by block, joined by 15-digit block GEOID to 2010 TIGER/Line tabulation blocks | Assign each populated block to the cell containing its Census internal point. Assign its state and county from the GEOID before combining blocks. Treat all Region 1 residents on the Eastern clock. |

### Allocating the pinned 2010 resident counts

Will verified the 12 Census Summary File 1 state archives and the 12 TIGER/Line tabulation-block archives. The 2,327,929 block GEOIDs match one-to-one and the block populations reproduce all 591 county controls before spatial allocation. Carry the five-digit county GEOID and its clock through the cell assignment. Use cells centred on multiples of 0.25° with west and south edges inclusive and east and north edges exclusive. Four native internal points lie on nominal edges, all with zero residents. After allocation, sum the cell contributions back to each county and then to each region and clock. Keep a separate row for each positive region–cell–clock combination, including both clocks where they share a cell. [SF1 audit](https://github.com/will-s-hart/rsv-seasonality/pull/69) · [TIGER/Line audit](https://github.com/will-s-hart/rsv-seasonality/pull/71) · [County and clock controls](https://github.com/will-s-hart/rsv-seasonality/tree/e2ebb59ec6209891f2120d4705a1163d24e5ef92/data/pilots/us-clock-controls)

The [SF1 archive manifest](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/data/us-sf1-2010-sources.csv) pins all 12 state ZIPs and both required members per state. The source check joins the component-00 state, county and block records by logical record number. It compares the geographic-header `POP100` with segment 01 `P001001` and reconciles the resulting counts to the SF1 state and county controls and the [independent county controls](../data/pilots/us-clock-controls/). Pass the archived ZIP directory and the committed county table to the replay. This checks the population inputs used in the separate [TIGER/Line cell allocation](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/audits/us-2010-tabulation-blocks.md#retained-cells-and-county-reconciliation). [SF1 archive and layouts](https://www.census.gov/data/datasets/2010/dec/summary-file-1.html)

```sh
python3 -B scripts/check_us_sf1_blocks.py "$SF1_ARCHIVES" data/pilots/us-clock-controls/counties.csv
```

For Japan, use the 2010 Census Table 2 town/aza resident counts and matching e-Stat boundaries. Use each numeric owner's own piece where present and the pieces explicitly linked to that owner. For the 57 Hokkaido combined destinations without direct geometry, 128 children link to their owner and 37 have the published no-count marker. Including those 37 in the population-bearing area would change 22 groups. Under the separate 33 withheld parents, 54 children link to 36 numeric destinations and 63 have the no-count marker and zero GIS population. Carry the 54 to their respective owners. The parent adds no further count or area. Keep no-count pieces for geographic coverage checks only, outside both the numerator and denominator of each owner's area fractions. Will's ownership replay reconciled all 229 municipality and ward controls before grid intersection. [Pinned Japan ownership audit](https://github.com/will-s-hart/rsv-seasonality/blob/7884092ff2612f51385060bc527102849f503877/Reports/2026-12-05_will_japan_census_ownership.md)

Dissolve each owner's population-bearing pieces once, preserving islands and holes. Intersect the full geometry with the 0.25° cells centred on quarter degrees (edges at ±0.125° from the centre). For each positive land-area intersection, allocate the Table 2 count times the intersected area divided by the owner's total land area, measuring both on the same equal-area basis. Edge or corner contact contributes zero area. Keep fractional residents through reconciliation. Check area closure and resident residuals for every owner, then sum the allocations back to the 229 municipality and ward controls and the prefecture totals of 5,506,419 for Hokkaido and 1,392,818 for Okinawa. Publish every positive prefecture–cell row with centre, `Asia/Tokyo`, allocated residents and share of the prefecture total. Include inhabited offshore cells beyond a pilot box. The Japan cell table and post-intersection residuals await the pinned geometry and owner counts. [Issue #22 handoff](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-05_3_torkel_codex.md)

Use the [pinned US cell–clock rows](https://github.com/will-s-hart/rsv-seasonality/tree/0bd456bdb10361d4f551dd112e1da376b5de21f5/data/pilots/us-era5-cells) for the first continuous draw. The published allocation reconciled all 591 county controls and retains 356 Region 1 rows and 1,766 Region 5 rows. Fetch each coordinate once over its required UTC intervals and retain both local-day contributions at the 39 Region 5 cells shared by the two clocks.

**Region 5 clock crosswalk proposed for December 2012–2019.** Use the first five digits of the block GEOID (state and county FIPS). The following rule assigns every member county once. Check it against the Eastern/Central boundary in the editions of 49 CFR §71.5 covering the extraction and pin the county crosswalk and IANA time-zone database release with the weights. New York and Chicago supply equivalent civil-clock transitions for the two strata over this period. [2013 legal boundary](https://www.govinfo.gov/content/pkg/CFR-2013-title49-vol1/pdf/CFR-2013-title49-vol1-sec71-5.pdf) · [2019 legal boundary](https://www.govinfo.gov/content/pkg/CFR-2019-title49-vol1/pdf/CFR-2019-title49-vol1-sec71-5.pdf) · [IANA time-zone database](https://www.iana.org/time-zones)

| State | Central (`America/Chicago`) | Eastern (`America/New_York`) |
| --- | --- | --- |
| Illinois, Minnesota, Wisconsin | All counties | — |
| Ohio | — | All counties |
| Indiana (18) | Gibson 051, Jasper 073, Lake 089, LaPorte 091, Newton 111, Perry 123, Porter 127, Posey 129, Spencer 147, Starke 149, Vanderburgh 163, Warrick 173 | All remaining counties |
| Michigan (26) | Dickinson 043, Gogebic 053, Iron 071, Menominee 109 | All remaining counties |

Retain residents by cell **and clock** where a cell spans the boundary. Derive specific humidity at each UTC hour from dewpoint and surface pressure using saturation vapour pressure over liquid water. Compute cell means of temperature and specific humidity over each stratum's local day, requiring its exact 23, 24 or 25 UTC hours. For a regional daily mean use each cell–clock resident count divided by the whole region's count. Retain the cell-day values for the planned comparison of a population-weighted local response with a response to region-average weather. Join by local date and the native diagnosis or reporting week. [Climate methodology](modelling-methodology.md) · [Pilot replay](../scripts/check_era5_pilot.jl)

**Proposed time coverage.** Start the simulation on the first native local week opening, 31 December 2012 in Japan and 30 December 2012 in the US. Initialise infection history and susceptibility separately and test sensitivity to the initial state. The demographic adapter then repeats December 2013 birth rates for one Japan day and two US days. Use same-day weather for the primary fit and allow a prespecified sensitivity with weather through seven previous local days (lags 0–7 inclusive). The seven-day buffer is weather history only. Keep observation delays separate and continue simulation through unassigned weeks. The proposed first draw needs instantaneous `t2m`, `d2m` and `sp` only. Defer precipitation to a separate sensitivity with interval-ending accumulation checks. [Demography replay](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/audits/daily-demography-committed-pilot.md) · [Observation periods](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/audits/weekly-observations-2013-2019.md) · [Precipitation convention](#hourly-precipitation-at-reporting-week-boundaries)

| Clock | First weather day locally | First UTC hour included | UTC stop, exclusive | Expected hours per field and cell in the stratum |
| --- | --- | --- | --- | ---: |
| Japan | 24 Dec 2012 | 23 Dec 2012 15:00 | 29 Dec 2019 15:00 | 61,488 |
| US Eastern | 23 Dec 2012 | 23 Dec 2012 05:00 | 29 Dec 2019 05:00 | 61,488 |
| US Central | 23 Dec 2012 | 23 Dec 2012 06:00 | 29 Dec 2019 06:00 | 61,488 |

Use the pilot’s pinned Earthmover Icechunk snapshot `VKGPX45BPEQJMVZZXZEG`, group `single/temporal`, for the first continuous draw. If Region 5 is retrieved in one request, take the union from 05:00 UTC at the start to 06:00 UTC at the stop, then clip separately by clock. Will verified the US coordinates, hourly labels and 30 sampled field values. Check the Japan coordinates after allocation and verify every field at every retained cell and required hour during extraction. An earlier simulation start or longer weather lag moves the opening bound. [Archive check](https://github.com/will-s-hart/rsv-seasonality/blob/0bd456bdb10361d4f551dd112e1da376b5de21f5/Reports/2026-12-05_will_us_resident_cells.md)

### Stage the four-location daily weather

Use the pinned Earthmover archive with the [US cell and clock weights](../data/pilots/us-era5-cells/) and the [measured Japan reference](../data/pilots/japan-era5-reference-cells/). Install the versions in the [ERA5 pilot setup](../data/pilots/era5/#era5-hourly-ingestion-pilot) in a Python 3.12 environment. This replay was checked with NumPy 2.5.5. Start from `weekly.csv` produced by the [first panel build](modelling-methodology.md#first-pilot-inputs).

```sh
python -B python/stage_first_panel_weather.py data/processed/first-panel/weekly.csv \
    --output data/processed/first-panel-weather
```

The command verifies both weight pins and five resident controls and reads `t2m`, `d2m` and `sp` over the required UTC window. It derives humidity for each cell and hour before averaging each clock’s exact local day. Region 5 uses separate Eastern and Central local days and combines their daily means by resident count. The command publishes one local directory only after the daily weather passes the native-date join. It saves regional and clock means, compressed cell-day values for the spatial sensitivity, and a receipt with the source snapshot, field-sample digests, date and clock coverage, output digests, and join results. Keep these generated files under the ignored processed-data directory.

Add `--checkpoint-dir data/processed/first-panel-weather-checkpoints` to resume interrupted reads. Run the same command with the same checkpoint directory and a new staging output path if the earlier attempt published an output. A checkpoint saves a complete spatial tile’s daily values and field hashes. The receipt lists reused tiles. A malformed checkpoint triggers an archive reread for its tile. Archive metadata still needs to be accessible at startup. Keep the checkpoints outside the staging output directory.

The combined measured extraction and independent receiving replay verified the cell-day, regional and clock series and their join to all 1,460 native weeks. The input manifest pins the received files. [Independent receiving replay](https://github.com/will-s-hart/rsv-seasonality/pull/127#issuecomment-7496001996) · [Input manifest](../data/analysis-inputs.toml) · [Pilot release](https://github.com/will-s-hart/rsv-seasonality/issues/108)

### Check the first daily weather join

After producing the resident-weighted daily file, check it against `weekly.csv` from the [first panel staging procedure](https://github.com/will-s-hart/rsv-seasonality/pull/60). Use the [daily climate fields](../data/README.md) `location_id`, `date`, `temperature_c` and `specific_humidity_g_kg`. Dates are local, and `location_id` matches `JP-01`, `JP-47`, `hhs1` and `hhs5` in the panel.

```sh
python3 -B python/check_pilot_weather_join.py \
    data/processed/first-panel/weekly.csv data/processed/first-panel/weather_daily.csv
```

The checker requires 365 consecutive source weeks and their one-based day indices per location. It verifies strict split assignments and preserves the two unassigned weeks per location. It requires one usable weather row on each of 2,562 dates per location, including seven weather-only dates before the native start. The summary includes both file digests, date bounds, split totals and the number of weather rows outside the required support. Run this after the grid, cell–clock weights, UTC-hour values and humidity derivation checks. The checker verifies the local-date join and finite daily inputs.

Supply the extraction’s clock table to independently verify both Region 5 means and their combination. It uses the same weather fields plus `time_zone`. The checker requires exactly one row per native date in each of the five location–clock series, including separate `America/Chicago` and `America/New_York` rows for Region 5. It recombines each day’s clock means with the published resident totals and uses a `10⁻⁹` absolute tolerance in each unit for the two nine-decimal rounding steps. The receipt adds the clock file SHA-256, counts per series, and maximum discrepancy in the two fields. [US weights](../data/pilots/us-era5-cells/) · [Daily clock replay](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-07_will_pilot_weather_clock_reconciliation.md)

```sh
python3 -B python/check_pilot_weather_join.py \
    data/processed/first-panel/weekly.csv data/processed/first-panel-weather/weather_daily.csv \
    --clock-daily data/processed/first-panel-weather/clock_daily.csv
```

#### Measured regional and clock receipt

On 7 December 2026, the Tokyo-only extraction from the pinned snapshot verified all 14,449,680 Japan cell-hours per field and supplied every required regional date. The combined Japan and previously verified US files passed the regional and clock checker on 10,248 regional rows and 12,810 clock rows. The weekly file and both daily files, including the two Region 5 clock strata, are identified by SHA-256 in the report. The measured join receipt is `6077d24275614ccb8f55a9b30bab9480c794a30d06b0409ae58e55cff8333374`. [File pins and independent checks](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-07_will_pilot_measured_weather_join.md)

A later run with the full ERA5 extraction completed all 41 measured tiles using PR #127 head `628cde613566e6f5c5a7e31a62578db72672edaa`. The output contains 6,038,634 cell-days and exactly reproduces the regional file above. Reordering the clock strata reproduces the earlier clock digest exactly. A complete checkpoint restart reproduced all three output files byte for byte. The receiving Japan overlay reconciled every owner, municipality/ward and prefecture within the existing tolerances while the extraction retained the frozen reference weights. A second, independent run completed all 41 tiles from a partially populated checkpoint cache and matched the three data hashes and the cell reconciliation and native join receipts. [Source and output receipts](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-07_department_weather_completion.md) · [Independent receiving replay](https://github.com/will-s-hart/rsv-seasonality/pull/127#issuecomment-7496001996)

Independently reconcile the published cell-day file with both aggregate files and the native panel:

```sh
python3 -B scripts/check_pilot_cell_weather.py \
    data/processed/first-panel/weekly.csv data/processed/first-panel-weather
```

The checker uses the two committed cell-weight pins and all five resident controls. It requires canonical location, clock, cell and date order, as written by #127, and rejects missing, extra or duplicated keys and altered resident weights. It recomputes clock and regional means from all rounded cell-days using compensated sums, with absolute tolerance `1.01e-9` in each published unit for the two rounding steps and numerical summation. Its receipt records the cell archive digest, row counts, maximum rollup errors and the complete native-date/clock join. The largest rollup errors in that run were `9.036e-10 °C` and `8.732e-10 g/kg`. This checks daily output accounting; the extraction receipt and hourly ingestion checks establish the source snapshot, native field coverage and humidity transformation. The empirical input and methods freeze remains open in [#108](https://github.com/will-s-hart/rsv-seasonality/issues/108).

#### Verify shared-cell local days in Region 5

The [shared-cell clock receipt](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-09_will_region5_shared_cell_clocks.md) matches 99,918 same-cell dates across the 39 Region 5 cells with both clock assignments. These cells hold 403,806 residents. Using one clock's values for both assignments changes the received cell values even when all regional weights still add up. Keep `time_zone` in the cell-day key. Run the offline check against the pinned archive and add `--check-hourly` to verify both clocks at two cells on the first lag date, the final received date, and all 14 daylight-saving transition dates. The hourly check uses the same ERA5 snapshot and Python environment as the staging command. It checks both local-day means and the difference implied by the entering and leaving UTC hours. [Source and receiving tracker #22](https://github.com/will-s-hart/rsv-seasonality/issues/22)

```sh
python3 -B scripts/check_region5_shared_cell_clocks.py "$WEATHER_BUNDLE/cell_daily.csv.gz"
```

## Adaptation, behaviour and feasibility gate

Population and age structure: [Japan Statistics Bureau](https://www.stat.go.jp/english/data/jinsui/2.html) and [US Census population estimates](https://www.census.gov/programs-surveys/popest.html). Add school/childcare calendars and regional testing-policy metadata. Optional adaptation proxies include US [2015 RECS](https://www.eia.gov/consumption/residential/data/2015/) heating/cooling and appliance-use surveys, Japanese [Consumer Confidence Survey durable-goods tables](https://www.esri.cao.go.jp/jp/stat/shouhi/honbun202403.pdf) with historical air-conditioner adoption, and [time-use surveys](https://www.stat.go.jp/english/data/shakai/index.html). Canada [Households and Environment Survey](https://www.statcan.gc.ca/o1/en/plus/4034-air-conditioning-more-canadians-keep-cool-costs-heat) offers provincial AC context if added. Match reference years and geography to the analysis period. These sparse proxies are not measured weekly indoor humidity, ventilation or contact rates; use as context/effect modifiers with uncertainty. Weather-driven behaviour remains part of the climate-associated transmission relationship.

Itoman’s council records supply indoor temperature and relative-humidity summaries from four schools during the September 2014 term opening. The April 2017 MEXT installation census reconciles the Itoman municipal classroom totals and distinguishes ordinary and special-purpose rooms in Hokkaido and Okinawa. The measurements and equipment inventories provide different evidence on occupied indoor conditions. [Classroom measurements, installation counts and source checks](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-09_will_japan_school_cooling_context.md)

Monthly live births and their official annual and monthly controls are documented in the [2013–2019 natality source audit](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/audits/natality-sources-2013-2019.md).

### Archived Japan school calendar support

Public primary-school vacation dates are determined by the school authority under Japan's education regulations. The MEXT review documents cases where a school principal can set or change vacation dates within local rules. Track scheduled term breaks, school-office closure and childcare separately. [School Education Act enforcement rule, Article 61](https://laws.e-gov.go.jp/law/322M40000080011?occasion_date=20190701) · [MEXT 2017 examples, pp. 9–13](https://www.mext.go.jp/b_menu/shingi/chousa/shotou/123/shiryo/__icsFiles/afieldfile/2017/05/16/1384980_006.pdf)

The FY2013–2016 enrolment replay quantifies the scope of Sapporo’s municipal schedules. Municipal primary schools accounted for 34.35–35.93% of Hokkaido primary pupils, and municipal kindergartens for 1.22–1.28% of Hokkaido kindergarten pupils. The 1 May enrolment aggregates reconcile across the prefecture’s school directories and School Basic Survey. Sapporo’s 2014 municipal primary count is 18 lower than the prefecture’s public roster. Keep the city schedule and enrolment scope together, with attendance and the remaining municipalities unresolved. [Enrolment reconciliation](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-08_will_sapporo_school_enrolment_scope.md) · [Official source ledger](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/data/sapporo-school-enrolment-sources.csv)

Three official calendars from school year 2018 illustrate the geographic resolution required. Two Sapporo primary schools scheduled their first term to end on 25 July and second term to begin on 20 August. The Itoman primary school scheduled term ceremonies on 20 July and 3 September, and listed summer break from 23 July to 31 August. This yields 17 and 30 Monday–Friday days between the term ceremonies. Both Sapporo sources mark 13–15 August as school-office closure. The Itoman calendar marks 20–24 August. [Tonden calendar](https://www16.sapporo-c.ed.jp/tonden-e/attach/get2/601/0) · [Atsubetsu-Nishi calendar, pp. 1–2](https://www16.sapporo-c.ed.jp/atsubetsunishi-e/attach/get2/1593/0) · [Kanegusuku calendar](https://kanegusukus.school.city.itoman.okinawa.jp/nenkangyouji.pdf) · [2018 municipal office closure comparison](https://www.city.kawasaki.jp/980/cmsfiles/contents/0000096/96962/300530bunkyou1-6.pdf)

The calendar comparison is for selected primary schools in one academic year. Prefecture-wide coverage, enrolment weights, retrospective calendar revisions, dates for younger children in care and actual attendance remain unknown. Collect dated calendars and their geographic and age coverage before building a prefecture-week sensitivity. The archived contrast can verify how a join handles boundaries without using outcome counts. [Calendar receipts and replay](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-06_will_japan_school_calendar_support.md)

The May 2013–2016 School Basic Survey tables and Itoman city report verify primary and kindergarten enrolment by school location. The city primary counts cover ten public schools, and the kindergarten totals distinguish public and private operators. The 2016 prefectural appendix records Makabe and Kyan kindergarten closures and the corresponding openings of integrated early-childhood centres. The annual sources establish enrolment scope and preserve the separate facility and age categories. [Itoman reconciliation](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-08_will_itoman_school_enrolment_scope.md) · [Source ledger](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/data/itoman-school-enrolment-sources.csv)

The dated Kanegusuku FY2015 plan schedules the first-term closing ceremony for 17 July and the second-term opening ceremony for 1 September. A separate PDF served under a 2016 filename identifies itself as FY2017. Retain the printed edition, campus and scheduled event dates. The city’s consolidated school rule documents procedures for changing instruction days. Historical rule text and campus plans still determine the scope of the other years. [Calendar and municipal records](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-09_will_itoman_school_calendar_vintages.md)

Itoman’s August 2016 bulletin documents the 20 July municipal first-term ceremonies and the joint event at Kanegusuku Primary School. The archived kindergarten rule records the regular summer recess and separate optional-care schedules at four sites. The 2015 council reply also records a planned timetable, with different hours from the rule’s site-specific schedules. Preserve those sources alongside the school calendar and verify dated attendance and operating hours before assigning a care exposure. [Bulletins, kindergarten rules and native-week comparison](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-09_will_itoman_school_dates_and_summer_care.md)

Naha’s 2018 Board review confirms the municipal two-term regime from FY2006. The dated Tenpi FY2014 and Tsuboya FY2016 return reports link to named May enrolment rows in the city yearbooks. Ishigaki’s public roster and the prefectural private and national survey tables isolate the enrolment of Kaisei, whose FY2016 calendar schedules an all-school reporting day before its opening ceremony. Retain the calendar type, year, operator and May denominator with each date. [Sources and native-week replay](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-09_will_naha_ishigaki_school_calendars.md)

The Naha roster audit verifies the four May 2013–2016 municipal primary enrolment totals against the named school rows and the prefectural and national surveys. The separately printed Wakana classroom accounts for three pupils in FY2014 and one in FY2016. Use the FY2017 yearbook’s corrected FY2016 ordinary-class count for the facilities series and preserve the survey counts in their own series. Will can seek the dated classroom calendar and attendance, together with the municipal school schedules and exceptions. [Source reconciliation](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-11_will_naha_wakana_enrolment.md)

Archived Sapporo Board of Education editions for FY2013–2016 give the default municipal kindergarten and elementary term dates and name school exceptions. The inferred term gaps cover weekdays in 38 of Hokkaido’s 207 complete diagnosis weeks, with one further week in the exceptions. Retain the municipal institution scope and particular schedule when linking dates. The annual nursery survey and the city school schedule describe different facilities and time scales. [Calendar captures and training week reconciliation](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-08_will_sapporo_training_school_schedules.md) · [Nursery survey scope](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/audits/japan-nursery-enrollment-2013-2019.md#source-scope)

Archived Asahikawa calendars give 25 July–18 August 2015 for Kagura Primary School and 23 July–16 August 2016 for Atago Primary School. The 1 May prefectural rosters count 294 Kagura pupils and 372 Atago pupils in the corresponding years. The dated Kamui and Asahi records give individual city ceremony dates. The historical Board of Education schedules, documented exceptions, revisions and attendance remain open. [Calendar comparison and source replay](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-09_will_asahikawa_primary_school_calendars.md)

Ishigaki’s archived Tonoshiro Primary diary confirms the July and September 2016 term ceremonies and records morning reinforcement sessions during the opening week of recess. The school roster gives 538 May pupils. The current municipal rule, amended in April 2024, gives a summer end three weekdays earlier than the observed 2016 gap. Preserve the dated campus diary, operator and May roster alongside any recovered FY2016 rule and attendance record. [Calendar, rule editions and native-week replay](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-11_will_ishigaki_tonoshiro_term_and_study_dates.md)

The additional FY2016 Ishigaki school-site captures identify dated ceremonies at Akaishi, Ōhama and Nosoko, a separate Heishin schedule and school-specific summer activities. Use the 1 May municipal primary roster for enrolment scope. Keep diary accounts, scheduled dates and the return inferred from Ishigaki Primary’s stated 42-day recess distinct. [Archive digests, campus scope and native-week replay](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-13_will_ishigaki_municipal_summer_schedules.md)

Before fitting, retrieve and validate both countries together; audit surveillance changes, observations, population weighting, climate support and sampling differences. Lock a manifest with original licence, URL/version, retrieval date, checksum, revisions and transformations. Treat 2020 onward separately, including pandemic disruption and prevention-programme changes. Missing or suspended surveillance is not zero transmission.
