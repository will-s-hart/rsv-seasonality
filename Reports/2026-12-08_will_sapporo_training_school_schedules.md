# Sapporo’s municipal term schedules cover four training years

8 December 2026 · Starting main `207021120a513a2019064bcb1b27578ec3086f79`

Archived Sapporo Board of Education schedules give the city’s default municipal kindergarten and elementary school term dates for fiscal years 2013–2016. Their summer, winter and spring intervals contain at least one Monday–Friday date in **38 of Hokkaido’s 207 complete diagnosis weeks**. The named school exceptions add one more week, 2016 W34. The records establish scheduled dates for Sapporo’s municipal institutions. Enrolment weights, schedules for other Hokkaido municipalities and dates and attendance for younger children in nursery care remain open. [Earlier 2018 campus check](2026-12-06_will_japan_school_calendar_support.md) · [Nursery enrollment source scope](../notes/audits/japan-nursery-enrollment-2013-2019.md#source-scope)

| Fiscal year | Default summer gap for city elementary schools | Municipal kindergarten summer gap | Complete diagnosis weeks touched by either summer gap |
| --- | --- | --- | --- |
| 2013 | 26 July–19 August · 17 weekdays | 25 July–18 August · 17 weekdays | W30–W34 |
| 2014 | 26 July–19 August · 17 weekdays | 26 July–19 August · 17 weekdays | W31–W34 |
| 2015 | 25 July–18 August · 17 weekdays | 25 July–18 August · 17 weekdays | W31–W34 |
| 2016 | 26 July–21 August · 19 weekdays | 26 July–21 August · 19 weekdays | W30–W33 |

The city directs the joint elementary and middle school 福移小中学校 to follow the middle-school schedule. Those summer gaps contain 21, 20, 20 and 22 weekdays in the four years. The city separately gives 幌南小学校 a 31 July–24 August gap in 2014 and a 29 July–22 August gap in 2016. Each contains 17 weekdays. In 2016 both exceptions extend the supported calendar to W34, with three and one weekdays in that week, respectively. [2014 calendar and its footnotes](https://web.archive.org/web/20150105023108id_/http://www.city.sapporo.jp:80/kyoiku/top/information/nittei.html) · [2016 calendar and its footnotes](https://web.archive.org/web/20160416155427id_/http://www.city.sapporo.jp:80/kyoiku/top/information/nittei.html)

The default winter gaps are 26 December–19 January for the first three fiscal years and 23 December 2016–17 January 2017 for the fourth. The kindergarten spring gaps run from 26 March to 6 April after FY2013–2015. The elementary gaps end on 6 April after FY2013 and 5 April after FY2014 and FY2015. The FY2016 spring gap falls in 2017. The first three winters and springs contribute 13 and seven complete training weeks, respectively. The December 2016 winter segment contributes one weekday in W51. The complete-interval rule retains all five weekdays in 2015 W53 and leaves 2016 W52 unassigned. [Complete local interval rule](../notes/modelling-methodology.md#retrospective-surveillance-cutoffs)

## Source verification

The city archive captures identify the schedule year and mark the kindergarten, elementary and middle school columns in the first table. Use the dates strictly between the adjacent term ceremonies, including the published exception footnotes, and count Monday–Friday dates without removing public holidays. The older pages' explicit vacation rows have empty date cells in these captures. The calculated spans are therefore term gaps. The dates and Japanese weekday labels agree with the Gregorian calendar. I compared the selected term dates and footnotes across ten raw replies and matched each reply to its Internet Archive CDX payload digest. The live historical URL returned HTTP 404, so the verification used archived copies of the publisher’s page. [Original city URL](https://www.city.sapporo.jp/kyoiku/top/information/nittei.html) · [Capture index](https://web.archive.org/cdx/search/cdx?url=www.city.sapporo.jp%2Fkyoiku%2Ftop%2Finformation%2Fnittei.html&from=2013&to=2018&output=json&filter=statuscode%3A200)

| Fiscal year | Sapporo city schedule capture | Raw HTML SHA-256 |
| --- | --- | --- |
| 2013 | [27 May 2013](https://web.archive.org/web/20130527134200id_/http://www.city.sapporo.jp:80/kyoiku/top/information/nittei.html) | `46cca1dc057c212850904c2422024b1bc32f07d0a2dc7ba2de2157e077ef703b` |
| 2014 | [5 January 2015](https://web.archive.org/web/20150105023108id_/http://www.city.sapporo.jp:80/kyoiku/top/information/nittei.html) | `5957cbb9f9b5032f87c073d6e48906651a81e36ef53b3eec0344a9b0fefce6dc` |
| 2015 | [19 August 2015](https://web.archive.org/web/20150819004235id_/http://www.city.sapporo.jp:80/kyoiku/top/information/nittei.html) | `c78fa5790050fd79fe13e49a4426b673cb0db3f4f856fbce5b0c3ccbd5292027` |
| 2016 | [16 April 2016](https://web.archive.org/web/20160416155427id_/http://www.city.sapporo.jp:80/kyoiku/top/information/nittei.html) | `0ec8bddd30f354801a4935e7b983e9f930cb4dca8423effc108307dcd5707d65` |

The weekday calculation used location, date and split fields of the weekly panel at SHA-256 `bd99a425b5c5701c1c2f4b3483902e384de0be847c0547f66fd63bad91a2fe1e`. All 207 complete Hokkaido keys agreed with the source week labels. An independent interval calculation matched the 38 default weeks and the exception in W34. Will can seek dated facility rosters, revision records and separately defined attendance counts before comparing childcare coverage across the pilot prefectures. [Panel input pin](../data/analysis-inputs.toml) · [Published enrollment limits](../notes/audits/japan-nursery-enrollment-2013-2019.md#replay-and-next-use)
