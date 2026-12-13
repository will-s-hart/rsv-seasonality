# Asahikawa’s municipal school recess dates in FY2014

13 December 2026 · Starting main `02824001a40e86f56124708226133dcc6c815c60` · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

Asahikawa’s municipal schedule dated 15 April 2014 lists summer recess from **26 July to 19 August 2014** and winter recess from **26 December 2014 to 19 January 2015** for all 55 primary and 29 junior-high schools shown. The first-term closing date is 25 July and the second-term closing date is 25 December throughout. The schedule marks its dates as subject to change during the year. The two recess intervals add 17 summer and 15 winter weekdays after statutory holidays across nine complete Hokkaido training weeks. [Municipal schedule, pp. 1–2](https://web.archive.org/web/20150226032849id_/http://www.city.asahikawa.hokkaido.jp:80/files/gakumu/h26gakkougyoji.pdf) · [Cabinet Office dates](../data/pilots/japan-holidays/)

## May enrolment and documented weekday coverage

All 55 primary campus names reconcile to the prefectural 1 May public roster after standardizing the variants of the school numbers. Their **16,016 pupils** are 97.44% of Asahikawa’s 16,437 primary pupils and 6.24% of Hokkaido’s 256,601. The 421 pupils at the separately listed national primary school have no dates in this schedule. The School Basic Survey independently matches both Asahikawa primary counts. The same survey lists 29 public junior-high schools and 8,394 public junior-high pupils, separately from the single national junior-high school with 355. The primary calculation uses the 55 named primary campuses. [Prefectural roster and Survey source pins](../data/sapporo-school-enrolment-sources.csv)

| Complete Hokkaido week | Nonholiday Asahikawa recess weekdays | Asahikawa primary pupil-days | Known Hokkaido share with Sapporo (%) |
| --- | ---: | ---: | ---: |
| 2014 W31, 28 July–3 August | 5 | 80,080 | 40.95 |
| 2014 W32, 4–10 August | 5 | 80,080 | 41.09 |
| 2014 W33, 11–17 August | 5 | 80,080 | 41.09 |
| 2014 W34, 18–24 August | 2 | 32,032 | 16.60 |
| 2014 W52, 22–28 December | 1 | 16,016 | 8.22 |
| 2015 W01, 29 December–4 January | 4 | 64,064 | 32.87 |
| 2015 W02, 5–11 January | 5 | 80,080 | 41.09 |
| 2015 W03, 12–18 January | 4 | 64,064 | 32.86 |
| 2015 W04, 19–25 January | 1 | 16,016 | 8.21 |

These nine weeks already have documented Sapporo term gaps. The Asahikawa schedule extends geographic coverage within those same weeks. The combined share is the sum of nominal Asahikawa pupil-days and the existing Sapporo municipal primary pupil-days, divided by five times prefecture-wide May primary enrolment. For example, W32 rises from 34.85% to 41.09%. The calculation holds May counts fixed and carries Sapporo’s published school exceptions. New Year’s Day and Coming of Age Day account for the two excluded Asahikawa winter weekdays. [Sapporo calculation and known coverage bounds](2026-12-09_will_sapporo_term_gaps_and_holidays.md)

## Source checks and replay

The raw PDF downloaded on 13 December 2026 has SHA-256 `d911e8bcc30aeae3a17bb796b706417994515f39c9ea56694b49789f7db4baf3`. Its base32 SHA-1 matches the capture index at `DAZPTX75VDU3KVPNFI3WRKFBBSY5GCN4`. Poppler layout extraction and PyMuPDF word positions independently match all six closing and recess fields for all 84 rows. The matched roster counts are in `P745:P799` of the public primary sheet, with its total in `P800`. The 2014 Survey covers the primary school count in `2-1!H135`, city population totals in `2-3!D134` and `2-4!H134:K134`, and the prefecture denominator in `2-3!D6`. Junior-high counts are in `3-1!H135` and `3-4!H134:K134`. Both enrolment files match the existing SHA-256 pins. [Archive capture index](https://web.archive.org/cdx/search/cdx?url=www.city.asahikawa.hokkaido.jp%2Ffiles%2Fgakumu%2Fh26gakkougyoji.pdf&output=json&filter=statuscode%3A200) · [Enrolment pins](../data/sapporo-school-enrolment-sources.csv)

Use `pdftotext -layout` on the two-page PDF and read the first six month-day fields after each school name. For the enrolment join, normalize character width and match the Arabic digits in the six numbered primary names to the written numerals in the roster. Intersect each inclusive recess date range with nonholiday Monday–Friday dates in the `JP-01` complete training intervals of the [pinned staged weekly file](../data/analysis-inputs.toml), SHA-256 `bd99a425b5c5701c1c2f4b3483902e384de0be847c0547f66fd63bad91a2fe1e`. Multiply each week’s count by 16,016. The [Sapporo replay command](2026-12-09_will_sapporo_term_gaps_and_holidays.md#reproduce-the-weekly-comparison) reproduced its published SHA-256 and supplies the separate primary pupil-days for the same weeks. Independent Python and SQLite weekday calculations agreed on every date. The join uses calendar dates and enrolment.

The FY2014 PDF records the planned dates in the April edition. The checked index yielded this one municipal edition under the archived filename pattern. Citywide FY2013, FY2015 and FY2016 editions remain open. The [Kagura and Atago calendars](2026-12-09_will_asahikawa_primary_school_calendars.md) retain their separate campus scope in FY2015 and FY2016. Will can seek dated municipal schedule revisions, aggregate participation and the other years’ board tables before extending any weighted calendar series. [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)
