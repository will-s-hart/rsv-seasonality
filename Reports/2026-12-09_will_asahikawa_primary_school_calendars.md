# Dated primary school calendars in Asahikawa

9 December 2026 · Starting main `3f9237670a958e0ac02712b1c761dea592d8dfaa` · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

Atago Primary School in Asahikawa scheduled summer break from 23 July through 16 August 2016. The break contains **16 weekdays beyond statutory holidays across four complete Hokkaido training weeks**. The campus had 372 pupils on 1 May 2016, or 2.34% of Asahikawa and 0.15% of Hokkaido primary enrolment across all operators. The original FY2016 calendar and the May school-level count scope the comparison to this campus. [Atago FY2016 calendar](https://web.archive.org/web/20160615103225id_/http://www.asahikawa-hkd.ed.jp:80/atago-els/H28%20%E5%AD%A6%E6%A0%A1%E6%9A%A6.pdf) · [2016 prefectural school directory](https://www.dokyoi.pref.hokkaido.lg.jp/hk/ksk/chousatoukei/gakkou-ichiran/2016gakkou-i.html)

| FY2016 calendar entry | Scheduled dates | Weekdays beyond statutory holidays in complete training intervals |
| --- | --- | ---: |
| Start-of-year break | 1–6 April 2016 | 4 across W13–W14 |
| Summer break | 23 July–16 August 2016 | 16 across W30–W33 |
| Winter break | 23 December 2016–16 January 2017 | 0 |
| End-of-year break and next opening | Break starts 25 March 2017. Opening ceremony on 6 April | Outside training |

The school prints the start and end of the summer and winter breaks and marks the 17 August and 17 January opening ceremonies. Mountain Day on 11 August is the only statutory weekday holiday in its summer break. The 23 December holiday is its only winter break weekday within a complete training interval. The week beginning 26 December crosses the retrospective training cutoff and stays unassigned. The May enrolment weight is applied to summer. The April entries supply calendar dates before the enrolment reference date. [Cabinet Office holiday subset](../data/pilots/japan-holidays/) · [Complete local interval rule](../notes/modelling-methodology.md#retrospective-surveillance-cutoffs)

## Comparison with Sapporo’s municipal schedule

Atago has a break day on 25 July and returns to school before the default Sapporo primary schedule. Its 17 August opening leaves three fewer summer break weekdays in W33. In that week Atago contributes **744 scheduled pupil-days** across 15–16 August. The Sapporo weighted series includes Fuku-i and Konan at their published dates. Adding Atago’s two weekdays raises the documented share of Hokkaido primary pupil-weekdays in W33 from 35.9264% to 35.9864%. The denominator is five days times 248,124 pupils. This calculation uses May enrolment as a summer weight. [Sapporo municipal and exception replay](2026-12-09_will_sapporo_term_gaps_and_holidays.md)

| Complete diagnosis week | Atago break weekdays beyond statutory holidays | Sapporo default primary gap weekdays beyond statutory holidays | Atago scheduled pupil-days | Sapporo municipal scheduled primary pupil-days |
| --- | ---: | ---: | ---: | ---: |
| W30, 25–31 July | 5 | 4 | 1,860 | 354,813 |
| W31, 1–7 August | 5 | 5 | 1,860 | 445,710 |
| W32, 8–14 August | 4 | 4 | 1,488 | 356,568 |
| W33, 15–21 August | 2 | 5 | 744 | 445,710 |
| W34, 22–28 August | 0 | 0 | 0 | 852 |

## Kagura Primary School’s FY2015 schedule

Kagura’s calendar, printed 1 April 2015, lists the first term ending on 24 July, summer break starting on 25 July and the next term starting on 19 August. Its 17 nonholiday summer weekdays match the Sapporo default dates and fall in 2015 W31–W34. The August opening also agrees with an Asahi Primary School post describing the city’s term start. Kagura’s 294 May pupils account for 1.80% of Asahikawa and 0.12% of Hokkaido primary enrolment across operators. The two Asahikawa calendars cover different campuses and years. [Kagura FY2015 calendar](https://web.archive.org/web/20160321092511id_/http://www.asahikawa-hkd.ed.jp/kagura-els/%E3%82%B9%E3%82%AF%E3%83%BC%E3%83%AB%E3%82%AB%E3%83%AC%E3%83%B3%E3%83%80%E3%83%BC%EF%BC%88H27%29%20%20.pdf) · [Asahi Primary School post](https://web.archive.org/web/20160211155730id_/http://www.asahikawa-hkd.ed.jp:80/asahi-els/2015/08/5.html)

Kagura scheduled winter break from 25 December 2015 through 18 January 2016. The third term began on 19 January in the published schedule. Its 15 nonholiday weekdays equal the Sapporo default winter total. The locations differ on two dates. Kagura has one extra break weekday in 2015 W52 on 25 December. Sapporo has an extra gap weekday in 2016 W03 on 19 January. The Kagura calendar schedules learning sessions inside the listed summer and winter breaks, on 28–29 July and 14–15 January. Their attendance and coverage remain unresolved. [Kagura schedule](https://web.archive.org/web/20160321092511id_/http://www.asahikawa-hkd.ed.jp/kagura-els/%E3%82%B9%E3%82%AF%E3%83%BC%E3%83%AB%E3%82%AB%E3%83%AC%E3%83%B3%E3%83%80%E3%83%BC%EF%BC%88H27%29%20%20.pdf) · [2015 Sapporo schedule](https://web.archive.org/web/20150819004235id_/http://www.city.sapporo.jp:80/kyoiku/top/information/nittei.html)

## Source checks and replay

The school’s archived website supplies the one-page PDF titled `平成28年度【学校暦】` under the campus name `旭川市立愛宕小学校`. The 15 June 2016 capture has SHA-256 `c0df1ba7753289bf6894ede3044bb6561bc1ecf7eb0d5ebcd1d0e00580961df7` and CDX digest `TTSJ27XRRQXPNWYHDQAQYEWENCYG4XJJ`. Poppler’s layout extraction and a separate PDF word-coordinate check located the ceremony and break dates in their month columns. The original roster and School Basic Survey matched their published file pins. The roster’s public sheet gives 372 at `P768` for `愛宕` under `旭川市`. The 54 public rows sum to 15,437. The national school has 438 pupils. Their combined total of 15,875 matches `3-3!D134` of the survey, whose Hokkaido total is `3-3!D6`. [School PDF](https://web.archive.org/web/20160615103225id_/http://www.asahikawa-hkd.ed.jp:80/atago-els/H28%20%E5%AD%A6%E6%A0%A1%E6%9A%A6.pdf) · [Existing 2016 source pins](../data/sapporo-school-enrolment-sources.csv)

The one-page Kagura calendar captured on 21 March 2016 has SHA-256 `bff7ac29cee40d83a62e78c4b2735be38f620cacb5746a909de4f5dbf88c7b88` and CDX digest `2CTM7NYTLYH5SJ7PP4LIQBO55LZ7CEJC`. Both PDF extractions located the break boundaries and listed learning sessions. The SHA-pinned 2015 public roster lists Kagura in `P769`. Asahikawa’s public roster has 55 schools and 15,873 pupils, and the national school has 430. The total of 16,303 agrees with the 2015 School Basic Survey at `2-3!D134`. The survey’s Hokkaido total is 252,482 at `2-3!D6`. [Existing 2015 source pins](../data/sapporo-school-enrolment-sources.csv)

The weekly calculation used the staged panel at SHA-256 `bd99a425b5c5701c1c2f4b3483902e384de0be847c0547f66fd63bad91a2fe1e`. Select `JP-01` and `strict_period=train`, intersect the break intervals with the Monday–Friday dates in each week, and remove dates in the committed holiday subset. For the weighted Atago comparison, multiply the summer counts by 372 and compare them against the primary rows in the Sapporo replay. An independent weekday-date calculation matched the selected complete diagnosis weeks and counts. The inputs to this calculation are dates and enrolment. [Pilot staging instructions](../notes/modelling-methodology.md#first-pilot-inputs) · [Sapporo replay command](2026-12-09_will_sapporo_term_gaps_and_holidays.md#reproduce-the-weekly-comparison)

Other dated records identify follow-up points. A district council calendar issued on 20 December 2013 lists a 20 January 2014 opening and a 25 March closing ceremony for city primary and middle schools. A separate Daiba Primary School archive preserves the index of its FY2015 calendar, whose linked PDF was unavailable. Will can seek the historical Board of Education schedules and named exceptions, campus revisions, and dates and attendance for the other schools and pre-primary care settings before expanding the Hokkaido comparison. [Kamui district issue 5, p. 1](https://www.city.asahikawa.hokkaido.jp/kurashi/408/machikyou/p006424_d/fil/kamui_news5.pdf) · [Daiba Primary School calendar index](https://web.archive.org/web/20151006001924id_/http://www.asahikawa-hkd.ed.jp:80/daiba-els/2015/08/27.html)
