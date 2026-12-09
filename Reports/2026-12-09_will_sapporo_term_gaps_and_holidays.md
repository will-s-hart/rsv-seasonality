# Sapporo municipal term gaps beyond statutory holidays

9 December 2026 · Starting main `dea8246cd4e5c04e3da0039005aade3c980a3299` · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The archived municipal schedules identify **170 Monday–Friday term-gap dates beyond statutory holidays across 42 complete Hokkaido training weeks**. In 32 of those weeks the statutory calendar has no Monday–Friday holiday. The published schedules cover Sapporo municipal primary schools and kindergartens. The enrolment evidence supports a weighted municipal comparison and bounds on its contribution to Hokkaido school calendars. [Archived term schedules](2026-12-08_will_sapporo_training_school_schedules.md) · [May enrolment reconciliation](2026-12-08_will_sapporo_school_enrolment_scope.md)

The staged panel and the native Monday–Sunday diagnosis calendar agree on all 207 training intervals. The Cabinet Office calendar supplies 57 statutory weekdays across 48 of those weeks. The newly verified FY2012 timetable and May weights cover the 13 training weeks before 8 April 2013. An additional gap appears in four of those weeks. All 207 training weeks now have municipal schedule fields. The complete-interval rule retains 2015 W53 and leaves 2016 W52 outside training. [Retrospective calendar](../notes/modelling-methodology.md#retrospective-surveillance-cutoffs) · [Cabinet Office subset](../data/pilots/japan-holidays/)

| School year | Default gap weekdays | Gap weekdays including named schools | Within statutory holidays | Beyond statutory holidays | Weeks with gap weekdays beyond statutory holidays |
| --- | ---: | ---: | ---: | ---: | ---: |
| 2012 | 19 | 19 | 1 | 18 | 4 |
| 2013 | 43 | 47 | 2 | 45 | 11 |
| 2014 | 42 | 45 | 2 | 43 | 12 |
| 2015 | 42 | 45 | 2 | 43 | 10 |
| 2016 | 20 | 23 | 2 | 21 | 5 |
| Total | 166 | 179 | 9 | 170 | 42 |

Each date is counted once when any included group has a gap between two term ceremonies, with the ceremony dates excluded. The named schedules add 13 dates and add 2016 W34 to the default week set. The 2016 W51 default gap date is 23 December, already in the statutory calendar. Fuku-i’s primary pupils follow the middle-school timetable in all five editions. Its summer gaps end later, and its FY2012–2015 winter gaps end earlier than the municipal primary gaps. The 2016 Fuku-i winter gap begins after the last complete training week. Konan has separate summer dates in 2014 and 2016. The scope follows the ordinary primary and kindergarten series. [Publisher's 2014 schedule and footnotes](https://web.archive.org/web/20150105023108id_/http://www.city.sapporo.jp:80/kyoiku/top/information/nittei.html) · [Publisher's 2016 schedule and footnotes](https://web.archive.org/web/20160416155427id_/http://www.city.sapporo.jp:80/kyoiku/top/information/nittei.html)

## The first 13 training weeks

The Sapporo Board of Education page captured on 21 April 2012 labels the timetable FY2012. Its decoded HTML has SHA-256 `5d5647837cb062945d821d0fb1523ea2d5b96c59023db86687607ac39d289ee3`, and its CDX payload digest is `THVCTKIBYG7U6XOPO7SDSI5N3JI7I77D`. The kindergarten and primary winter gap contains 7–11 and 15–18 January, after removing the statutory holiday on 14 January. Fuku-i's third term begins on 15 January. All three schedules give 26–29 March and 1–5 April as nonholiday weekdays before the next term. The other nine early training weeks have zero documented additional gap days. [FY2012 municipal schedule](https://web.archive.org/web/20120421100036id_/http://www.city.sapporo.jp:80/kyoiku/top/information/nittei.html)

| Complete 2013 diagnosis week | Additional dates | Municipal primary pupil-days | Municipal kindergarten pupil-days |
| --- | ---: | ---: | ---: |
| W02, 7–13 January | 5 | 449,110 | 4,890 |
| W03, 14–20 January | 4 | 358,880 | 3,912 |
| W13, 25–31 March | 4 | 359,288 | 3,912 |
| W14, 1–7 April | 5 | 449,110 | 4,890 |

The original May 2012 city tables and public rosters agree on 89,822 Sapporo municipal primary pupils and 978 municipal kindergarten pupils. The all-operator roster totals match the School Basic Survey in Sapporo and Hokkaido. Municipal enrolment accounts for 33.89% of the 265,023 Hokkaido primary pupils and 1.49% of the 65,725 Hokkaido kindergarten pupils. Fuku-i contributes 102 primary pupils. The prefecture’s 2012 rosters report enrolment in column K for kindergarten, Q for public primary, and N for national and private primary, with municipality in column C. These May 2012 counts supply the FY2012 weights directly. [City tables](https://www.city.sapporo.jp/kyoiku/top/data/data2012.html) · [Prefectural school rosters](https://www.dokyoi.pref.hokkaido.lg.jp/hk/ksk/chousatoukei/gakkou-ichiran/2012gakkou-i.html) · [School Basic Survey and file pins](../data/sapporo-school-enrolment-sources.csv)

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

Run the following against the pinned bundle produced by the panel staging command. The weekly CSV emits calendar fields only. A zero indicates no additional gap evidence for the documented groups in that week. [Pilot staging command](../notes/modelling-methodology.md#first-pilot-inputs) · [Replay script](../scripts/check_sapporo_school_calendar.py)

```sh
mkdir -p data/processed
python -B scripts/check_sapporo_school_calendar.py path/to/staged/bundle \
    > data/processed/sapporo_term_gaps.csv
sha256sum data/processed/sapporo_term_gaps.csv
```

Output SHA-256 is `398129219157705898003499cf00de0a529bbddf0301a07913a9ebdef9981c04`. I checked the five raw archive captures against their SHA-256 and CDX payload digests and all 20 enrolment files against the source ledger. The Cabinet Office original reproduced the committed holiday subset byte for byte. A separate daily calculation transcribed the ceremony intervals and matched all 207 weekly dates, holiday and gap counts, enrolment-weighted days and bounds. The FY2012 extension reproduced the previous 194 documented weekly rows unchanged. The replay uses source keys and dates without reading the outcome fields.

All 222 Python fixtures, Julia 1.11.2 setup and Git whitespace checks passed. The command rejected a changed weekly bundle before writing CSV output.
