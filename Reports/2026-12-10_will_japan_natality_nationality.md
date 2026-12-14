# Japan pilot birth counts by nationality coverage

10 December 2026 · Will · Starting GitHub main `4d856b69b3a08c794826f7118656f98f4513d8be`

The 2013–2019 final birth appendix quantifies part of the nationality coverage gap between the monthly Japan birth input and the all-nationality resident population. The ministry tabulates births to two foreign-national parents and nonmarital births to a foreign-national mother in this appendix. The additional annual counts are 0.27–0.49% of the committed Hokkaido series and 0.42–0.99% in Okinawa. [Definition and annual summary](https://www.mhlw.go.jp/toukei/saikin/hw/jinkou/kakutei19/dl/12_betu.pdf) · [Pilot demography sources](../data/pilots/demography/README.md)

| Year | National appendix | Foreign address | Hokkaido main + appendix | Okinawa main + appendix |
| --- | ---: | ---: | ---: | ---: |
| 2013 | 12,997 | 15 | 38,190 + 105 | 17,209 + 73 |
| 2014 | 14,997 | 10 | 37,058 + 122 | 16,375 + 92 |
| 2015 | 14,315 | 21 | 36,696 + 119 | 16,942 + 85 |
| 2016 | 17,043 | 9 | 35,129 + 129 | 16,617 + 112 |
| 2017 | 16,670 | 11 | 34,058 + 140 | 16,218 + 102 |
| 2018 | 16,887 | 13 | 32,642 + 125 | 15,732 + 155 |
| 2019 | 18,327 | 10 | 31,020 + 153 | 14,902 + 128 |

The two appendix tables reconcile all national year totals by maternal nationality. The count for all groups matches across the 47 prefecture rows and the separate foreign-address row in every year. The original ministry summary PDFs agree in 2013, 2018 and 2019. The final e-Stat tables include the announced recount and exceed those original summaries by 4, 1, 4 and 4 births in 2014–2017. Retain the revised appendix counts with their exact source identifiers. [Final e-Stat catalogue](https://www.e-stat.go.jp/stat-search/files?page=1&layout=datalist&cycle=7&year=20190&toukei=00450011&tstat=000001028897&tclass1=000001053058&tclass2=000001053061&tclass3=000001053071) · [CSV and PDF pins](../data/natality-sources.toml)

To reproduce the check, save each of the 14 `month` and `prefecture` CSVs using its e-Stat identifier as the filename, for example `000031981629.csv`. Use the download template and pins in the natality manifest. The verifier also checks the committed demographic source digests before summing the pilot months.

```sh
python3 -B scripts/check_japan_foreign_births.py "$FOREIGN_BIRTH_SOURCE_DIR"
```

The receipt reproduced at SHA-256 `e9c7f41406bd1338c7c2cf740a677bd4d27815fc7c27b8d9ce074d8529508c01`. A separate SQLite tabulation reproduced the 84 national birth months, 14 pilot-year counts, seven foreign-address totals and seven national sums. Poppler and MuPDF each reproduced the seven pinned original summary totals and their sex subtotals. An altered source failed before receipt output. The local Python fixtures, Julia setup and Git whitespace check passed. [Natality source notes](../notes/audits/natality-sources-2013-2019.md#foreign-births-registered-in-japan)

The appendix publishes national months and annual prefecture totals. Will can ask MHLW for a 2013–2019 table crossing birth month with the child's prefecture of residence under the appendix definition, including the address and late-registration categories. That table would support a monthly nationality-coverage sensitivity alongside the currently pinned birth input. [Pilot release](https://github.com/will-s-hart/rsv-seasonality/issues/108)
