# Japan’s national RSV trend and cumulative editions at the 2016 and 2017 cutoffs

13 December 2026 · [Starting main `39bdf869e9aac500055f55f4b79cfe847dc037de`](https://github.com/will-s-hart/rsv-seasonality/commit/39bdf869e9aac500055f55f4b79cfe847dc037de) · [Cutoff issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

The twelve preserved year-end IDWR trend tables reproduce the national RSV counts in each diagnosis week’s rapid CSV. The 2016 and 2017 W50 trend sums are 99,925 and 134,103 through the last diagnosis weeks with recorded rapid notices before their respective 31 December cutoffs. The same issues’ retabulated cumulative counts are higher by 633 and 886. The archived 2017 W50 notice preserves a recorded publication time of 10:30 Japan time on 26 December. The first serving time of its data attachments remains open. [2016 W50 notice](https://id-info.jihs.go.jp/niid/ja/data/6966-idwr-sokuho-data-j-1650.html) · [2017 W50 notice capture](https://web.archive.org/web/20210624003209id_/https://www.niid.go.jp/niid/ja/data/7737-idwr-sokuho-data-j-1750.html) · [Trend source receipt](../data/japan-idwr-cutoff-trend-sources.csv)

## Earlier weekly counts and later totals

The trend attachment’s RSV block is labelled `RSウイルス（報告数）`, meaning number of reports. The introductory note describes the 2016 and 2017 values as preliminary figures from each week’s compilation date. Across the six editions from W47 to W52 in each year, all 594 current-year trend cells match the corresponding 104 separately pinned diagnosis-week CSV counts. All six 2017 editions also carry the same 52 frozen 2016 counts. The cumulative attachments instead describe their year-to-date totals as retabulated. [Rapid and cumulative source comparison](2026-12-10_will_japan_cutoff_cumulative_vintages.md) · [Weekly capture ledger](../data/japan-idwr-preliminary-2013-2019.csv)

| Edition | Recorded notice date | National trend sum | Retabulated national total | Difference, national / Hokkaido / Okinawa |
| --- | --- | ---: | ---: | ---: |
| 2016 W49 | 20 December 2016 | 97,418 | 98,035 | +617 / +86 / +23 |
| 2016 W50 | 27 December 2016 | 99,925 | 100,558 | +633 / +86 / +23 |
| 2016 W51 | 10 January 2017 | 102,142 | 102,779 | +637 / +89 / +23 |
| 2016 W52 | 13 January 2017 | 103,992 | 104,620 | +628 / +97 / +23 |
| 2017 W49 | 19 December 2017 | 131,837 | 132,716 | +879 / +68 / +1 |
| 2017 W50 | 26 December 2017 | 134,103 | 134,989 | +886 / +68 / +1 |
| 2017 W51 | 9 January 2018 | 136,419 | 137,307 | +888 / +70 / +1 |
| 2017 W52 | 12 January 2018 | 138,551 | 139,446 | +895 / +71 / +1 |

Prefecture differences use the sums of the matching individual diagnosis-week CSVs, since the trend table gives national counts. In the W50 retabulations, totals differ from the sum of those weekly values in 19 prefectures in 2016 and 29 in 2017. The W52 differences for Hokkaido are 97 and 71 reports. The final Hokkaido workbooks add a further one and two reports over those W52 cumulative totals. Okinawa’s W52 cumulative and final sums both give 1,679 in 2016 and 2,315 in 2017. The national final sums are 104,703 and 139,557. Final national counts differ from the trend values in 50 of 52 weeks in 2016 and 48 of 52 in 2017. The trend table identifies the preserved preliminary week counts. The cumulative differences identify the affected prefecture sums, while locating individual corrections requires a retabulated diagnosis-week matrix or correction log. [Final workbook pins](../scripts/surveillance_sources.sha256) · [2019 retabulated matrix example](2026-12-13_will_japan_year_end_weekly_vintages.md)

## What the dated notice establishes

The 24 June 2021 capture of the 2017 W50 notice has the machine-readable `datePublished` value `2017-12-26T10:30:00+09:00` and the direct `week50-trend.csv` link, alongside the weekly and cumulative links. The capture was served at 00:32:09 UTC. Its CDX payload SHA-1 in base32 is `I4E232EYPF3235RU7UT5F4TXAMFAZ6LT` and its SHA-256 is `f590b2149ede715d05d2ef479b71fabcc1e9a3b33e3d1d8d85d5274211857ebc`. The current migrated notice gives the same date in its text. Exact legacy attachment URL searches for W50–W52 on `www.niid.go.jp` returned no HTTP 200 CDX records for the trend files through 2019 for the 2016 editions and 2020 for the 2017 editions. The equivalent W50 checks extended through 2021 and 2022. The current responses all carry 13 March 2025 modification dates. The archive dates the notice and the time it records. [Legacy notice capture](https://web.archive.org/web/20210624003209id_/https://www.niid.go.jp/niid/ja/data/7737-idwr-sokuho-data-j-1750.html) · [Capture lookup](https://web.archive.org/cdx/search/cdx?url=www.niid.go.jp%2Fniid%2Fja%2Fdata%2F7737-idwr-sokuho-data-j-1750.html&from=2017&to=2022&output=json&filter=statuscode%3A200) · [Current notice](https://id-info.jihs.go.jp/niid/ja/data/7737-idwr-sokuho-data-j-1750.html)

The 2016 W51 and 2017 W51–W52 diagnosis weeks are complete at their respective cutoffs and have later dated rapid notices. The 2016 W52 week crosses into January and remains unassigned in the retrospective split. Will can request the first-served 2016 and 2017 W50–W52 trend and weekly attachments from JIHS, with contemporaneous site counts and corrections keyed by diagnosis week. Will and Torkel can apply the accepted final-vintage retrospective rule and revisit a separate historical as-of comparison after equivalent US releases and origin-available weather are verified. [Dated rapid and bulletin comparison](2026-12-10_will_japan_internal_split_bulletins.md) · [Retrospective decision](https://github.com/will-s-hart/rsv-seasonality/issues/34#issuecomment-7671813448)

## Reproduction

Retrieve the 104 weekly CSVs from the preliminary manifest as `YYYY-Wnn.csv`, and the 12 matching W47–W52 notice pages as `YYYY-Wnn.html`. Retrieve the twelve trend and twelve cumulative attachments from their receipts as `YYYY-Wnn-trend.csv` and `YYYY-Wnn-cumulative.csv`. Add the pinned `8-1` and `14-1` final workbooks for both years. [Weekly and notice manifest](../data/japan-idwr-preliminary-2013-2019.csv) · [Trend receipt](../data/japan-idwr-cutoff-trend-sources.csv) · [Cumulative receipt](../data/japan-idwr-split-cumulative-sources.csv) · [Final workbook retrieval](../notes/audits/surveillance-audit-2013-2019.md#reproduce-the-tabulations)

```sh
python3 -B scripts/check_japan_idwr_cutoff_trends.py "$IDWR_SOURCES"
```

Two downloads of every trend file matched byte for byte. Two replays produced SHA-256 `7edc70cf6b9cf21d5185d525ce5387fb406cb17ad1d53e03ee9ec1be2050a2e9`. An independent `iconv` and `awk` read matched all 906 trend cells and the 72 sums in the two series for the three cited areas. A direct read of 312 final XLSX count cells reproduced all six final sums. Changing one trend payload failed the SHA-256 check before the replay wrote a receipt. The archive check used `Accept-Encoding: identity` and independently matched the notice HTML timestamp and link, capture header and body hash. [JIHS terms](https://id-info.jihs.go.jp/usage-contract.html)
