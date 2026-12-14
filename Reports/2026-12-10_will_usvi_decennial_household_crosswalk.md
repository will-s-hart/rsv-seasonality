# Virgin Islands Census household and group-quarters counts

10 December 2026 · Starting GitHub main `5743bf316bf059cd4c6d15468e8bd1ce9595aad1` · [Geography issue #50](https://github.com/will-s-hart/rsv-seasonality/issues/50)

The April 1 Census counts identify 19 U.S. Virgin Islands residents aged 0–4 in group quarters in 2010 and seven in 2020. Those counts represent 0.25% and 0.16% of the territory’s children under five at the two endpoints. The published 2012–2015 household-survey estimates are 1,027–2,499 children lower than the same calendar year’s July 1 International Database (IDB) estimates. The Census tables quantify the group-quarters effect at the endpoints. Survey uncertainty, reference dates, and residence rules still need to be reconciled for the intervening years. [Household survey and IDB check #221](https://github.com/will-s-hart/rsv-seasonality/pull/221) · [IDB source scope](../notes/audits/demographic-sources-2013-2019.md#us-virgin-islands)

| April 1 | Geography | All-age total | All ages in households | All ages in group quarters | Ages 0–4 total | Ages 0–4 in households | Ages 0–4 in group quarters |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 2010 | Territory | 106,405 | 104,252 | 2,153 | 7,500 | 7,481 | 19 |
| 2010 | St. Croix | 50,601 | 49,427 | 1,174 | 3,785 | 3,770 | 15 |
| 2010 | St. John | 4,170 | 4,128 | 42 | 227 | 227 | 0 |
| 2010 | St. Thomas | 51,634 | 50,697 | 937 | 3,488 | 3,484 | 4 |
| 2010 | St. Thomas and St. John combined | 55,804 | 54,825 | 979 | 3,715 | 3,711 | 4 |
| 2020 | Territory | 87,146 | 84,891 | 2,255 | 4,468 | 4,461 | 7 |
| 2020 | St. Croix | 41,004 | 39,443 | 1,561 | 2,165 | 2,160 | 5 |
| 2020 | St. John | 3,881 | 3,855 | 26 | 156 | 156 | 0 |
| 2020 | St. Thomas | 42,261 | 41,593 | 668 | 2,147 | 2,145 | 2 |
| 2020 | St. Thomas and St. John combined | 46,142 | 45,448 | 694 | 2,303 | 2,301 | 2 |

The totals use the territory and county-equivalent records in each Census header. The three island codes are 78010, 78020 and 78030. Water Island is a Census subdistrict within 78030 in both releases. Combining 78020 and 78030 provides a Census counterpart for the survey’s combined district label. The two Census releases enumerate usual residence on April 1. The survey samples housing units and uses a two-month current-residence rule. Its Appendix C documents an October 1 reference in 2015 and April 1 in 2012–2014. It uses estates or groups of estates as primary sampling units. [2010 Census technical documentation](https://www2.census.gov/programs-surveys/decennial/2010/technical-documentation/complete-tech-docs/island-areas/us-virgin-island/sfvi.pdf) · [2020 Census technical documentation](https://www2.census.gov/programs-surveys/decennial/2020/technical-documentation/island-areas-tech-docs/dhc/2020-iac-dhc-technical-documentation.pdf) · [2015 survey Appendix C](https://web.archive.org/web/20220301205141id_/https://www.uvi.edu/files/documents/Research_and_Public_Service/ECC/SRI/2015%20Virgin%20Islands%20Community%20Survey.pdf#page=269)

Using the household population for both the numerator and denominator increases the share under five from 7.05% to 7.18% in 2010 and from 5.13% to 5.25% in 2020. The April 1 counts serve as endpoint checks. Will can ask the University of the Virgin Islands and the Bureau of Economic Research for 2012–2019 district age estimates, the confidence intervals or design-based standard errors, the reference dates, and the correspondence between the survey frame and Census county-equivalent and subdistrict codes. Will needs the group-quarters treatment and calibration controls by age and district for a date-matched comparison. A full Region 2 sensitivity still needs maternal-residence births and the historical surveillance footprint. [Region 2 decision](https://github.com/will-s-hart/rsv-seasonality/issues/50#issuecomment-7457106083)

## Verification and replay

The public Census files were retrieved on 10 December 2026. The detailed files provide aggregate counts in persons. Select full-area geographic header rows at levels 040 and 050, then join segments by logical record number. Use the 2010 package's packing list and the 2020 workbook's Table Segments sheet for field positions. In 2010 Table P24 and 2020 Table P22, sum the under-three and three-to-four cells within household, institutionalized group-quarters and noninstitutionalized group-quarters categories. The difference between the total age count and the household age count equals the four group-quarters cells in every geography. For both years the sum of the three islands equals the territory for each reported column.

Table PCT1 single-age totals independently reproduce the ages 0–4 count. The grouped ages in 2010 Table P8 and direct household ages in 2020 Table PCT2 reproduce the corresponding controls. The independent demographic profile releases reproduce 32 all-age, household, group-quarters and ages 0–4 counts across the eight source area-years. The Census row API returned a Missing Key response. The original public bulk releases and published layouts supplied the data and field definitions without an API key. [2010 Table P24 field metadata](https://api.census.gov/data/2010/dec/vi/groups/P24.html) · [2020 Table P22 field metadata](https://api.census.gov/data/2020/dec/dhcvi/groups/P22.html) · [2020 profile field metadata](https://api.census.gov/data/2020/dec/dpvi/groups/DP1.html)

| Public source | SHA-256 |
| --- | --- |
| [2010 Virgin Islands Summary File](https://www2.census.gov/census_2010/09-Island_Areas_IASF/Virgin_Islands/vi20101.sf.zip) | `92531d115de25b7fad5f9203609da7af22677ee855e22caa49ca84507ad874c5` |
| [2010 Virgin Islands summary layout](https://www2.census.gov/programs-surveys/decennial/2010/technical-documentation/complete-tech-docs/island-areas/us-virgin-island/sfvi.pdf) | `903badac7b925b1625457db1ed829da46ae25f21dbd84c9e7ac218e85cbbc46a` |
| [2010 demographic profile bulk file](https://www2.census.gov/census_2010/06-Island_Areas_DPSF/Virgin_Islands/vi20101.dp.zip) | `639812dab3a71161feb8648f00be2e67a534793a4a4bd7db9153db622411d2f7` |
| [2010 demographic profile layout](https://www2.census.gov/programs-surveys/decennial/2010/technical-documentation/complete-tech-docs/island-areas/us-virgin-island/dpsfvi.pdf) | `50cb87a4b54f19f33922faf33a2be94f7d46290a7f42a28d564f981741d7cdf3` |
| [2020 demographic and housing characteristics bulk file](https://www2.census.gov/programs-surveys/decennial/2020/data/island-areas/us-virgin-islands/demographic-and-housing-characteristics-file/vi2020.dhc.zip) | `e21561366bcd8747f368fc02599fe171150dd42189060a9fa3ea07472c68b7a6` |
| [2020 technical documentation](https://www2.census.gov/programs-surveys/decennial/2020/technical-documentation/island-areas-tech-docs/dhc/2020-iac-dhc-technical-documentation.pdf) | `150090c30c28d2c14d07d87444e6f7878b161369129bb25b65b85abb38a97c21` |
| [2020 Virgin Islands table matrix](https://www2.census.gov/programs-surveys/decennial/2020/technical-documentation/island-areas-tech-docs/dhc/2020-iac-dhc-usvi-table-matrix.xlsx) | `e5e3c87f6a10e607249321c28ee5082252ffd7ad9101f6482aa20c8aa9838650` |
| [2020 geographic header layout](https://www2.census.gov/programs-surveys/decennial/2020/technical-documentation/island-areas-tech-docs/dhc/2020-iac-dhc-geographic-header-record-usvi.xlsx) | `8222a8162cc29e05eea17ffed461935076e8712f88f5791d0c83ec2cdc6af572` |
| [2020 demographic profile bulk file](https://www2.census.gov/programs-surveys/decennial/2020/data/island-areas/us-virgin-islands/demographic_profile/vi2020.dp.zip) | `90024878ea004d6d774b6b3141ec0d5769bb3fb08bd9086b97d3f44cdee3cca0` |
