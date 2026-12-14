# Virgin Islands Census age counts and the natality gaps

13 December 2026 · Starting GitHub main `7af52934429bc93e5bd643bc5b353468cad0d409` · [Geography issue #50](https://github.com/will-s-hart/rsv-seasonality/issues/50)

The April 1, 2020 Census counted 943 Virgin Islands residents aged four. The public NCHS territorial files record 1,330–1,359 births to mothers recorded as Virgin Islands residents in the corresponding April 2, 2015 through April 1, 2016 birth window, allowing for the undisclosed days of month. The Census count is 387–416 lower. Census counts use usual residence at enumeration. NCHS records maternal residence at birth and the public territorial files omit deliveries in the 50 states and DC. Mortality, moves, coverage and age allocation can also contribute to the difference. [Census age definition, PDF p. 78](https://www2.census.gov/programs-surveys/decennial/2020/technical-documentation/island-areas-tech-docs/dhc/2020-iac-dhc-technical-documentation.pdf#page=78) · [Territorial natality replay](../notes/audits/territorial-natality-2013-2019.md)

| Age on April 1, 2020 | Birth window, inclusive | Census residents | NCHS territorial files, births to USVI residents | Months with USVI occurrence coverage in that window |
| ---: | --- | ---: | ---: | --- |
| 4 | Apr 2, 2015–Apr 1, 2016 | 943 | 1,330–1,359 | Both annual files cover all months |
| 3 | Apr 2, 2016–Apr 1, 2017 | 834 | 843–859 | 2016 portion only |
| 2 | Apr 2, 2017–Apr 1, 2018 | 860 | 5 | None |
| 1 | Apr 2, 2018–Apr 1, 2019 | 868 | 3 | None |
| 0 | Apr 2, 2019–Apr 1, 2020 | 963 | 240–257 | 2020 portion only |

For age three, the records available from the territorial files already exceed the Census count by at least nine, with the 2017 local occurrences still missing. The five and three entries in the age-two and age-one rows are Puerto Rico deliveries. The 2020 resumption supplies part of the age-zero window. The five incomplete maternal-residence years remain unavailable. [2017–2019 source coverage](../notes/audits/territorial-natality-2013-2019.md) · [2020 federal resumption](2026-12-11_will_usvi_residence_resumption_controls.md)

## St. Thomas and St. John district comparison

The district comparison ranks the same two age cohorts differently in the two sources. The February 2019 Community Needs Assessment records 607–697 district births in the age-three window and 466–551 in the age-two window. The Census has 426 residents aged three and 435 aged two in St. Thomas and St. John combined. The monthly assessment does not specify whether the district is assigned by maternal residence or place of birth. The Census combines the two county equivalents, with Water Island in St. Thomas. [Assessment Table 2.5, PDF p. 84](https://cfvi.net/wp-content/uploads/2026/10/CFVI-CERC-Community-Needs-Assessment-E-Report_February-2019_Bookmarked.pdf#page=84) · [District geography](2026-12-10_will_usvi_decennial_household_crosswalk.md)

| Age on April 1, 2020 | St. Croix | St. John | St. Thomas | St. Thomas and St. John combined | District assessment births in corresponding window |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 4 | 503 | 18 | 422 | 440 | 683–783 |
| 3 | 408 | 38 | 388 | 426 | 607–697 |
| 2 | 425 | 26 | 409 | 435 | 466–551 |
| 1 | 389 | 31 | 448 | 479 | — |
| 0 | 440 | 43 | 480 | 523 | — |

Will can use the single-age Census counts as a population endpoint. For natality, request aggregate birth-month counts separately by maternal residence, occurrence jurisdiction and district, with off-island and late submissions identified. Ask the registrar which district definition was applied to Table 2.5 and, if comparing these exact Census birth windows, request a separate aggregate for April 1. [Existing registrar request](2026-12-09_will_usvi_birth_registration_provenance.md) · [Geography issue #50](https://github.com/will-s-hart/rsv-seasonality/issues/50)

## Verification and reproduction

Read the Census ZIP geographic header at summary levels 040 and 050 and match geographic IDs `0400000US78`, `0500000US78010`, `0500000US78020` and `0500000US78030`. Join segment 19 by the logical record number. Its first table, PCT1, gives the five youngest ages in workbook fields `PCT0010003`–`PCT0010007` for males and `PCT0010107`–`PCT0010111` for females. A spreadsheet-matrix parse and direct field extraction agreed on all 40 age-by-sex cells. Each territory age-by-sex count equals the sum of the three islands. The same four age-0–4 totals reproduce via P8, and subtracting the PCT2 household totals gives seven, five, zero and two children in group quarters. [Workbook matrix and field order](https://www2.census.gov/programs-surveys/decennial/2020/technical-documentation/island-areas-tech-docs/dhc/2020-iac-dhc-usvi-table-matrix.xlsx) · [PCT1 metadata](https://api.census.gov/data/2020/dec/dhcvi/groups/PCT1.html)

Verify the federal ZIPs and 2015 decoded member against the existing pins. Retain records with `MRTERR=VI` at one-based positions 89–90. Group by birth year and month (positions 9–14), day of week (position 23, Sunday is 1) and occurrence territory (positions 24–25). Python and AWK agreed on all grouped counts. For each birth window, begin with April–December from the first year plus January–March from the second. For the lower endpoint subtract first-year April records whose weekday matches April 1 of that year. For the upper endpoint add second-year April records whose weekday matches its April 1. For the age-four window the nominal count is 1,343, with 13 possible first-day exclusions and 16 possible last-day additions. Apply the same calculation to Table 2.5, allowing up to the entire April monthly count at each endpoint because no weekday breakdown is published. Poppler and PyMuPDF agreed on all 48 monthly district cells. [Federal ZIP and decoded-file pins](../data/natality-sources.toml) · [2020 federal ZIP pin](2026-12-11_will_usvi_residence_resumption_controls.md#source-verification) · [2015 layout](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/natality/UserGuide2015.pdf) · [2016 layout](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/natality/UserGuide2016.pdf)

| Retrieved public source | SHA-256 |
| --- | --- |
| [Census 2020 Virgin Islands DHC bulk ZIP](https://www2.census.gov/programs-surveys/decennial/2020/data/island-areas/us-virgin-islands/demographic-and-housing-characteristics-file/vi2020.dhc.zip) | `e21561366bcd8747f368fc02599fe171150dd42189060a9fa3ea07472c68b7a6` |
| [Census DHC table matrix workbook](https://www2.census.gov/programs-surveys/decennial/2020/technical-documentation/island-areas-tech-docs/dhc/2020-iac-dhc-usvi-table-matrix.xlsx) | `e5e3c87f6a10e607249321c28ee5082252ffd7ad9101f6482aa20c8aa9838650` |
| [Census DHC geographic header layout](https://www2.census.gov/programs-surveys/decennial/2020/technical-documentation/island-areas-tech-docs/dhc/2020-iac-dhc-geographic-header-record-usvi.xlsx) | `8222a8162cc29e05eea17ffed461935076e8712f88f5791d0c83ec2cdc6af572` |
| [Census DHC technical documentation](https://www2.census.gov/programs-surveys/decennial/2020/technical-documentation/island-areas-tech-docs/dhc/2020-iac-dhc-technical-documentation.pdf) | `150090c30c28d2c14d07d87444e6f7878b161369129bb25b65b85abb38a97c21` |
| [February 2019 Community Needs Assessment](https://cfvi.net/wp-content/uploads/2026/10/CFVI-CERC-Community-Needs-Assessment-E-Report_February-2019_Bookmarked.pdf) | `4bf51a304a594ce599cd75a3c4422811d7da29f268c63c397fd86adcc4c7450f` |
