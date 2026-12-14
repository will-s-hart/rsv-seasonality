# Japan’s weekly sentinel exposure in the 2019 year-end editions

14 December 2026 · Starting main `49803ce1b80c06944b93a97248f5c1a8c5707631` · [Cutoff issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

The six preserved national IDWR week matrices identify one paediatric sentinel denominator for each of 14,256 edition, area and diagnosis-week combinations. In the W50 edition, all 50 weekly RSV count and site pairs in Hokkaido and Okinawa agree with the pinned final workbooks. Nationally, those same diagnosis weeks contain 15 fewer reports and eight fewer site-weeks in the W50 matrix. The W50 notice dates the issue to 24 December, while the first serving time of its full matrix remains open. [Prior count and posting audit](2026-12-13_will_japan_year_end_weekly_vintages.md) · [Pinned matrix URLs and hashes](../data/japan-idwr-2019-year-end-sources.csv)

## Compare the same diagnosis weeks

Each row below uses W01–W50 throughout, including when reading the January issues. This holds the diagnosis calendar fixed while the matrix edition changes. Site-weeks are the sum of weekly paediatric sentinel denominators. The printed cumulative rates use a separate denominator. [National W50 notice](https://id-info.jihs.go.jp/niid/ja/data/9257-idwr-sokuho-data-j-1950.html) · [Weekly exposure method](../notes/audits/japan-preliminary-sentinel-sites-2013-2019.md)

| Edition | National RSV reports / site-weeks | Hokkaido reports / site-weeks | Okinawa reports / site-weeks |
| --- | ---: | ---: | ---: |
| W50, 24 December | 136,599 / 157,799 | 6,683 / 6,899 | 2,567 / 1,696 |
| W51, 7 January | 136,600 / 157,804 | 6,683 / 6,899 | 2,567 / 1,696 |
| W52, 15 January | 136,600 / 157,807 | 6,683 / 6,899 | 2,567 / 1,696 |
| Pinned final | 136,614 / 157,807 | 6,683 / 6,899 | 2,567 / 1,696 |

Seven prefecture-week site counts change between W50 and W52. Chiba, Tokyo and Kanagawa gain sites at diagnosis weeks W48–W50. Each of the seven prefecture RSV counts stays fixed. The rounded RSV rate changes only in Chiba W50, from 0.28 to 0.27 for 37 reports as the inferred denominator increases from 134 to 135. The other six rounded rates conceal the site changes. Across all 52 diagnosis weeks in the W52 matrix, all 2,496 inferred site counts match the final workbook. The nationwide RSV count across all 52 weeks increases by 25 in final. [Matrix source ledger](../data/japan-idwr-2019-year-end-sources.csv) · [Final workbook pins](../scripts/surveillance_sources.sha256)

The two January matrices match the exact 10 April 2020 archive copies. The W51 matrix has an archived origin modification time of 25 December 2019 at 07:00:22 UTC. Its notice dates the issue to 7 January 2020. The W50 printed bulletin capture confirms the current issue's weekly count and rate pairs for W50 only. Will can request the original W50 matrix and serving date and the dated changes to the three prefectures’ site counts, with Torkel checking origin-available weather. Reported paediatric site counts give surveillance exposure under the publication convention. RSV-specific participation, patient coverage and the joint historical as-of rule remain open. [W50 archived bulletin](https://web.archive.org/web/20200302061333id_/https://www0.nih.go.jp/niid/idsc/idwr/IDWR2019/idwr2019-50.pdf) · [W51 matrix capture](https://web.archive.org/web/20200410232443id_/https://www.niid.go.jp/niid/images/idwr/sokuho/idwr-2019/201951/2019-51-teiten-tougai.csv) · [W52 matrix capture](https://web.archive.org/web/20200410232228id_/https://www.niid.go.jp/niid/images/idwr/sokuho/idwr-2019/201952/2019-52-teiten-tougai.csv)

## Reproduction

Stage the six notices and six weekly CSVs from the preliminary manifest, the six matrix and six cumulative CSVs from the year-end ledger, and the 2019 Table 8-1 case and Table 14-1 site workbooks. Follow the prior audit’s filenames. All 26 source hashes matched. The replay identifies viable integer denominators from nine non-RSV count and rounded-rate pairs. It intersects the national interval with the sum of the 47 prefectural intervals, then checks the RSV rates against the resulting bounds. The latest control pairs reconcile to each edition’s weekly CSV. [Source retrieval](2026-12-13_will_japan_year_end_weekly_vintages.md#reproduction) · [Preliminary manifest](../data/japan-idwr-preliminary-2013-2019.csv) · [Final workbook ledger](../data/japan-idwr-annual-workbook-vintages.csv)

```sh
python3 -B scripts/check_japan_idwr_2019_year_end.py "$SOURCES" --site-exposure \
  > results/japan-idwr-2019-year-end-site-exposure.json
```

Two runs matched at SHA-256 `31033324dd866fdfb756a523cb21ca3014fa97db326bc81ba655d3b94f7c5cee`. An independent CP932 read and exact rational enumeration reproduced all 14,256 bounds and RSV pairs. Reading worksheet XML directly reproduced the final counts from the Table 8-1 weekly sheets, column F, rows 7–54, and the denominators from the Table 14-1 paediatric sheet, columns D–BC, rows 6–53. Changing one input caused a checksum failure before any output. The original command still reproduced the published JSON byte for byte. Julia 1.11.2 setup and all 344 Python fixtures passed. [Replay script](../scripts/check_japan_idwr_2019_year_end.py)
