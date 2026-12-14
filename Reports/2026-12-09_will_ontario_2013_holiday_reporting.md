# Ontario’s December 2013 RSV reporting gap

9 December 2026 · Starting GitHub main `73e6ed7b25fd0f50dbc6cb38a7e0c9f10d1779b2` · [Canadian comparator qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

Public Health Ontario’s combined holiday bulletin reports **10.3% RSV positivity for the week ending 21 December 2013**. Four of the 16 participating Ontario laboratories submitted results for that week, three of them hospital-based. The bulletin reports **109 positives in 1,392 tests for 28 December**, rounded to 7.8%, with 14 laboratories submitting results. The exact pair for 28 December matches the original PHAC Table 1. The combined issue gives the 21 December percentage without an exact weekly numerator or denominator. The original federal 21 December issue remains unavailable. [PHO surveillance summary, page 2](https://web.archive.org/web/20160330101051id_/http://www.publichealthontario.ca/en/DataAndAnalytics//Documents/Ontario_Respiratory_Virus_Bulletin-Weeks_5152.pdf#page=2) · [PHO Table 3 and participation, page 9](https://web.archive.org/web/20160330101051id_/http://www.publichealthontario.ca/en/DataAndAnalytics//Documents/Ontario_Respiratory_Virus_Bulletin-Weeks_5152.pdf#page=9) · [PHAC 28 December issue](https://www.canada.ca/content/dam/phac-aspc/migration/phac-aspc/bid-bmi/dsd-dsm/rvdi-divr/2013-2014/52/assets/pdf/rvdi2013-52.pdf)

The bulletin for 14 December announced that PHO would skip the 27 December publication and issue the two-week bulletin on 3 January. The combined bulletin covers the two native Sunday–Saturday intervals and cites the 2 January PHAC table snapshot. The series assigns results by report date and counts specimens tested by all methods. The quoted laboratory totals describe overall submissions. For 28 December, 14 of the 16 federal contributor labels also have positive RSV test denominators. Keep the earlier percentage as a separate provincial publication receipt given the sparse reporting and unknown assay and care-setting mix. [PHO publication notice, page 1](https://web.archive.org/web/20160330093733id_/http://www.publichealthontario.ca/en/DataAndAnalytics//Documents/Ontario_Respiratory_Virus_Bulletin-Week_5013.pdf#page=1) · [Ontario eligibility and facility scope](../notes/audits/canada-rvdss-ontario-reporting-vintages.md)

## Cumulative counts and changes beyond the weekly pair

Every published PHO weekly and cumulative RSV pair in the 14 December, 28 December and 4 January bulletins matches the corresponding archived federal table on its printed interval. All three cumulative periods start on 25 August 2013. Subtracting the previous available cumulative pair and the current week’s directly printed pair gives the net increase on all other weeks within the period.

| Current issue’s week ending | PHAC snapshot cited by PHO | Weekly positives / tests | Cumulative positives / tests | Net increase beyond weekly pair since previous available issue |
| --- | --- | ---: | ---: | ---: |
| 14 December 2013 | 18 December 2013 | 114 / 1,358 | 360 / 12,192 | — |
| 28 December 2013 | 2 January 2014 | 109 / 1,392 | 596 / 14,994 | 127 / 1,410 |
| 4 January 2014 | 8 January 2014 | 208 / 1,987 | 842 / 17,111 | 38 / 130 |

The 28 December residual implies 9.0%, below the 10.3% printed for 21 December. It contains nonzero changes at 14 federal contributor labels, while PHO reports four laboratories submitting in Week 51. Treat the residual as a cumulative vintage difference. In the 4 January issue, the entire 38-positive and 130-test change beyond the weekly pair is at the federal label `CHEO/HEE0 - Ottawa`. That row reports 57 positives in 216 tests for 4 January itself. The published data establish the size of the earlier change. Its exact report weeks and the reason for the change remain open. [PHO 14 December, Table 2](https://web.archive.org/web/20160330093733id_/http://www.publichealthontario.ca/en/DataAndAnalytics//Documents/Ontario_Respiratory_Virus_Bulletin-Week_5013.pdf#page=8) · [PHO 28 December, Table 3](https://web.archive.org/web/20160330101051id_/http://www.publichealthontario.ca/en/DataAndAnalytics//Documents/Ontario_Respiratory_Virus_Bulletin-Weeks_5152.pdf#page=9) · [PHO 4 January, Table 3](https://web.archive.org/web/20160330092838id_/http://www.publichealthontario.ca/en/DataAndAnalytics//Documents/Ontario_Respiratory_Virus_Bulletin_Week12014.pdf#page=9) · [PHAC 4 January, tables 1–2](https://www.canada.ca/content/dam/phac-aspc/migration/phac-aspc/bid-bmi/dsd-dsm/rvdi-divr/2013-2014/01/assets/pdf/rvdi2014-01.pdf)

Will can ask PHO or PHAC for the 21 December table or the dated extract underlying the 10.3%, with counts and assays for each submitting facility. The 4 January federal CHEO change gives a second specific request for the affected report weeks and revision records. Keep the missing week and 83-week matched federal comparison on their original support. The historical RSV eligibility and patient catchment still require separate facility evidence. [Matched contributor timing](2026-12-09_will_canada_matched_cohort_timing.md) · [Ontario linked roster](2026-12-08_will_ontario_linked_roster.md)

## Replay

Save the [three archived PHO PDFs](../data/canada-rvdss-ontario-2013-holiday-sources.csv) and the pinned PHAC PDFs for 14 and 28 December 2013 and 4 January 2014 in one input directory. Use recorded filenames from the [federal ledger](../data/pilots/canada-rvdss-early/sources.csv). The checker uses Poppler and the existing `pdfplumber` reader.

```sh
python3 -B scripts/audit_canada_rvdss_ontario_2013_holiday.py "$ONTARIO_REPORTS" \
  > results/ontario-2013-holiday-reporting.csv
```

The six source PDFs match their SHA-256 pins, and the three archived provincial bodies match their CDX digests. The 51-row local replay preserves both tables for 16 source contributor labels and the province on each date. Separate Poppler extraction reproduced the provincial and CHEO pairs and the residual arithmetic. Two runs produced SHA-256 `b206be1a87db3f2d80761635fc7152ce511913773f51a3002649fa2a0cdafb2c`. Changed PHO and PHAC PDFs each failed before output. Julia 1.11.2 setup, all 223 Python fixtures and the Git whitespace check passed.
