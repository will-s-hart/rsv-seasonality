# Japan’s cumulative RSV tables at the two internal cutoffs

10 December 2026 · Starting GitHub main `dbbfaec5bcad0674848e51a7b34867bc1444405f` · [Cutoff issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

The paired IDWR files for weeks 47–52 in 2016 and 2017 show two distinct effects. The increment between consecutive cumulative totals differs from the newly reported weekly total at every national transition checked. Also, the site count implied by the cumulative RSV count and rate is incompatible with the weekly exposure in all 12 national editions. In Hokkaido, all six 2017 cumulative releases imply 140 sites and the corresponding weekly releases imply 139. The Okinawa files agree on 34 in both series throughout. A release-date sensitivity needs the weekly count with the weekly exposure from the same edition. [New cumulative file pins](../data/japan-idwr-split-cumulative-sources.csv) · [Existing notice and weekly file pins](../data/japan-idwr-preliminary-2013-2019.csv)

## Earlier weeks change between editions

The IDWR notices describe the cumulative figures as retabulated year-to-date totals starting at W01. For each transition, subtract the preceding cumulative total and the current issue’s weekly count from the current cumulative total. The result measures the net change in the totals assigned to earlier weeks between the two editions. Identifying individual revised weeks requires a separate correction history. [2016 W50 notice](https://id-info.jihs.go.jp/niid/ja/data/6966-idwr-sokuho-data-j-1650.html) · [2017 W50 notice](https://id-info.jihs.go.jp/niid/ja/data/7737-idwr-sokuho-data-j-1750.html)

| Current week | Recorded posting date | National weekly reports | National cumulative reports | Net earlier-week change, national | Hokkaido | Okinawa |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 2016 W47 | 6 December 2016 | 3,222 | 91,984 | — | — | — |
| 2016 W48 | 13 December 2016 | 3,054 | 95,044 | +6 | +1 | 0 |
| 2016 W49 | 20 December 2016 | 2,950 | 98,035 | +41 | 0 | 0 |
| 2016 W50 | 27 December 2016 | 2,507 | 100,558 | +16 | 0 | 0 |
| 2016 W51 | 10 January 2017 | 2,217 | 102,779 | +4 | +3 | 0 |
| 2016 W52 | 13 January 2017 | 1,850 | 104,620 | −9 | +8 | 0 |
| 2017 W47 | 5 December 2017 | 2,240 | 127,913 | — | — | — |
| 2017 W48 | 12 December 2017 | 2,309 | 130,224 | +2 | +1 | 0 |
| 2017 W49 | 19 December 2017 | 2,452 | 132,716 | +40 | 0 | 0 |
| 2017 W50 | 26 December 2017 | 2,266 | 134,989 | +7 | 0 | 0 |
| 2017 W51 | 9 January 2018 | 2,316 | 137,307 | +2 | +2 | 0 |
| 2017 W52 | 12 January 2018 | 2,132 | 139,446 | +7 | +1 | 0 |

The national totals reconcile to 47 prefectures in every file. Twenty-five prefecture-by-transition changes are nonzero, and their absolute values sum to 158. At the 2016 W52 transition, prefecture increases sum to 12 and a decrease of 21 gives the national net change of −9. The final W52 cumulative files differ from the later pinned annual case totals by 83 reports in 2016 and 111 in 2017 nationally, and by one and two in Hokkaido. Okinawa’s annual totals agree at 1,679 and 2,315. [Final workbook pins](../scripts/surveillance_sources.sha256)

For 2016 W51, Hokkaido’s cumulative total rises from 4,876 to 5,037 while its weekly file prints 158. This leaves three additional reports somewhere in W01–W50 between the preserved editions. The final W50 weekly count is also three above the rapid W50 count of 184. A week-level correction history would establish whether these are the same reports. The 2017 W51 files similarly leave two additional Hokkaido reports somewhere in W01–W50. [Rapid and printed cutoff dates](2026-12-10_will_japan_internal_split_bulletins.md)

## Weekly and cumulative site counts

Compare the integer denominators compatible with the displayed cumulative RSV rate against the same edition’s weekly bounds from nine paediatric controls. In 202 of the 564 prefecture-week comparisons the two intervals are disjoint. Nationally, the 2016 W50 cumulative pair of 100,558 reports and 31.86 reports per site implies 3,156 sites. The weekly controls and prefecture sums give 3,160. In 2017 W52 the corresponding figures are 3,156 and 3,063, a difference of 93. All six national weekly denominators in each year are uniquely identified. The release notices leave the cumulative site calculation unspecified. [Weekly site reconstruction](../notes/audits/japan-preliminary-sentinel-sites-2013-2019.md)

Eligible weeks for the primary retrospective panel follow the agreed complete diagnosis intervals and use the existing final-vintage pins. For a separate as-of sensitivity, Will can ask JIHS which site count enters the cumulative rate and request the original weekly reports, paired weekly exposure and correction logs for the two W50–W52 sequences. Will and Torkel can agree a publication rule once the first-served bytes, equivalent US release evidence and origin-available predictors are verified. [Retrospective intervals](../notes/audits/weekly-observations-2013-2019.md#check-candidate-calendar-cutoffs) · [Japan posting-lag replay](2026-12-10_will_japan_posting_lag_support.md)

## Reproduce the comparison

Fetch the 12 cumulative CSVs using the new receipt and the 12 matching notice and weekly CSV pairs from the existing capture manifest. Verify the 36 digests. All cumulative files were downloaded twice and matched byte for byte. The notices name both CSVs, warn that cumulative counts are retabulated, and give the posting dates. The CP932 CSV headers give matching diagnosis intervals and compilation dates for each pair. Read the both-sex fields labelled `報告` and `累積` for `ＲＳウイルス感染症`. For a count and rate printed to at most two decimals, keep integer site counts for which the exact quotient lies within 0.005 of the display. Intersect the nine weekly control intervals per area and intersect the national interval with the sum of prefecture bounds. The existing integer checks and an independent decimal enumeration agreed on all weekly and cumulative RSV intervals. The four final workbooks matched their SHA-256 pins and the six existing preliminary-source fixture tests passed. The branch tracks source metadata and project documentation. [Existing weekly rate reader](../scripts/check_japan_preliminary_sentinel_sites.py) · [JIHS usage terms](https://id-info.jihs.go.jp/usage-contract.html)
