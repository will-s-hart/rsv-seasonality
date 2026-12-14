# Enrolment in Itoman primary schools and kindergartens

8 December 2026 · Starting main cb046e53a64152e5ae1a174a5ce257de957ed2ea · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

Itoman’s ten public primary schools accounted for **4.26–4.34%** of Okinawa’s primary enrolment at the 1 May census dates from 2013 through 2016. The city’s public kindergartens accounted for **2.17–3.20%** of all Okinawa kindergarten enrolment, and all Itoman kindergartens together accounted for **4.00–4.77%**. These are counts at reporting schools. The national, prefectural and city publications use the School Basic Survey returns. [MEXT survey](https://www.mext.go.jp/b_menu/toukei/chousa01/kihon/1267995.htm) · [Okinawa final annual survey reports](https://www.pref.okinawa.jp/toukeika/school/school_index.html) · [Itoman statistical reports](https://www.city.itoman.lg.jp/soshiki/6/11735.html)

| 1 May | Itoman primary pupils | Okinawa primary pupils | Itoman share | Itoman public kindergarten | Itoman private kindergarten | Itoman kindergarten total | Okinawa public kindergarten | Okinawa kindergarten total | Itoman public / Okinawa total | Itoman total / Okinawa total |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 2013 | 4,289 | 98,913 | 4.34% | 570 | 281 | 851 | 13,589 | 17,824 | 3.20% | 4.77% |
| 2014 | 4,230 | 98,511 | 4.29% | 531 | 280 | 811 | 13,648 | 17,923 | 2.96% | 4.52% |
| 2015 | 4,230 | 99,115 | 4.27% | 483 | 298 | 781 | 13,051 | 17,006 | 2.84% | 4.59% |
| 2016 | 4,244 | 99,631 | 4.26% | 364 | 308 | 672 | 12,782 | 16,794 | 2.17% | 4.00% |

The city table gives **670** pupils at Kanegusuku Primary School on 1 May 2016. Its six grade count pairs sum to 341 boys and 329 girls. Kanegusuku accounted for **15.79%** of Itoman’s primary pupils and **0.67%** of Okinawa’s primary pupils that year. The calendar already on file is for 2018. Dated schedules for the training years and for the other schools remain open. [Itoman Statistical Report, Tables 10-3 and 10-4](https://www.city.itoman.lg.jp/uploaded/attachment/10270.pdf#page=134) · [2018 Kanegusuku calendar](2026-12-06_will_japan_school_calendar_support.md)

Itoman had ten public kindergartens in 2015 and eight in 2016. Okinawa’s 2016 appendix records closure of the Makabe and Kyan kindergartens and opening of the same-named integrated early-childhood centres. The 2016 survey counts 135 children at two public integrated centres in Itoman and 134 at one private integrated centre. Of the 269 children in this separate category, 94 were ages zero through two. The 2015 edition records zero Itoman enrolments in the integrated category. Keep these counts with their age and facility definitions. Individual enrolment histories would require linked records. [2016 Okinawa tables and Appendix 1](https://www.pref.okinawa.jp/toukeika/school/2016/table_k.html) · [Nursery survey scope](../notes/audits/japan-nursery-enrollment-2013-2019.md#source-scope)

## Reproduce the reconciliation

The [source ledger](../data/itoman-school-enrolment-sources.csv) records the original URLs, the reference dates, the published editions and 26 SHA-256 pins. The city PDF is the 2016 edition published in July 2017. Use Tables 10-1 to 10-4 on printed pages 112–113, PDF pages 133–134. [2016 city report](https://www.city.itoman.lg.jp/uploaded/attachment/10270.pdf#page=133)

| Publication | Tables and cells used |
| --- | --- |
| e-Stat national municipal workbooks | Under the Okinawa header (沖縄県), read the prefectural 計 and Itoman 糸満市 rows. Use columns B–D for total, male and female. Primary enrolment is in sheets SYT20050 for all operators and SYT20052 for public. Kindergarten is in SYT20557, SYT20559 and SYT20560 for all operators, public and private. Integrated centres are in SYT21410, SYT21412 and SYT21413 in the 2015 and 2016 workbooks. |
| Okinawa final workbooks | Read columns D–F of primary Table 13 in 2013–2014 or Table 19 in 2015–2016, using the public Itoman row, public prefecture subtotal and current-year all-operator prefecture row. For kindergarten use columns F–H in Table 3, and columns H–J in 2013 or F–H thereafter in private Table 6. The Itoman public and private integrated-centre counts are at column P of 2016 Table 9 and column L of Table 12. Appendix 1 gives the named closures and openings. |
| Itoman Statistical Report | Read public kindergarten headcounts in Table 10-2, primary headcounts in Table 10-3 and grade-by-sex counts in Table 10-4. Divide each Itoman count by the matching Okinawa all-operator count for the institution type and year. |

The replay matched the annual primary and kindergarten totals and sex counts across the publisher tables for the operator categories available at each geography. All 48 annual Itoman primary grade-by-sex cells agree across the three publications. The 2016 city rows sum to 4,244 across ten primary schools and to 364 across eight public kindergartens. Each primary school row also reconciles to its grade-by-sex counts. Year-matched schedules, attendance and cross-municipality enrolment remain evidence gaps.
