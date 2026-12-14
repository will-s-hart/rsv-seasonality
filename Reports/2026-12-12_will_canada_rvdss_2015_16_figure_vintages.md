# Federal RSV figure revisions in the 2015–16 Ontario and Quebec winter

12 December 2026 · [Starting main `5e8472664e8cac8771142b41857ddfa235b858e6`](https://github.com/will-s-hart/rsv-seasonality/commit/5e8472664e8cac8771142b41857ddfa235b858e6) · [Canadian qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

The federal 20 February 2016 figure revises Ontario’s pair for 13 February from **134 detections in 1,589 tests to 390 in 2,215**. The 27 February edition assigns another 57 detections and 289 tests to three January report weeks. Those totals match the difference between the previous issue’s cumulative additions and revisions already assigned to weeks in its figure. On the same 29 Saturdays, the April figure shifts Ontario’s weekly maximum two weeks later and the pooled maximum one week later. Quebec retains both maximum dates and its 6 February mismatch with the provincial issue. [20 February issue, Figure 2](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2015-2016/respiratory-virus-detections-isolations-week-7-ending-february-20-2016.html#f2) · [27 February issue, Figure 2](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2015-2016/respiratory-virus-detections-isolations-week-8-ending-february-27-2016.html#f2)

## Ontario revisions by issue

The table gives detections / tests. The Table 2 change subtracts the previous issue’s cumulative pair and the current Table 1 pair. The figure change sums revisions on all earlier winter Saturdays present in both consecutive figures.

| Issue ending | Table 2 beyond the current Table 1 pair | Figure 2 change on matched earlier weeks | Affected earlier weeks in Figure 2 |
| --- | ---: | ---: | --- |
| 13 February | +18 / +148 | +18 / +148 | 6 February |
| 20 February | +323 / +1,033 | +266 / +744 | 6 and 13 February |
| 27 February | +15 / +183 | +72 / +472 | 16, 23 and 30 January, and 20 February |

The 27 February figure assigns +26 / +98, +14 / +103, and +17 / +88 to 16, 23 and 30 January. Its change for 20 February is +15 / +183. Across the two issues ending 20 and 27 February, Figure 2 and the Table 2 accounting each give +338 detections and +1,216 tests. The 20 February cumulative accounting has its largest test increases beyond the weekly rows at Sick Kids Toronto and CHEO Ottawa. The province figure assigns report weeks and the cumulative facility rows supply aggregate changes, so the facility-by-week attribution remains open. [Ontario cumulative replay and pins](../notes/audits/canada-rvdss-ontario-reporting-vintages.md#reconciliation-of-52-weekly-issues)

## Quebec publication comparison and winter timing

Every federal issue from 6 February through 23 April keeps Quebec at 286 detections in 1,490 tests on the 6 February native week. The original INSPQ Province pair is 276 in 1,466, with the difference in Ouest du Québec. The federal figure changes Quebec's pair on only one of the 29 winter Saturdays by 23 April. The 27 February issue adds 10 detections and 49 tests to 13 February, giving 306 in 1,958. [6 February federal issue and figure](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2015-2016/respiratory-virus-detections-isolations-week-5-ending-february-6-2016.html#f2) · [6 February INSPQ issue](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20152016/2016-05.pdf#page=1) · [Provincial assay check](2026-12-06_will_canada_rvdss_quebec_assays.md)

Use the 29 original Saturdays from 10 October through 23 April for both editions. The weekly maximum uses reported positivity, and the pooled maximum uses detections and tests summed across three consecutive weeks, with the centre date shown. Both are all-assay comparisons. [23 April issue and figure](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2015-2016/respiratory-virus-detections-isolations-week-16-ending-april-23-2016.html#f2)

| Province and edition | Weekly maximum | Pooled maximum | Detections / tests on 29 weeks |
| --- | --- | --- | ---: |
| Ontario original Table 1 | 30 January · 225 / 1,337 (16.83%) | 30 January · 525 / 3,965 (13.24%) | 2,694 / 44,739 |
| Ontario 23 April Figure 2 | 13 February · 390 / 2,215 (17.61%) | 6 February · 875 / 5,465 (16.01%) | 3,325 / 48,612 |
| Quebec original Table 1 | 6 February · 286 / 1,490 (19.19%) | 30 January · 811 / 4,459 (18.19%) | 4,320 / 45,755 |
| Quebec 23 April Figure 2 | 6 February · 286 / 1,490 (19.19%) | 30 January · 811 / 4,459 (18.19%) | 4,330 / 45,804 |

The later Ontario figure changes 23 of its 29 pairs. Preserve the original all-assay comparison and label the figure reconstruction with its edition date. Will can ask PHAC and PHO for the facility and assay extracts underlying the January and February Ontario revisions, and PHAC and INSPQ for the 6 February Ouest du Québec records. Match report week, specimen week and correction timestamp before assigning changes to patients or geographic coverage. [Canadian qualification tracker](https://github.com/will-s-hart/rsv-seasonality/issues/107)

## Reproduction

Download the English PHAC issues for the 29 dates from the [original source ledger](../data/pilots/canada-rvdss-early/sources.csv). The [figure ledger](../data/canada-rvdss-2015-16-figure-sources.csv) records the capture and figure checksums and the date order used inside the audit window. The October 17 edition prints its endpoint month first. The February 27 edition and later editions print ISO dates. Dates and week numbers in the compared winter rows agree. The first three figures omit the territories. British Columbia’s 7 November Table 1 pair is unavailable, and the figure supplies a separate zero/zero pair. The replay preserves both. [Open Government Licence – Canada](https://open.canada.ca/en/open-government-licence-canada)

```sh
python3 -B scripts/audit_canada_rvdss_2016_17_figure_vintages.py "$PHAC_2015_16" \
    --winter 2015-16 > "$FIGURE_RECEIPT"
sha256sum "$FIGURE_RECEIPT"
```

The 3,039 rows each give a unique integer detection count at the printed precision. Of 200 same-issue rows, 191 agree with both original counts, eight differ in British Columbia or Canada, and one has the unavailable British Columbia Table 1 pair. A standard-library HTML parse and integer enumeration independently reproduced all rows. The French issues linked from the English 6, 13 and 20 February and 23 April pages give the same Figure 2 rows. I also verified the Table 2 hashes for the issues from 6 through 27 February and reproduced the cumulative arithmetic. [Table 2 pins](../data/canada-rvdss-ontario-cumulative-sources.csv)

Two replays match at SHA-256 `6ec0cd79ab9f3c5d11f8ee64f21b76ac3ea4a46095e8c93bfc5abe43bcd9e495`. The existing 2016–17 replay gives its published digest `65e1ce3685a54022d10b2caf8a1efa09bf94b87e91ad3ec6aec8cef0f88e8830`. Changing the Quebec percentage in the 6 February figure failed its pin before output. All 294 Python fixtures, Julia 1.11.2 setup and Git whitespace checks passed. [2016–17 benchmark and command](2026-12-11_will_canada_rvdss_2016_17_figure_vintages.md)
