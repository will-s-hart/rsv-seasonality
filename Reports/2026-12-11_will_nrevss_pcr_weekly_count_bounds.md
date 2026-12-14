# Bound weekly PCR test counts from archived CDC averages

11 December 2026 · [Starting main `4be67303ac96ddd9cfb625b0058de4d15eaeaaa0`](https://github.com/will-s-hart/rsv-seasonality/commit/4be67303ac96ddd9cfb625b0058de4d15eaeaaa0) · [Reporting and cutoff issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

If the 14 December 2019 HHS Region 5 graphic used one sequence of integer test counts and a centered three-week mean for each interior point, **at most 6,132 tests** could have contributed in the week ending 7 December. The pinned retrospective export gives 6,138 tests for that week. The same week is compatible with the March 2020 graphic, whose conditional interval is 4,779–8,986. The 2019 bounds describe the archived dashboard’s contributor series under the published averaging rule. The public-use file and chart may reflect different reports, eligibility or processing. [December chart](https://web.archive.org/web/20191214214530id_/https://www.cdc.gov/surveillance/nrevss/images/rsvhhs/RSV4PPCent3AVG_HHSReg5.svg) · [March chart](https://web.archive.org/web/20200311233418id_/https://www.cdc.gov/surveillance/nrevss/images/rsvhhs/RSV4PPCent3AVG_HHSReg5.svg) · [Pinned historical export](../scripts/surveillance_sources.sha256)

| Region and archive capture | 7 December 2019 compatible tests | Pinned final tests | Interior three-week sums differing from the pinned final export |
| --- | ---: | ---: | ---: |
| Region 1 · 14 Dec 2019 | 870–1,641 | 1,303 | 45 of 50 |
| Region 5 · 14 Dec 2019 | 1,925–6,132 | 6,138 | 50 of 50 |
| Region 1 · 11 Mar 2020 | 1,085–1,856 | 1,303 | 45 of 50 |
| Region 5 · 11 Mar 2020 | 4,779–8,986 | 6,138 | 50 of 50 |

The interior labels also determine how totals changed between dates exactly three weeks apart. Between 16 November and 7 December 2019, Region 5 changes by **−942 tests** in the December chart and **+1,841** in the March chart under that rule. Its retrospective export changes by **+1,742**. The December–March comparison has different three-week changes on 8 of the 36 common date pairs for Region 5 and 4 of 36 for Region 1. Even where individual weekly ranges overlap, those shared dates cannot all use the same raw series under the identical centered rule. [Previously verified chart labels](2026-12-09_will_nrevss_pcr_graph_labels.md)

## Calculation and checks

Each one-decimal interior label identifies one possible three-week integer sum. The difference between adjacent sums gives the newly included test count minus the one dropped three weeks earlier. That fixes all weekly counts relative to the first count in each of three sequences of every third week. Nonnegativity sets a lower bound for each of those first counts. The first three-week sum determines how many counts remain to distribute among the three sequences. Assigning all remaining counts to one sequence gives an attainable upper bound for each week in it. The weekly bounds therefore apply separately. A set of weekly values chosen from different bounds still has to satisfy all shared sums.

The calculation uses test counts at all 400 interior centers across eight pinned graphs. Both displayed endpoint averages are outside that calculation. The retrospective raw test sums differ at 377 centers, and the final export lies outside two individual weekly intervals. An independent SVG text parser and SciPy linear program matched all 832 lower and upper endpoints. A small exhaustive integer fixture verifies attainment, and all 268 Python fixtures passed. Archived body and response-date checks reproduced the published graph receipt. The new bounds JSON SHA-256 is `eb6ec4db30c2462a75944f7f87e74731c7c7c5663c20c2242367909247ce669d`. [Archived chart pins and retrieval procedure](../notes/audits/surveillance-audit-2013-2019.md#literal-weekly-labels-from-archived-pcr-graphics)

```sh
python3 -B scripts/check_nrevss_hhs_pcr_weekly_bounds.py \
  "$ARCHIVED_GRAPH_DIRECTORY" "$PINNED_NREVSS_CSV" > results/nrevss-pcr-weekly-bounds.json
```

The exact Wayback graphic URLs returned the two known 14 December captures when queried from 8 December 2019 through 1 February 2020. The corresponding numeric table queries returned no HTTP 200 captures. The 14, 21 and 28 December 2019 retrospective weeks still lack a verified contemporaneous edition in those archive records. Will can request the underlying unsmoothed counts, contributing laboratory rules and date-specific revisions for both regions. A scored as-of sensitivity also needs comparable predictor and Japan release histories. [Region 1 graphic index](https://web.archive.org/cdx/search/cdx?url=www.cdc.gov/surveillance/nrevss/images/rsvhhs/RSV4PPCent3AVG_HHSReg1.svg&from=20191208&to=20200201&output=json&filter=statuscode%3A200) · [Region 5 graphic index](https://web.archive.org/cdx/search/cdx?url=www.cdc.gov/surveillance/nrevss/images/rsvhhs/RSV4PPCent3AVG_HHSReg5.svg&from=20191208&to=20200201&output=json&filter=statuscode%3A200) · [Retrospective cutoff rule](../notes/modelling-methodology.md#retrospective-surveillance-cutoffs)
