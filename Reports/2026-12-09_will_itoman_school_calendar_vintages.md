# Kanegusuku Primary School’s 2015 term calendar

9 December 2026 · Starting GitHub main `dea8246cd4e5c04e3da0039005aade3c980a3299` · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

Kanegusuku Primary School in Itoman scheduled its first-term closing ceremony for Friday **17 July 2015** and its second-term opening ceremony for Tuesday **1 September 2015**. The 45 calendar days between the ceremonies contain **31 Monday–Friday dates**, including public holidays. The one-page calendar identifies itself as FY2015 (平成27年度) and is dated 15 May 2015. It establishes the planned dates at one primary school. [FY2015 school calendar](https://kanegusukus.school.city.itoman.okinawa.jp/pdf/h27%20nennkangyoujiyoteihyou00.pdf)

| Kanegusuku edition | First-term closing ceremony | Second-term opening ceremony | Monday–Friday dates between |
| --- | --- | --- | ---: |
| 2015, printed 15 May | Friday 17 July | Tuesday 1 September | 31 |
| 2017, printed 12 April | Thursday 20 July | Friday 1 September | 30 |
| 2018, annual edition | Friday 20 July | Monday 3 September | 30 |

The FY2017 campus PDF is still served under a filename beginning with `h28`, which would ordinarily denote 2016. The school's archived menu links that exact filename. The PDF heading says FY2017 (平成29年度), gives 12 April 2017 and matches the 2017 weekday grid. The FY2018 calendar was verified in the earlier comparison. Dated plans for FY2013, FY2014 and FY2016 remain open. [Archived menu](https://web.archive.org/web/20180513020222id_/http://kanegusukus.school.city.itoman.okinawa.jp/top-hidari.html) · [FY2017 school calendar](https://kanegusukus.school.city.itoman.okinawa.jp/pdf/h28%20nennkangyoujiyoteihyou00.pdf) · [FY2018 calendar comparison](2026-12-06_will_japan_school_calendar_support.md)

## Municipal rule and historical records

Itoman’s official index identifies 糸満市立学校管理規則 as Board of Education Rule No. 1 of 23 January 2001. The displayed consolidation records an original effective date of 1 April 2001 and includes Rule No. 2 of 28 January 2016, effective 1 February 2016. The consolidation, marked effective 1 July 2025, covers city primary and junior high schools in Article 1. Articles 3 and 4 currently give three terms and a 21 July–24 August default summer vacation. Article 5 allows the education board to approve changed instruction days or lessons during long breaks. It also allows advance notification for certain planned events. Article 9 provides for emergency closures and reporting. The supplementary provisions include separate FY2020 and FY2021 exceptions. The amendment history gives effective dates. The operative 2013–2016 text and school-level decisions remain to be recovered. [City ordinance index](https://www.city.itoman.lg.jp/soshiki/1/2164.html) · [Archived education chapter](https://web.archive.org/web/20241211074508id_/https://www1.g-reiki.net/itoman/reiki_taikei/r_taikei_07_02.html) · [Current rule](https://www1.g-reiki.net/itoman/reiki_honbun/q910RG00000675.html) · [Public relay used to read the Japanese text](https://www1-g--reiki-net.translate.goog/itoman/reiki_honbun/q910RG00000675.html?_x_tr_sl=ja&_x_tr_tl=en&_x_tr_hl=en)

Will can seek the operative versions of Articles 3–5 and the 2012 and 2016 amending instruments from the city education board. The school-level records to seek are the FY2013, FY2014 and FY2016 annual event plans (年間行事計画), dated revisions circulated to families, and corresponding approvals and advance notifications for changed school days, including the two Article 5 approval forms (振替授業実施承認申請書 and 授業実施承認申請書). The school's historical ledger (学校沿革誌) is another lead. The city’s school records rule lists permanent retention for that ledger and five years for school diaries and education plans. Verify which historical records still exist before drawing on them. Keep campus schedules, office closures, and younger children's care and attendance evidence at their respective scopes. [School records rule, Article 18 and table 2](https://web.archive.org/web/20251006211540id_/https://www1.g-reiki.net/itoman/reiki_honbun/q910RG00000270.html) · [Itoman enrolment evidence and facility scope](2026-12-08_will_itoman_school_enrolment_scope.md)

## Source checks

Two direct downloads on 9 December reproduced both school PDF digests. The server returned 28 May 2015 and 12 April 2017 as their respective Last-Modified dates. The exact first public posting dates remain unresolved. The archived menu points to the FY2017 file. The archive availability search returned no capture of the exact PDF. The official rule body returned HTTP 403 from this runner. The archived catalogue identifies the rule, and the public relay returned its consolidated Japanese text.

| Source | SHA-256 |
| --- | --- |
| FY2015 school calendar, page 1 | `1023c7a9f7005b775848f3d94f850061f9a02ca0fd388566472e8b9cca80941f` |
| FY2017 school calendar, page 1 | `1fe5546de8ac42e997774349f238e2131e9ad7471c0648888a488bd02502874a` |
| 13 May 2018 archive of the school menu | `129afd2f22569fd8e1229b3c3298bd62643bf8cf75d9a85b967a6b6e408b9c7a` |
| 11 December 2024 archive of the education chapter | `73b13dcd78df1d4db397b8dd264eb74c1c4f78ce8542f886b39ae1ba7e602866` |
| School management rule, captured relay HTML | `e289edeb51ed51f3baec1ce2778b3d26480542e8c9c004cd71b23d05324c0d86` |
| 6 October 2025 archive of the school records rule | `13e887002ba0b1ba01a0323c4d737f014c434e0c5a772c334ba8ed66d1445833` |

The school files remain with the publisher. To replay the count, read page 1 with `pdftotext -layout` and locate the July `１学期終業式` and September `２学期始業式` cells, allowing for different digit widths and the abbreviated FY2017 September label. Count Monday–Friday dates strictly between the ceremonies. The count describes the calendar interval and treats public holidays and staff workdays according to their weekday alone.
