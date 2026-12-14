# Regional checks on weekly Japan sentinel denominators

Use the final NESID Table 14-1 paediatric site count as the exposure in the retrospective pilot. Hokkaido's Infectious Disease Surveillance Center and Okinawa's annual surveillance reports publish weekly counts and reports per site for the same paediatric network. Their non-RSV tables provide a second check on the exposure used by the pilot. Both prefectural publications are derived from NESID reporting, so agreement corroborates the tabulation across publications. [Hokkaido data](https://www.iph.pref.hokkaido.jp/kansen/sitemap.html) · [Okinawa yearbooks](https://www.pref.okinawa.jp/iryokenko/shippeikansensho/1005861/1018594/1018555/1006228.html) · [Pilot exposure](../modelling-methodology.md#first-pilot-inputs)

## Reconstruction and comparison

For each native diagnosis week, pair the exact count with the printed per-site rate separately for group A streptococcal pharyngitis, infectious gastroenteritis and hand, foot and mouth disease. Intersect the positive integer site counts whose exact count per site is within half a hundredth of each printed rate. Include both rounding endpoints. All-zero and blank pairs can leave a health-centre area unidentified. Validate that area case counts sum to their published prefecture total for all three streams. Compare the local interval to the archived JIHS preliminary interval and the final NESID site count. The archived interval uses the nine existing non-RSV controls. [Preliminary method](japan-preliminary-sentinel-sites-2013-2019.md) · [Final workbook pins](../../scripts/surveillance_sources.sha256)

| Prefecture | Local weeks | Unique regional denominator | Regional interval includes final | Regional and preliminary intervals overlap | Preliminary interval includes final |
| --- | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | 365 | 364 | 360 | 357 | 362 |
| Okinawa | 365 | 365 | 365 | 361 | 361 |

The Hokkaido regional series implies 143 or 144 sites for 2015 W01. Both national releases support 143. On five weeks the regional denominator differs from the final count by one site. The archived JIHS denominator agrees with the final count on all five.

| Hokkaido diagnosis week | Regional | JIHS preliminary | NESID final |
| --- | ---: | ---: | ---: |
| 2013 W03 | 143 | 142 | 142 |
| 2013 W14 | 143 | 142 | 142 |
| 2013 W15 | 143 | 142 | 142 |
| 2015 W33 | 142 | 143 | 143 |
| 2017 W40 | 138 | 139 | 139 |

On three other Hokkaido weeks and four other Okinawa weeks, the regional denominator matches final and differs from the archived figure. For Hokkaido 2019 W01 the regional figure is 134 and the same-week archive still supports 134–135. Keep both archive endpoints with the archived RSV count under the existing vintage sensitivity. The three releases can differ, and the evidence gives no basis to substitute one release’s denominator into another release’s count. [Paired-vintage audit](../../Reports/2026-12-06_will_japan_paired_reporting_vintages.md)

## When Hokkaido publicly revised the 2018 rates

The archived prefectural tables show the W16 RSV rate changing from 1.21 to 1.19 between the 2 and 9 May 2018 captures, and the W32 rate from 0.36 to 0.38 between the 22 and 29 August captures. In both weeks the early nine-disease and RSV rate vector agrees with the archived national CSV. The later vector matches the retained Hokkaido CSVs and the final NESID tables. The two revised weeks imply two additional sites apiece. The W16 RSV count stays at 168 and the W32 count rises from 49 to 53. These are observed public revision windows. The sources leave the dates and reasons for individual site submissions or designation changes open. [Capture comparison and replay](../../Reports/2026-12-09_will_hokkaido_sentinel_revision_dates.md)

The expanded Hokkaido audit verifies a further eleven visible RSV rate revisions. Early 2018 W40 and W41 pages differ from the same-week national preliminary vectors, so their RSV counts and exposures remain unknown. Five original 2015–2016 prefectural weekly CSVs provide actual count and rate pairs. Keep those pairs with their capture dates and use the site estimates inferred from the nine non-RSV rate controls. [Expanded capture replay](../../Reports/2026-12-10_will_hokkaido_weekly_publication_vintages.md)

The exact 9 January 2019 capture shows 2.14 for 2018 W51, compared with 2.04 on 2 January. The paired national rapid and final series give 286 and 300 reports respectively, both on 140 sites. The revised Hokkaido page’s captured server modification date is 8 January. Use the capture dates to bound what was visible and keep the native diagnosis intervals in the retrospective comparison. [Year-end capture replay](../../Reports/2026-12-12_will_hokkaido_2018_yearend_revision.md)

## The 2019 accession holiday

All three sources give 139, 119 and 139 Hokkaido sites in weeks 17–19, and 34, 30 and 34 Okinawa sites. Okinawa’s local area counts reconstruct all six denominators in each of these weeks. Central fell from 12 to 10 and Naha City from 7 to 5, and both recovered in week 19. The other four areas kept the same denominator through the three weeks. The year-end roster counts were 12 and 7 in those two areas and 34 prefecture-wide. [Okinawa 2019 surveillance yearbook, parts 1 and 4](https://www.pref.okinawa.jp/iryokenko/shippeikansensho/1005861/1018594/1018555/1006228.html)

The Hokkaido source retains 30 areas. Exact denominators cover 28 areas in week 17, 26 in week 18 and 28 in week 19. The known areas sum to 136, 112 and 135 sites. Sapporo stayed at 37. Eleven areas had an exact decrease from both flanks, including Ebetsu from 5 to 2 and Asahikawa City and municipal Hakodate each down by 2. The remaining four unconstrained week 18 areas account for seven sites in total. The source does not identify their individual counts. [Hokkaido regional data](https://www.iph.pref.hokkaido.jp/kansen/603/data.html)

Otaru's public health centre explains that its weekly rate uses the number of sites that submitted a report. The later NESID system manual describes registering an open site's zero report and leaving the week unregistered when the site could not see patients. These documents postdate the pilot and establish the distinction in the documented procedures. The historical weekly series varies even while Okinawa's designated roster count is stable. Keep these weekly exposures with their own release when testing reporting assumptions. Site-specific submissions, opening hours and RSV test eligibility and volume would be needed to infer the cause of the changes or estimate a coverage correction. [Otaru methodology](https://www.city.otaru.lg.jp/docs/2020101600785/) · [NESID system manual, page 52](https://cmbk.or.jp/wp-content/uploads/2025/07/493f8a856755521b42225c3cb48e80ef.pdf#page=52) · [Statutory holiday dates](weekly-reporting-qa-2013-2019.md#japan-statutory-holidays)

## Replay

Download the 28 original files by URL and filename from the [prefectural source receipts](../../data/japan-regional-sentinel-sources.csv). Stage the seven final Table 14-1 workbooks and the complete 365-file JIHS preliminary series using their [final](surveillance-audit-2013-2019.md#reproduce-the-tabulations) and [preliminary](japan-preliminary-sentinel-sites-2013-2019.md) source instructions. The replay checks all file digests and uses `pdftotext` for the Okinawa ZIP members. Outputs are the 730 prefecture-weeks and 108 health-centre-area weeks around the 2019 holiday. Blank area bounds indicate that the three controls have no positive printed rate. The replay uses only non-RSV count and rate pairs and final site counts.

```sh
python3 -B scripts/check_japan_regional_sentinel_sites.py \
  "$REGIONAL_INPUTS" "$FINAL_WORKBOOKS" "$PRELIMINARY_WEEKLY_CSVS" \
  > results/japan-regional-sentinel-sites.csv
```
