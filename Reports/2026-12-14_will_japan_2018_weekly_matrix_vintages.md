# Japan’s 2018 IDWR weekly matrix editions

14 December 2026 · [Starting main `48da6bf0a7f4bd5be2e5deefc22c2ba8911f9b0e`](https://github.com/will-s-hart/rsv-seasonality/commit/48da6bf0a7f4bd5be2e5deefc22c2ba8911f9b0e) · [Cutoff issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

The first linked retabulated diagnosis-week matrix in the 52 preserved 2018 national rapid notices is W36, whose notice records 19 September. Every later 2018 notice links one. The 17 matrices locate 76 changes to earlier prefecture-week RSV counts and 42 changes between uniquely inferred weekly site counts. In 11 of those site changes, the published RSV count and rate both stay the same. [2018 W35 notice](https://id-info.jihs.go.jp/niid/ja/data/8279-idwr-sokuho-data-j-1835.html) · [2018 W36 notice](https://id-info.jihs.go.jp/niid/ja/data/8300-idwr-sokuho-data-j-1836.html) · [Matrix and cumulative source receipt](../data/japan-idwr-2018-matrix-sources.csv)

## Earlier weeks in successive editions

The notices describe the matrix as prefecture-specific weekly counts and rates from W01 through the issue week, with retabulated counts. For all 17 editions, the latest matrix pairs match the same issue’s weekly pairs and the cumulative pairs match the same issue’s cumulative CSV. The sums of weekly counts also match the cumulative counts, for both the 47 prefectures and the national row. All nine paediatric control streams pass the same checks. The 2016 and 2017 year-end notices instead link national trend tables containing weekly counts from each diagnosis week’s initial issue. The 2018 W36 matrix supplies recomputed rates back to W01. Its national W08 value is 1,147 reports at 0.36 per site, compared with 1,141 at the same displayed rate in the currently preserved W08 rapid file. The contemporary printed bulletin dates the routine display change to W09. [Internal-cutoff trend replay](2026-12-13_will_japan_cutoff_trend_editions.md) · [2018 W08 notice](https://id-info.jihs.go.jp/niid/ja/data/7875-idwr-sokuho-data-j-1808.html) · [Printed rate reporting history](../notes/audits/japan-sentinel-reporting-history-2013-2019.md#notification-rules-and-published-rates)

| Diagnosis week and area | Editions | RSV reports and displayed rate | Inferred weekly sites |
| --- | --- | --- | --- |
| W36 Hokkaido | W36 → W37 | 107 at 0.76 → 113 at 0.81 | 140 → 140 |
| W37 Kanagawa | W38 → W39 | 289 at 1.36 in both | 212 → 213 |
| W49 Hokkaido | W49 → W50 | 278 at 1.99 → 280 at 2.00 | 140 → 140 |
| W50 Tokyo | W50 → W51 | 72 at 0.27 in both | 262 → 263 |

The nine control pairs identify one site count on 35,894 of 35,904 edition-area-weeks. Five prefecture-week rows temporarily show zeros in all ten streams. Aomori W39 appears as zero in W40. Saga W13 appears as zero in W42. Fukushima W13, W15 and W18 appear as zero in W43. In each case the next matrix restores the preceding edition’s RSV count, rate and implied sites. These editions leave the five site counts unidentified from local control cells. The five corresponding national intervals are bounded and have multiple compatible counts without exact prefecture sums. The source leaves the reason for the temporary zeros open. [Site reconstruction method](../notes/audits/japan-preliminary-sentinel-sites-2013-2019.md) · [W40 notice](https://id-info.jihs.go.jp/niid/ja/data/8364-idwr-sokuho-data-j-1840.html) · [Matrix file pins](../data/japan-idwr-2018-matrix-sources.csv)

## Year-end comparison and release evidence

The last 2018 matrix whose preserved notice is dated by 31 December is W50, with a 26 December posting date. Its W01–W50 pairs agree with the final workbooks on both the RSV count and the weekly sites in all 100 Hokkaido and Okinawa area-weeks. Across all prefectures, four W01–W50 counts and four site counts differ from final. The W51 file is compiled on 26 December and the W51 notice is dated 8 January. The W52 notice is dated 11 January. The 16 July 2019 Internet Archive capture of that W52 notice preserves its matrix link and stated date. The capture establishes the link by July, and the first serving times of the W50–W52 data bytes remain open. [W50 notice](https://id-info.jihs.go.jp/niid/ja/data/8471-idwr-sokuho-data-j-1850.html) · [W51 notice](https://id-info.jihs.go.jp/niid/ja/data/8495-idwr-sokuho-data-j-1851.html) · [W52 archived notice](https://web.archive.org/web/20190716082356id_/https://www.niid.go.jp/niid/ja/data/8508-idwr-sokuho-data-j-1852.html)

Will can ask JIHS for the first-served W36 and W50–W52 matrix files, weekly site counts, and the dated changes for the five temporary zero rows. For the 2016 and 2017 cutoffs, the corresponding original weekly attachments and retabulated correction histories remain needed. The primary retrospective comparison uses the pinned final release. The 2018 checks are aggregate outcome-source QA during the evaluation period and should be recorded with prior access before final scoring. [Retrospective decision](https://github.com/will-s-hart/rsv-seasonality/issues/34#issuecomment-7671813448) · [Pilot freeze #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Reproduction

Save the 52 notices and 52 rapid CSVs from the preliminary manifest as `2018-Wnn.html` and `2018-Wnn.csv`. Save the 17 matrix and 17 cumulative CSVs from the new source receipt as `2018-Wnn-matrix.csv` and `2018-Wnn-cumulative.csv`. Add the pinned `2018-8-1.xlsx` and `2018-14-1.xlsx` workbooks. The replay verifies all 140 input hashes. All 34 new publisher files matched a second download. [Notice and rapid CSV manifest](../data/japan-idwr-preliminary-2013-2019.csv) · [Matrix and cumulative receipt](../data/japan-idwr-2018-matrix-sources.csv) · [Workbook retrieval](../notes/audits/surveillance-audit-2013-2019.md#reproduce-the-tabulations)

```sh
python3 -B scripts/check_japan_idwr_2018_matrices.py "$IDWR_SOURCES"
```

Two replays produced SHA-256 `26aaa63a75ae86fc3d3b742d363a58c92040e73ed77666b61b010e0103a9b2d8`. A separate HTML parser found the same 17 links. An independent `iconv` read and exact-fraction calculation matched all 35,904 matrix counts, rates and site bounds. Direct XML reads of the final workbooks reproduced all comparison changes. An altered W36 matrix failed its pin before the script wrote a receipt. The archived W52 notice matched CDX digest `6CJFHYUH4AKP6BBJ4OYIN7FT3Q5N2N5V` and SHA-256 `b516535fe88e97841701bbf5a7362e3f7ba5190162a128df50f8bfccc82c27be`. Julia 1.11.2 setup, 344 Python fixtures and Git whitespace checks passed. [CDX record](https://web.archive.org/cdx/search/cdx?url=www.niid.go.jp%2Fniid%2Fja%2Fdata%2F8508-idwr-sokuho-data-j-1852.html&from=2018&to=2024&output=json&filter=statuscode%3A200) · [JIHS usage terms](https://id-info.jihs.go.jp/usage-contract.html)
