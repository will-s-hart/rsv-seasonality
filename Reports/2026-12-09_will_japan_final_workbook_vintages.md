# Dated archive copies of Japan’s final surveillance workbooks

9 December 2026 · Starting main `73e6ed7b25fd0f50dbc6cb38a7e0c9f10d1779b2` · [Retrospective reporting issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

All 28 national annual workbooks in the 2013–2019 Japan surveillance audit matched their SHA-256 pins when downloaded from JIHS. The Internet Archive served **26 byte-identical workbooks** from the old NIID paths, including all seven weekly case tables (8-1) and all seven weekly sentinel-site tables (14-1). The verified captures date from June 2022 through April 2024. Each supplies a public-availability date by which the exact pinned workbook was already served. [Workbook URLs, timestamps and hashes](../data/japan-idwr-annual-workbook-vintages.csv) · [Existing source pins](../scripts/surveillance_sources.sha256)

| Diagnosis year | Annual reporting cutoff | Foreword date | Embedded last-saved date (UTC) | Verified archive copies | Archive capture dates (UTC) |
| --- | --- | --- | --- | ---: | --- |
| 2013 | 2014-10-19 | 2014-12-22 | 22–28 Oct 2014 | 4/4 | 21 Jun 2022 |
| 2014 | 2015-10-25 | 2016-01-18 | 8 Mar 2021 | 4/4 | 31 Mar 2023 |
| 2015 | 2016-10-23 | 2017-01-16 | 2 Mar 2021 | 4/4 | 3 Dec 2023 |
| 2016 | 2017-10-28 | 2018-01-19 | 2 Mar 2021 | 2/4 | 9–10 Dec 2022 |
| 2017 | 2018-10-27 | 2019-02-01 | 2 Mar 2021 | 4/4 | 15 Apr 2024 |
| 2018 | 2019-10-26 | 2020-02-03 | 1 Mar 2021 | 4/4 | 18–21 Jun 2022 |
| 2019 | 2020-10-30 | 2021-01-25 | 19 Jan 2021 | 4/4 | 8–9 Jul 2022 |

Each copied year supplies up to four distinct files. This includes weekly rates (8-2) and annual age and sex counts (12-1) alongside the weekly case and site tables. The exact 2016 URLs for tables 8-2 and 12-1 yielded no successful records in the capture index on the legacy NIID and current JIHS hosts checked, including the legacy alternate host `idsc.niid.go.jp`. The current official downloads of both tables matched their pins. [Compilation and foreword records](../data/analysis-inputs.toml) · [2016 workbook index](https://id-info.jihs.go.jp/niid/ja/allarticles/surveillance/8571-syulist2016.html)

## Which date each source records

- **File properties.** The four 2013 compound Excel files carry creation dates in 2007 and last-saved dates of 22–28 October 2014, shortly after their 19 October reporting cutoff. The 24 later OOXML files carry creation and modification timestamps in January–March 2021. For each diagnosis year all four later workbooks were marked created within eight minutes, and each modification followed creation by 3–12 seconds. These administrative file properties can reflect creating or saving a copy. They leave the first release and any changes to surveillance values unresolved.
- **Historical served bytes.** The archive returned HTTP 200 at 26 exact legacy URLs, and each downloaded archive payload matched the current pin and its indexed payload digest. The 2016 weekly case and site files were captured on 9 and 10 December 2022 UTC, respectively. These captures establish public availability of the matching bytes by those dates. [2016 weekly cases](https://web.archive.org/web/20221209203042id_/https://www.niid.go.jp/niid/images/idwr/ydata/2016/Syuukei/Syu_08_1.xlsx) · [2016 sentinel sites](https://web.archive.org/web/20221210005549id_/https://www.niid.go.jp/niid/images/idwr/ydata/2016/Syuukei/Syu_14_1.xlsx)
- **Current server and index.** All 28 JIHS responses report 12 March 2025 in `Last-Modified`. The migrated archive index displays 2 March 2026 as its publication date. The matching 2022–2024 captures establish that the legacy site served those bytes earlier. [Current annual index](https://id-info.jihs.go.jp/surveillance/idwr/annual/2024/archive/index.html)

Will can use the verified annual snapshots as retrospective controls and ask JIHS for earlier annual workbook versions, dated preliminary releases and the correction history for the paired weekly case and sentinel-site files. The new dates bound public availability of the final bytes and do not resolve the availability of individual weeks at a 2013–2019 forecast origin. A historical as-of evaluation still needs dated reporting versions for both countries and weather available at the evaluation origins. [Preliminary posting evidence](2026-12-03_will_japan_preliminary_vintages.md) · [Reporting issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

## Replay

Use the [official source download instructions](../notes/audits/surveillance-audit-2013-2019.md#reproduce-the-tabulations) and verify the SHA-256 pins before reading metadata. The receipt records an exact Wayback replay URL for each recovered artifact. Compare each downloaded capture with the same workbook pin and calculate its base32-encoded SHA-1 for comparison with the captured index digest. The capture timestamp, replay URL and payload digest are blank for the two files without a matching capture.

For the 2014–2019 files, inspect `dcterms:created` and `dcterms:modified` inside `docProps/core.xml`. The XML timestamps matched the OpenPyXL property reader. For 2013, read property IDs 12 and 13 as UTC FILETIME in the compound document’s SummaryInformation stream. The direct stream decoding matched the `olefile` property reader. This audit did not require any surveillance outcome cells. The 28-row metadata receipt has SHA-256 `52529a25d844d8ed04abbb56e1b559f26938a6d02dae4010a1c28b5ed0d36e54`. [Workbook metadata receipt](../data/japan-idwr-annual-workbook-vintages.csv)
