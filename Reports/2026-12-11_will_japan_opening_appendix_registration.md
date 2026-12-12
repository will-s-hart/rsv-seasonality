# Japan’s opening birth appendix and late registrations

11 December 2026 · Will · Starting main `22e7bc4b6d3038052fcd9f17e03a7b376ab1f647` · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

Hokkaido’s 2012 foreign-birth appendix records include 98 marital births out of 101, and Okinawa’s include 87 out of 95. The separate national late-report tables identify another 79 birth records with event year 2012 across the 2013–2020 editions. They give no birth month or prefecture. The [published bounds for the 2012 December opening input](2026-12-11_will_japan_opening_birth_coverage.md) still apply to the current-year appendix. [2012 final appendix catalogue](https://www.e-stat.go.jp/stat-search/files?page=1&layout=datalist&cycle=7&year=20120&toukei=00450011&tstat=000001028897&tclass1=000001053058&tclass2=000001053061&tclass3=000001053071) · [2012 survey conventions](https://www.mhlw.go.jp/toukei/saikin/hw/jinkou/kakutei12/dl/01_tyo.pdf)

| Area | 2012 appendix total | Marital births | Nonmarital births by difference |
| --- | ---: | ---: | ---: |
| National | 13,484 | 11,212 | 2,272 |
| Hokkaido | 101 | 98 | 3 |
| Okinawa | 95 | 87 | 8 |

The five current-year birth tables in the checked catalogue all show an update date of 20 April 2021. Table 1 gives the national marital count by both parents’ nationalities and Table 3 gives marital births by paternal nationality and prefecture. Table 2 gives all appendix births by month, sex and maternal nationality, Table 4 gives annual prefecture counts by maternal nationality, and Table 5 gives national maternal ages and nationalities. These tables leave the month-by-prefecture cells unavailable. The marital and full prefecture totals each reconcile to their respective national table across 47 prefectures and the foreign-address row. The 21 city reprints overlap the prefectures. [Appendix definition and national annual control](https://www.mhlw.go.jp/toukei/saikin/hw/jinkou/kakutei12/dl/12_betu.pdf)

| Reporting edition | Births separately identified as occurring in 2012 | Male | Female |
| --- | ---: | ---: | ---: |
| 2013 | 57 | 30 | 27 |
| 2014 | 9 | 3 | 6 |
| 2015 | 3 | 1 | 2 |
| 2016 | 2 | 2 | 0 |
| 2017 | 4 | 3 | 1 |
| 2018 | 0 | 0 | 0 |
| 2019 | 4 | 2 | 2 |
| 2020 | 0 | 0 | 0 |
| Total of exact 2012 columns | 79 | 41 | 38 |

The 2021 edition reports 11 births in a single 2012-or-earlier category. Those 11 leave the exact contribution from 2012 unidentified. The 2017 table identifies itself as revised after the ministry’s 2019 announcement of omitted prefectural reports. These late-release controls establish separately tabulated records by event year. Use their own reporting editions and preserve that separation from the 2012 monthly and spatial margins. [Recalculation history](https://www.mhlw.go.jp/toukei/list/81-1a.html)

## Request the same-vintage aggregate

The ministry’s standard custom birth tabulation lists 2012 among the eligible years and lists birth month and child’s prefecture of address. Its birth specification requires at least one Japanese parent. Its classification list offers the parental nationality variables as Japanese or foreign, for marital births only. The published scope therefore excludes the appendix records needed here. [Custom tabulation specification, section 2](https://www.mhlw.go.jp/toukei/itaku/dl/order_03.pdf) · [Birth-variable classification](https://www.mhlw.go.jp/toukei/itaku/dl/order_04.pdf)

Will can ask the Vital Statistics annual births desk whether it can publish an aggregate under the final 2012 appendix definition. Request the count by birth month, child’s prefecture of address and maternal nationality for Hokkaido and Okinawa, with marital coverage confirmed and separate controls for foreign addresses and prior-year reports. If detailed cells are unavailable, request the two December counts for the full appendix universe and their annual totals. Confirm the applicable final revision and how late registrations enter it before using any adjustment. [Official annual births contact, extension 7491](https://www.mhlw.go.jp/toukei/list/81-1.html)

## Reproduction

Download the native CSVs by their e-Stat identifiers and save them as `IDENTIFIER.csv`. The command checks the SHA-256 pins in the script, reconciles the national and prefecture counts across the four 2012 tables, then verifies each selected natality column by nationality and sex in the later editions.

```sh
python3 -B scripts/check_japan_opening_appendix_registration.py "$JAPAN_APPENDIX_RAW"
```

| Release and table | e-Stat catalogue identifier |
| --- | --- |
| 2012 · Tables 1 and 2 | [000021997189](https://www.e-stat.go.jp/stat-search/files?stat_infid=000021997189) · [000021997190](https://www.e-stat.go.jp/stat-search/files?stat_infid=000021997190) |
| 2012 · Tables 3 and 4 | [000021997191](https://www.e-stat.go.jp/stat-search/files?stat_infid=000021997191) · [000021997192](https://www.e-stat.go.jp/stat-search/files?stat_infid=000021997192) |
| 2013–2015 · earlier events | [000027231769](https://www.e-stat.go.jp/stat-search/files?stat_infid=000027231769) · [000031288672](https://www.e-stat.go.jp/stat-search/files?stat_infid=000031288672) · [000032019758](https://www.e-stat.go.jp/stat-search/files?stat_infid=000032019758) |
| 2016–2018 · earlier events | [000032019492](https://www.e-stat.go.jp/stat-search/files?stat_infid=000032019492) · [000032019345](https://www.e-stat.go.jp/stat-search/files?stat_infid=000032019345) · [000031881448](https://www.e-stat.go.jp/stat-search/files?stat_infid=000031881448) |
| 2019–2021 · earlier events | [000031981648](https://www.e-stat.go.jp/stat-search/files?stat_infid=000031981648) · [000032118673](https://www.e-stat.go.jp/stat-search/files?stat_infid=000032118673) · [000032235914](https://www.e-stat.go.jp/stat-search/files?stat_infid=000032235914) |

The receipt SHA-256 is `27f40422a78f9edc1bc4da448f830c8fd3720b38ce0cdf4b2a451c00b4c5e5aa`. A separate iconv and SQLite read matched the two target prefectures, the eight exact late-release counts and the 2021 grouped count. Poppler and pypdf matched the custom tabulation’s year eligibility, parent-nationality scope and variable labels. The two PDF SHA-256 digests are `58b628b0f99373bc30077aee8a1f911ca045e2dc02a6224c182b2c043b631245` and `a392f41686900ab70a4fa472d2e031476700a6089a642e85226e04d56d2f6eee`, respectively.
