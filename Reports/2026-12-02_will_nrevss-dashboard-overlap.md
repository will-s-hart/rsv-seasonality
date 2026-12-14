# Historical and dashboard NREVSS overlap

2 December 2026 · Starting commit `1c12d8c57f96e5c9898887b272c49446321777e8`

I compared the original historical CDC PCR export with the NREVSS dashboard's same-week regional RSV counts. The dashboard export posted 27 November 2026 joined to every historical region-week in the 52-week overlap ending 27 June 2020. It showed asterisks for both counts in 102 of the 520 cells. For the 418 pairs with numeric counts, dashboard tests totalled 1,006,210 versus 944,225 in the historical release. Both counts agreed in 22 pairs overall and four of 212 comparable pairs within calendar 2019. [Source audit and reproduction](../notes/data-sources.md#historical-pcr-and-raw-dashboard-overlap)

I checked the historical file against the repository SHA-256, confirmed that a fresh dashboard retrieval returned identical bytes, and reproduced the paired statistics with an independent SQLite join. All 418 dashboard percentages agreed with their accompanying counts within the displayed rounding. The overlap gives no lab or specimen linkage and supplies no cause for differences across sources. The baseline retains the historical release. An extension still needs a pinned dashboard snapshot, checks of count availability in added years, and a documented treatment of the release change. [Analysis plan](../notes/archive/analysis-plan-2026-12-14.md#annual-nrevss-reported-pcr-positivity)

The same posting contains 3,860 region–weeks through 21 November 2026. Both counts are numeric on 3,432 rows. Among candidate Regions 1, 2 and 5, 109 of 156 region–weeks have both counts numeric in 2020, compared with 159 of 159 in 2022. [Calendar-year count availability](../notes/data-sources.md#count-availability-in-the-full-dashboard-posting)
