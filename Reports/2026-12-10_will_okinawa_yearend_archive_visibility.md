# Earlier archive record of Okinawa’s preliminary year-end workbook

10 December 2026 · Starting GitHub main `cfe61ce190e65cdb6e74227ea90d04f04f583b02` · [Reporting issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

Okinawa’s surveillance homepage still listed the 2015 W53 preliminary bundle on 25 February 2017 UTC. By 28 March UTC it listed the 2016 W52 bundle with the December preliminary warning. This brings the earliest verified homepage link for `syuuho2852.zip` forward from 28 June to 28 March. The dates bound the change visible across the two captured pages. The first public release of the actual attachment and its weekly age counts remain unresolved. [Previous year-end archive evidence](2026-12-07_will_okinawa_weekly_archive_provenance.md)

| Common Crawl capture UTC | Prefecture page update, Japan date | Current diagnosis week printed on the page | Prior-year preliminary attachments |
| --- | --- | --- | --- |
| 25 February 2017, 07:20:23 | 22 February 2017 | 2017 W07, 13–19 February | `syuuho2753.pdf` and `syuuho2753.zip` |
| 28 March 2017, 21:31:33 | 28 March 2017 | 2017 W11, 13–19 March | `syuuho2852.pdf` and `syuuho2852.zip` |

The March page also records the prefecture’s 14 March 2017 announcement of its 2015 yearbook. That is a distinct publication from the preliminary weekly workbook. The archived page headings date the current 2017 bulletins. The year-end filenames sit under separate 2015 and 2016 headings. [Yearbook publication audit](2026-12-08_will_okinawa_yearbook_release_dates.md)

The pinned final controls reproduce three all-age Okinawa RSV reports in 2015 W53, 28 December 2015–3 January 2016, and two in 2016 W52, 26 December 2016–1 January 2017. The 2015 week is in the complete training split. The 2016 week crosses the cutoff and remains in the source-year reconciliation. Preliminary age assignments and patient catchment still require the original workbook and separate surveillance records, respectively. Will can cite the exact links and dated page versions when requesting the original and revised workbook bodies. [Final weekly controls](2026-12-07_will_okinawa_training_week_controls.md) · [Recovered 2016 W01–W09 age records](2026-12-08_will_okinawa_legacy_workbook.md)

## Archive replay

Both records are HTTP 200 responses for the prefectural `/site/hoken/eiken/kikaku/kansenjouhou/home.html` page. Fetch the inclusive byte range of each compressed WARC member. The decompressed HTML payloads matched the Common Crawl index and WARC SHA-1 digests. The archived HTTP `Last-Modified` timestamps agree with the page-update dates in Japan, and independent HTML parses agreed on the printed headings, warnings and attachment pairs. The pinned final weekly-control replay reproduced its 209-row SHA-256 `a04312ba46c927ad938a25147bc820f2254769e44277b531a7ab6a3328c0e837`.

| Capture | Inclusive byte range in the WARC file | Recorded payload SHA-1, base32 | HTML payload SHA-256 | WARC file |
| --- | --- | --- | --- | --- |
| 25 February 2017 | `560921920-560930315` | `GW7S46RYEV7YMLUW6L723YC5TZ4KHTEL` | `df237d4df83ea96db732419980bd731b3661b636f0180be5dfe60d42ab8ad73e` | [CC-MAIN-2017-09](https://data.commoncrawl.org/crawl-data/CC-MAIN-2017-09/segments/1487501171670.52/warc/CC-MAIN-20170219104611-00135-ip-10-171-10-108.ec2.internal.warc.gz) |
| 28 March 2017 | `630427443-630445345` | `ZNS6KHEE4BB7AX7LXQE6RDB3JNK52VAD` | `08d7a896236179ad280c0833108d54bd1153f7ca759821dc4a464279359c945e` | [CC-MAIN-2017-13](https://data.commoncrawl.org/crawl-data/CC-MAIN-2017-13/segments/1490218189903.83/warc/CC-MAIN-20170322212949-00263-ip-10-233-31-227.ec2.internal.warc.gz) |

The checked Common Crawl index ranges supplied the homepage records. The preliminary workbook bodies remain unverified. The earlier Internet Archive links remain the references for the already verified 2016 W01–W09 slice. The later weekly and year-end age assignments remain open. [2016 archive-migration audit](2026-12-09_will_okinawa_weekly_exposure_and_archive_migration.md)
