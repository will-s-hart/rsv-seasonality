# Okinawa’s weekly all-age RSV controls for 2013–2016

7 December 2026 · Starting main `d6e813343995423c4b05b043daf3ffee0adbd82d` · [Retrospective reporting issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

Okinawa’s prefectural yearbooks and final NESID agree on all 209 native weekly RSV counts across the four source years. In each prefectural table, the six health-centre counts sum to the printed prefectural total. Both publications draw on the surveillance notifications. The prefectural tables give an additional published control for reconciling the requested weekly age extract. The geographic columns use Central in 2013 and Naha City in 2014–2016, following the printed headings. [Yearbook archive](https://www.pref.okinawa.lg.jp/iryokenko/shippeikansensho/1005861/1018594/1018555/1006228.html) · [Source files and pins](../data/okinawa-rsv-training-age-sources.csv)

| Source year | Yearbook PDF | PDF page | Native weeks matched |
| --- | --- | ---: | ---: |
| 2013 | `H25PDF_3.pdf` | 15 | 52 |
| 2014 | `H26-2PDF.pdf` | 59 | 52 |
| 2015 | `2015-2.pdf` | 59 | 53 |
| 2016 | `2016-03.pdf` | 4 | 52 |

The two crossing intervals are 2013 W01, 31 December 2012 through 6 January 2013, with eight reports, and 2016 W52, 26 December 2016 through 1 January 2017, with two. Both enter the source-year reconciliation and have empty primary split assignments. The 2015 W53 interval, 28 December 2015 through 3 January 2016, is one of the 207 complete training weeks and has three reports. [Complete-local-interval rule](../notes/modelling-methodology.md#retrospective-surveillance-cutoffs)

The replay verified the four yearbook ZIPs and eight national Table 8-1 and 14-1 files. A separate parse of the whole yearbook PDFs and a comparison with the pinned staged panel matched every date, split and count. Two runs with Poppler 25.03.0 produced the same CSV at SHA-256 `a04312ba46c927ad938a25147bc820f2254769e44277b531a7ab6a3328c0e837`. The altered-ZIP check failed before writing any CSV and the annual bounds replay remained byte-identical. The 183 Python fixtures, Julia 1.11.2 setup and whitespace check passed. [Replay command](../notes/audits/okinawa-training-age-support.md#replay)

The 11 yearbook parts in the cached official index match their existing pins. They provide weekly counts by health centre and annual age margins. The prefecture’s weekly index, National Diet Library WARP, Internet Archive CDX and JIHS IDWR returned HTTP 503 during this run. The 2013–2016 prefecture-wide paediatric-sentinel RSV week-by-age table still needs verification. Will can obtain the four year-end `ＲＳ` tabs or a matching export with the 14 age bins, native week intervals, release vintage and missingness definitions. A coarser all-age, under-two and older extract would support the first comparison. [Weekly age extract scope](../notes/audits/okinawa-training-age-support.md#how-to-obtain-the-weekly-age-table) · [Prefectural archive index](https://www.pref.okinawa.jp/iryokenko/shippeikansensho/1005861/1035433.html) · [National Diet Library catalogue](https://warp.ndl.go.jp/waid/4761)
