# Japan school calendar support in the pilot

6 December 2026 · Started from GitHub main `a58f0fe178457264d44c312d1c020cb2fb38b098`.

Two Sapporo primary schools scheduled 17 Monday–Friday days between their summer term ceremonies in 2018. The Kanegusuku primary school in Itoman scheduled 30. The overlap with six NESID diagnosis weeks was checked against both prefectures' pinned export. These are known school calendars for three campuses and one year. A prefecture-week calendar or childcare covariate still needs age and geographic coverage. [Source methods and limits](../notes/data-sources.md#archived-japan-school-calendar-support)

| Diagnosis week in 2018 | Inclusive local dates | Sapporo schools, weekdays between terms | Itoman school, weekdays between terms |
| --- | --- | ---: | ---: |
| 30 | 23–29 July | 2 | 5 |
| 31 | 30 July–5 August | 5 | 5 |
| 32 | 6–12 August | 5 | 5 |
| 33 | 13–19 August | 5 | 5 |
| 34 | 20–26 August | 0 | 5 |
| 35 | 27 August–2 September | 0 | 5 |

The calendar weekdays are the Monday–Friday dates strictly after the first ceremony and before the second. The Itoman school's explicitly labeled vacation interval also contains those same 30 weekdays. A date calculation using the native start and end dates matched all 12 prefecture-week keys and their held assignments. The source export verified all 29 surveillance pins. The calculation used the calendar and assignment columns and computed no held scores. Staff closure can be shorter than the scheduled term gap. The Sapporo dates for office closure were confirmed with a separate contemporaneous municipal survey.

Provider files read on 6 December 2026. The records below identify the source bytes and the relevant page.

| Publisher and record | Page | SHA-256 |
| --- | --- | --- |
| [Sapporo Tonden Primary School, household calendar](https://www16.sapporo-c.ed.jp/tonden-e/attach/get2/601/0) | 1 | `ee21c4995396c724d4f4935eb6b023d5d63b729a32c6b622e244f44d3d6be1dc` |
| [Sapporo Atsubetsu-Nishi Primary School, annual calendar](https://www16.sapporo-c.ed.jp/atsubetsunishi-e/attach/get2/1593/0) | 1–2 | `922c8824c26c47698cd8d8e670b6837f5186283a5efe557f12eadd82187ace3f` |
| [Itoman Kanegusuku Primary School, annual calendar](https://kanegusukus.school.city.itoman.okinawa.jp/nenkangyouji.pdf) | 1 | `47c0fd7566d76adc32cf3238634f07afc1644cd5a137730ca11f5d62927e1dde` |
| [Kawasaki municipal comparison of school-office closure](https://www.city.kawasaki.jp/980/cmsfiles/contents/0000096/96962/300530bunkyou1-6.pdf) | 1 | `24d1b7e021947ded23756ea41a729521a5f115e7a23f17637e18f0fd44800aae` |

Will can use dated board records and school or facility enrolment data to establish coverage for a wider comparison. Preserve the provider calendar and its edition separately from staff closure or enrolment. No case inference follows from this calendar audit alone.
