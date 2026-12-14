# Sapporo’s sentinel reporting and the Hokkaido count revision

11 December 2026 · Starting main `22e7bc4b6d3038052fcd9f17e03a7b376ab1f647` · [Reporting issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

Sapporo’s city tables and the Hokkaido prefectural table match on **312 of 313 native weeks** in 2014–2019. In 2019 W19, the municipal total is 23 and the prefectural Sapporo row is 22. The national final Hokkaido count is 56 and the prefectural Hokkaido count is 55. Both prefecture counts round to 0.40 reports per site on the 139-site denominator. A rounded-rate comparison alone would miss this difference. [Municipal source tables](https://www.city.sapporo.jp/s051/192245.html#syouni) · [Hokkaido area table](https://www.iph.pref.hokkaido.jp/kansen/613/2019.csv) · [NESID final Tables 8-1, 12-1 and 14-1](https://id-info.jihs.go.jp/niid/ja/allarticles/surveillance/10119-syulist2019.html)

## The 2019 accession-week editions

On 20 May UTC the preserved Hokkaido display gives 0.40 for W19. The national rapid CSV, compiled 15 May and posted 21 May, gives 55 and 0.40. Nine other paediatric count-rate pairs identify 139 sites on the same rapid row. The final Table 14-1 also gives 139 sites. Hokkaido's annual age counts sum to 7,232 in the prefectural weekly file and 7,233 in national final Table 12-1. The annual difference falls entirely in the one-year-old bin, 2,551 versus 2,552. The simultaneous city and prefecture differences are consistent with one added city report. Assigning that annual age difference to the discrepant city week requires a dated revision record. The crosswalk keeps both versions and leaves the remaining-prefecture age calculation blank for W19. [20 May Hokkaido capture](https://web.archive.org/web/20190520214654id_/http://www.iph.pref.hokkaido.jp/kansen/weekunitinfection.html) · [Preserved national rapid notice and CSV](https://id-info.jihs.go.jp/niid/ja/data/8778-idwr-sokuho-data-j-1919.html) · [Rapid release pins](../data/japan-idwr-preliminary-2013-2019.csv)

| Native week | Municipal Sapporo count / sites | Prefectural Sapporo count | Prefectural all-Hokkaido count | National final Hokkaido count / sites |
| --- | ---: | ---: | ---: | ---: |
| 2019 W17, 22–28 April | 44 / 37 | 44 | 124 | 124 / 139 |
| 2019 W18, 29 April–5 May | 6 / 37 | 6 | 43 | 43 / 119 |
| 2019 W19, 6–12 May | 23 / 37 | 22 | 55 | 56 / 139 |

Sapporo's published denominator remains 37 during W18, while the final Hokkaido denominator falls by 20. The municipality defines its rate denominator as designated sentinel institutions. Clinic attendance, testing and submission histories require separate evidence. The paired evidence places a difference in the reported exposure series over the accession holiday and leaves the reason for it open. [Sapporo programme definitions](https://www.city.sapporo.jp/s051/217852.html) · [Prefecture accession-week replay](../notes/audits/japan-regional-sentinel-denominators.md#the-2019-accession-holiday)

## Date the recovered municipal edition

The municipal index captured 21 August 2019 records a 16 August update through 2019 W32. It links the 2019 ward-count and ward-rate tables. The archived 24 June 2021 PDF editions give 23 and 0.6216 for Sapporo in W19. Both PDFs record 8 January 2020 as the embedded creation date. The archive capture dates establish the municipal values by June 2021. The August index establishes the earlier publication routes, and the first bodies served through those links remain open. [August 2019 municipal index](https://web.archive.org/web/20190821220749id_/http://www.city.sapporo.jp/eiken/infect/trend/graph/l620.html)

| Archived municipal source | Capture UTC | SHA-256 |
| --- | --- | --- |
| [2019 ward counts](https://web.archive.org/web/20210624040536id_/https://www.city.sapporo.jp/eiken/infect/trend/graph/documents/620_2019_1.pdf) | 24 June 2021, 04:05:36 | `b864fe51ea3b5b1f7146cfb75eb51c7a2cc0b7982ee708503a317e1a813d2cc5` |
| [2019 reports per ward site](https://web.archive.org/web/20210624040538id_/https://www.city.sapporo.jp/eiken/infect/trend/graph/documents/620_2019_2.pdf) | 24 June 2021, 04:05:38 | `f27962ea3b86249177f8c4fccbce6fb6ec10b27475f7d185ca59c958a2fad6b6` |

Run `pdftotext -layout` on both PDFs. The 52 rows each contain the source year and week, ten wards, and the city total. All 1,144 ward and city values match the two current municipal CSVs at the printed precision. The PDFs and August index match their CDX payload digests. The August index SHA-256 is `c31988edc2c774bc72888cb0f72bbb9bbe39b4542cea1a31037b2d867175e615`. [Archive capture index](https://web.archive.org/cdx/search/cdx?url=www.city.sapporo.jp%2Feiken%2Finfect%2Ftrend%2Fgraph%2F%2A&from=2019&to=2021&output=json&filter=statuscode%3A200)

## Observation mix on the matched training weeks

The municipal weekly age, ward-count and ward-rate tables are internally consistent on all 313 weeks. Using the reported count and rate pairs across paediatric diseases, four-decimal truncation identifies 3,124 of 3,130 ward-week denominators separately. The other six have all-zero count and rate pairs. The fixed ward counts 5, 3, 5, 4, 3, 5, 2, 3, 3 and 4 in the municipal table order are compatible with every pair and sum to the printed 37 city sites. Facility identity and weekly submissions remain open. The city catalogue covers source years 2014–2019 within the pilot window. [Sapporo age and ward archive](https://www.city.sapporo.jp/s051/192245.html#syouni)

Over the 156 complete training weeks with municipal records, Sapporo contributes **34.90% of the Hokkaido reports** and **25.96% of the Hokkaido site-weeks**. The pooled share under two is 67.72% in Sapporo and 67.92% in the arithmetic remainder of the Hokkaido reporting series. These pooled shares describe notifications from geographically grouped reporting facilities. Patient residence, referral and ascertainment are unmeasured.

| Source year | Complete weeks | City reports / site-weeks | Whole prefecture reports / site-weeks | Under two, city | Under two, prefecture remainder |
| --- | ---: | ---: | ---: | ---: | ---: |
| 2014 | 52 | 2,117 / 1,924 | 5,433 / 7,436 | 65.42% | 67.70% |
| 2015 | 53 | 2,318 / 1,961 | 7,061 / 7,559 | 67.21% | 67.19% |
| 2016 | 51 | 1,686 / 1,887 | 5,045 / 7,242 | 71.29% | 69.16% |

The table uses complete Monday–Sunday intervals inside 2013–2016, including 2015 W53 and excluding the 2016 W52 interval that ends on 1 January 2017. The prefectural age sums match the annual national bins in all three source years shown. The city and prefecture series describe overlapping reports in Hokkaido’s network. This source replay checks the notification and exposure records while the evaluation scores remain reserved. [Native interval protocol](../notes/audits/weekly-observations-2013-2019.md#check-candidate-calendar-cutoffs) · [Hokkaido age audit](../notes/audits/hokkaido-weekly-notification-age-mix.md)

## Reproduction and next source request

Save the pinned CSVs under the filenames in the three source ledgers. Use the pinned 2014–2019 national final 8-1, 12-1 and 14-1 workbooks. The script checks all 30 CSV and 18 workbook SHA-256 values, validates the ward calendars and rates, and emits both weekly count editions. It reports annual age differences separately on standard error. Two runs reproduced the same CSV at SHA-256 `bcfd152b4bb7f955bdd7a8da9caccfb81276c14069d09c1bc83cb07c67af206e` and the same annual diagnostic. A separate OpenPyXL and exact-fraction read verified the 313 native rows and 3,124 identified denominators. Julia 1.11.2 setup and all 265 Python fixtures passed. [New source pins](../data/sapporo-rsv-reporting-sources.csv) · [Existing Hokkaido age pins](../data/hokkaido-rsv-weekly-age-sources.csv) · [Existing Hokkaido area pins](../data/hokkaido-sentinel-revision-sources.csv) · [National workbook retrieval](../notes/audits/surveillance-audit-2013-2019.md#reproduce-the-tabulations) · [Sapporo source terms](https://www.city.sapporo.jp/s014/4286.html)

```sh
python -B scripts/check_sapporo_rsv_reporting.py "$SOURCE_CSV_DIRECTORY" "$FINAL_WORKBOOK_DIRECTORY" \
  > results/sapporo-rsv-reporting-crosswalk.csv
```

Will can ask Sapporo and Hokkaido for the dated W19 count and age correction history, the 2013 city tables, and aggregate ward-level designation and reporting counts around W18. Keep the final national exposure and counts on the pilot calendar. The city split can inform a sensitivity to notification geography after the same-edition age and site definitions, reporting coverage and joint protocol decisions are resolved. [Reporting issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)
