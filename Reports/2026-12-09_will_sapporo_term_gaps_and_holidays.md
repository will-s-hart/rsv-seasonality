# Sapporo municipal term gaps beyond statutory holidays

9 December 2026 · Starting main `dea8246cd4e5c04e3da0039005aade3c980a3299` · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The archived municipal schedules identify **152 Monday–Friday term-gap dates beyond statutory holidays across 38 complete Hokkaido training weeks**. In 29 of those weeks the statutory calendar has no Monday–Friday holiday. The published schedules cover Sapporo municipal primary schools and kindergartens. The enrolment evidence supports a weighted municipal comparison and bounds on its contribution to Hokkaido school calendars. [Archived term schedules](2026-12-08_will_sapporo_training_school_schedules.md) · [May enrolment reconciliation](2026-12-08_will_sapporo_school_enrolment_scope.md)

The staged panel and the native Monday–Sunday diagnosis calendar agree on all 207 training intervals. The Cabinet Office calendar supplies 57 statutory weekdays across 48 of those weeks. The first municipal term begins on 8 April 2013. The 13 earlier training weeks have a statutory calendar and missing municipal schedule fields. The complete-interval rule retains 2015 W53 and leaves 2016 W52 outside training. [Retrospective calendar](../notes/modelling-methodology.md#retrospective-surveillance-cutoffs) · [Cabinet Office subset](../data/pilots/japan-holidays/)

| School year | Default gap weekdays | Gap weekdays including named schools | Within statutory holidays | Beyond statutory holidays | Weeks with gap weekdays beyond statutory holidays |
| --- | ---: | ---: | ---: | ---: | ---: |
| 2013 | 43 | 47 | 2 | 45 | 11 |
| 2014 | 42 | 45 | 2 | 43 | 12 |
| 2015 | 42 | 45 | 2 | 43 | 10 |
| 2016 | 20 | 23 | 2 | 21 | 5 |
| Total | 147 | 160 | 8 | 152 | 38 |

Each date is counted once when any included group has a gap between two term ceremonies, with the ceremony dates excluded. The named schedules add 13 dates and add 2016 W34 to the default week set. The 2016 W51 default gap date is 23 December, already in the statutory calendar. Fuku-i’s primary pupils follow the middle-school timetable in all four editions. Its summer gaps end later, and its first three winter gaps end earlier than the municipal primary gaps. The 2016 Fuku-i winter gap begins after the last complete training week. Konan has separate summer dates in 2014 and 2016. The scope follows the ordinary primary and kindergarten series. [Publisher's 2014 schedule and footnotes](https://web.archive.org/web/20150105023108id_/http://www.city.sapporo.jp:80/kyoiku/top/information/nittei.html) · [Publisher's 2016 schedule and footnotes](https://web.archive.org/web/20160416155427id_/http://www.city.sapporo.jp:80/kyoiku/top/information/nittei.html)

## May enrolment weighting

For each nonholiday weekday, multiply each documented group’s gap indicator by its 1 May headcount in the corresponding school year. Subtract the Fuku-i and, where applicable, Konan rosters from the default primary group before weighting. Treat winter and spring gaps as part of the school year whose ceremonies define them. This uses the city’s 89,427 count for 2014 primary pupils and retains the previously documented 18-pupil difference from the prefecture’s public roster. Weights measure scheduled pupil-days under a stable-enrolment assumption. Attendance, closures added after publication, pupil residence and nursery care need separate evidence. [Source ledger and enrolment pins](../data/sapporo-school-enrolment-sources.csv)

The municipal share divides the weighted days by five times municipal May enrolment. The Hokkaido lower endpoint divides the same known days by five times all-operator Hokkaido enrolment. The upper endpoint also assigns every nonholiday weekday to the pupils outside the documented municipal schedules. The endpoints bound calendar coverage under this convention. They allow a week to have very little known coverage even when city calendars add dates. [Ceremony and enrolment inputs](../data/sapporo-municipal-term-schedules.csv)

| Complete 2016 diagnosis week | Institution | Documented additional pupil-days | Municipal share of weekday pupil-days | Range using the Hokkaido denominator |
| --- | --- | ---: | ---: | ---: |
| W33, 15–21 August | Primary | 445,710 | 100% | 35.93–100% |
| W33, 15–21 August | Kindergarten | 3,325 | 100% | 1.22–100% |
| W34, 22–28 August | Primary | 852 | 0.19% | 0.069–64.14% |
| W34, 22–28 August | Kindergarten | 0 | 0% | 0–98.78% |

In W34, Fuku-i contributed three gap days for 89 primary pupils and Konan one for 585. Their overlap on Monday gives three distinct dates and 852 pupil-days. Will can obtain corresponding term records for other Hokkaido municipalities and Okinawa and verify dated school and nursery coverage before proposing a prefecture-wide comparison.

## Reproduce the weekly comparison

Run the following against the pinned bundle produced by the panel staging command. The weekly CSV emits calendar fields only. Missing schedule fields indicate weeks outside the archived municipal timetable. A zero indicates no additional gap evidence for the documented groups in that week. [Pilot staging command](../notes/modelling-methodology.md#first-pilot-inputs) · [Replay script](../scripts/check_sapporo_school_calendar.py)

```sh
mkdir -p data/processed
python -B scripts/check_sapporo_school_calendar.py path/to/staged/bundle \
    > data/processed/sapporo_term_gaps.csv
sha256sum data/processed/sapporo_term_gaps.csv
```

Output SHA-256 is `d2bb9fd2dee4d420f76e834eb0b1693557901b56a22246ba31827d8d5ef0bac0`. I checked the four raw archive captures against their SHA-256 and CDX payload digests and all 16 enrolment files against the source ledger. The Cabinet Office original reproduced the committed holiday subset byte for byte. A separate daily calculation transcribed the ceremony intervals and matched all 207 weekly dates, holiday and gap counts, enrolment-weighted days and bounds. The replay uses source keys and dates without reading the outcome fields.

All 222 Python fixtures, Julia 1.11.2 setup and Git whitespace checks passed. The command rejected a changed weekly bundle before writing CSV output.
