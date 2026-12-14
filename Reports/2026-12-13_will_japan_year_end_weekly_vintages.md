# Revised weekly RSV tables at Japan’s 2019 evaluation cutoff

13 December 2026 · [Starting main `02824001a40e86f56124708226133dcc6c815c60`](https://github.com/will-s-hart/rsv-seasonality/commit/02824001a40e86f56124708226133dcc6c815c60) · [Cutoff issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

The 2019 W50 rapid notice gives 24 December as its posting date, and the matching printed bulletin is dated 27 December. Its 48 national and prefectural RSV counts and rates agree with the rapid table. The W51 and W52 rapid notices are dated 7 and 15 January, respectively. W51’s compilation and recorded server modification both fall on 25 December. The archived attachment bytes establish availability by April 2020. Exact first serving times remain open. [W50 notice](https://id-info.jihs.go.jp/niid/ja/data/9257-idwr-sokuho-data-j-1950.html) · [W50 bulletin](https://id-info.jihs.go.jp/surveillance/idwr/idwr/2019/idwr2019-50.pdf) · [W51 notice](https://id-info.jihs.go.jp/niid/ja/data/9272-idwr-sokuho-data-j-1951.html) · [W52 notice](https://id-info.jihs.go.jp/niid/ja/data/9289-idwr-sokuho-data-j-1952.html)

## Earlier diagnosis weeks change between issues

The JIHS rapid pages separately link the latest-week table, the cumulative table and a retabulated matrix of weekly counts and rates since W01. The latter gives the diagnosis weeks behind changes in the cumulative totals. Across the five transitions among issues W47–W52, 12 prefecture-by-diagnosis-week counts change, adding a net 39 reports to earlier weeks. In the W49 edition Hokkaido’s W48 count rises from **206 to 225**, accounting for 19 of that transition’s 21 added reports. The nine paediatric controls consistently imply 137 sites for that Hokkaido diagnosis week. The later final W48 workbook also gives 225 reports on 137 sites. This directly locates the revision in the preserved weekly matrices. [W48 notice](https://id-info.jihs.go.jp/niid/ja/data/9246-idwr-sokuho-data-j-1948.html) · [W49 notice](https://id-info.jihs.go.jp/niid/ja/data/9251-idwr-sokuho-data-j-1949.html) · [Source hashes](../data/japan-idwr-2019-year-end-sources.csv)

| Rapid edition | Recorded posting | National latest-week count | National cumulative count | Changed earlier prefecture-week counts | Net change to earlier counts |
| --- | --- | ---: | ---: | ---: | ---: |
| W47 | 3 December 2019 | 1,608 | 131,722 | — | — |
| W48 | 10 December 2019 | 1,637 | 133,354 | 3 | −5 |
| W49 | 17 December 2019 | 1,585 | 134,960 | 2 | +21 |
| W50 | 24 December 2019 | 1,617 | 136,599 | 6 | +22 |
| W51 | 7 January 2020 | 1,702 | 138,302 | 1 | +1 |
| W52 | 15 January 2020 | 1,766 | 140,068 | 0 | 0 |

The matrices also distinguish count revisions and reporting exposure revisions. Chiba’s W50 count stays at 37 between the W50 and W51 issues while the displayed rate falls from 0.28 to 0.27. The control rates imply 134 sites in W50’s issue and 135 in W51’s issue for the same diagnosis week. Yamagata’s W51 count stays at 16 in the W51 and W52 issues, while its control-based site count rises from 29 to 30 and the RSV rate falls from 0.55 to 0.53. Those are the two earlier-week prefectural rate changes with unchanged RSV counts. The cumulative W50 pairs separately imply 3,155 national and 33 Okinawa sites. The W50 weekly control rates imply 3,165 and 34. In each of W47–W50, the Okinawa latest-week table displays a dash pair and the week matrix prints zeros. The nine weekly controls still identify 34 sites. The source formats retain their separate values. [Weekly site-count method](../notes/audits/japan-preliminary-sentinel-sites-2013-2019.md) · [Earlier internal-cutoff audit](2026-12-10_will_japan_cutoff_cumulative_vintages.md)

The W52 national cumulative matrix is 25 reports below the pinned final annual total of 140,093. Both pilot prefectures’ annual totals agree at 7,233 in Hokkaido and 2,569 in Okinawa. These are reconciliations of published aggregate notifications. Patient coverage and the publisher’s precise rule for computing cumulative rates remain open. [Final workbook pins](../scripts/surveillance_sources.sha256)

## Archived timing

The 2 March 2020 Internet Archive PDF matches the current W50 bulletin byte for byte. The archived server’s modification header is 27 December 2019 at 04:47:36 UTC. The preserved W50 rapid notice states 24 December and schedules the next update for 7 January. No W50 matrix copy appeared in the exact legacy URL catalogue query from December 2019 through December 2020. The available W51 and W52 matrix captures and the matching weekly and cumulative captures from 10–12 April 2020 have the same bytes as today’s publisher copies. The catalogue records and original response headers date each observed version. [W50 bulletin capture](https://web.archive.org/web/20200302061333id_/https://www0.nih.go.jp/niid/idsc/idwr/IDWR2019/idwr2019-50.pdf) · [W50 notice capture](https://web.archive.org/web/20200301184442id_/https://www.niid.go.jp/niid/ja/data/9257-idwr-sokuho-data-j-1950.html) · [W51 matrix capture](https://web.archive.org/web/20200410232443id_/https://www.niid.go.jp/niid/images/idwr/sokuho/idwr-2019/201951/2019-51-teiten-tougai.csv) · [W52 matrix capture](https://web.archive.org/web/20200410232228id_/https://www.niid.go.jp/niid/images/idwr/sokuho/idwr-2019/201952/2019-52-teiten-tougai.csv)

| Archive payload | Capture UTC | Archived origin `Last-Modified` UTC | CDX payload SHA-1, base32 |
| --- | --- | --- | --- |
| W50 bulletin | 2020-03-02 06:13:33 | 2019-12-27 04:47:36 | `SN6VFQNVCMS3RAUUFNOSO3LK4ZQ7GPWS` |
| W50 rapid notice | 2020-03-01 18:44:42 | 2020-03-01 18:44:43 | `ZIDHAPRRN2KKCFJVVB7GGQOMGATXLNA6` |
| W51 matrix | 2020-04-10 23:24:43 | 2019-12-25 07:00:22 | `R4RAR7CQL35DRR6W3HCTXSN4TFAFW572` |
| W52 matrix | 2020-04-10 23:22:28 | 2020-01-08 07:00:14 | `OQMQIIRPJGQER73GDLDT3RRN7HAKS5V3` |

The two complete closing diagnosis weeks still have January publication notices in both the rapid and bulletin series. Will can request the first-served W50–W52 matrices and weekly site extracts from JIHS, with the serving dates and edit history. Will and Torkel can agree which dated editions enter a separate as-of sensitivity once the equivalent US releases and origin-available predictors are verified. [Boundary bulletin comparison](2026-12-10_will_japan_boundary_bulletins.md) · [Retrospective comparison rule](../notes/modelling-methodology.md#retrospective-surveillance-cutoffs) · [Cutoff issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

## Reproduction

Retrieve the six matrix and six cumulative files from the source ledger, as `2019-Wnn-matrix.csv` and `2019-Wnn-cumulative.csv`. Retrieve the corresponding six notices and six weekly CSVs from the preliminary manifest as `2019-Wnn.html` and `2019-Wnn.csv`, plus the pinned 2019 `8-1` and `14-1` final workbooks. All current notice, CSV and final workbook hashes matched. The new matrices and cumulative files each matched a second download. The ledger records the retrieval date and SHA-256 values. Source content stays at the publisher and Internet Archive. [Matrix and cumulative ledger](../data/japan-idwr-2019-year-end-sources.csv) · [Weekly and notice manifest](../data/japan-idwr-preliminary-2013-2019.csv) · [Final workbook retrieval](../notes/audits/surveillance-audit-2013-2019.md#reproduce-the-tabulations) · [JIHS usage terms](https://id-info.jihs.go.jp/usage-contract.html)

```sh
python3 -B scripts/check_japan_idwr_2019_year_end.py "$IDWR_SOURCES"
```

This replay checks the 24 notice and CSV pins and two final workbook pins, all 14,256 national and prefectural matrix counts and rates, cumulative reconciliation and same-edition latest-week pairs. It emits source-edition changes and the evaluated site bounds in JSON. Two replays produced SHA-256 `1057d04368f95f24cb2ed573b7bbedb0266e350cbf9c6325e1d9822dc3eb4227`. An independent matrix reader checked every pair and reproduced every revision. Exact-fraction enumeration over the nine non-RSV controls verified the three revised prefecture-week site results above. An altered W50 matrix failed its pin check before output. Git whitespace checks, Julia 1.11.2 package setup and 294 Python fixtures passed.

Fetch the four archive payloads with `Accept-Encoding: identity`. Verify `Memento-Datetime`, `X-Archive-Orig-Last-Modified` and the decoded body SHA-1 in the table. The archived W50 bulletin and current provider PDF match SHA-256 `63220f098ffccb5dc438c6ae51a39343434392e3272146583805a3697a735441`. The current index matches SHA-256 `fa9b2766f0e09f07f51c846e16f8cc649a4bff68575a101b36c5a89f5fe6f426`. Use the existing `issue_date` and `bulletin_rows` readers on `pdftotext -layout` output. A separate PyMuPDF read of pages 33 and 34 agreed on all 480 RSV and control pairs and confirmed the printed colophon. [Official 2019 bulletin index](https://id-info.jihs.go.jp/surveillance/idwr/idwr/2019/index.html) · [PDF table reader](../scripts/check_japan_boundary_bulletins.py)
