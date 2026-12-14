# Ontario’s Christmas RSV revisions in the 2018–19 federal season

13 December 2026 · [Starting main `364ff94fec16d47f0ce8dfccc4889e395214ec28`](https://github.com/will-s-hart/rsv-seasonality/commit/364ff94fec16d47f0ce8dfccc4889e395214ec28) · [Canadian qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

The 5 January 2019 Public Health Agency of Canada (PHAC) issue assigns **154 additional detections and 11 additional tests** to the preceding two Ontario report weeks. These changes account for 55% of the 280 detections added between the original Ontario weekly reports and the federal season-end cumulative total. The 22 December test total stays at 1,918 while detections rise from 111 to 191. The 29 December total rises from 162 detections in 1,888 tests to 236 in 1,899. Both language editions support the exact revised pairs, which persist in the final issue. [5 January original edition](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2018-2019/respiratory-virus-detections-isolations-week-01-ending-january-5-2019.html#f3) · [24 August final edition](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2018-2019/respiratory-virus-detections-isolations-week-34-ending-august-24-2019.html#f3)

| Edition showing the change | Native report week | Original tests / detections | Revised tests / detections |
| --- | --- | ---: | ---: |
| 22 December 2018 | 15 December 2018 | 1,586 / 74 | 1,663 / 100 |
| 5 January 2019 | 22 December 2018 | 1,918 / 111 | 1,918 / 191 |
| 5 January 2019 | 29 December 2018 | 1,888 / 162 | 1,899 / 236 |

Subtract each issue's printed weekly pair and the previous cumulative pair from its cumulative Table 2 pair. Sick Kids accounts for the entire 22 December residual of 77 tests and 26 detections, which the figure assigns to 15 December. There is no residual in the 29 December issue. Eight public-health labels account for 14 net tests and 157 net detections in the 5 January issue, offset by −3 tests and −3 detections at CHEO. The largest laboratory detection residuals are P.H.O.L. Toronto (+70), Hamilton (+34) and London (+32). In total the laboratory and report-week margins agree. The issue tables leave the laboratory-by-week allocation and specimen collection dates open. [Bilingual source ledger](../data/canada-rvdss-ontario-2018-19-revision-sources.csv)

## Season-end comparison

On the 52 native weeks through 24 August 2019, the original Table 1 entries sum to 61,598 tests and 3,239 detections. The final Figure 3 gives 64,964 tests, exactly the final Table 2 denominator, and differs from the original pair on at least 47 weeks. Four displayed percentages admit multiple integer numerators. The bilingual figure bounds the total at 3,516–3,521 detections. Exactly seven combinations of the four ambiguous rows sum to the 3,519 detections in Table 2. The 31 August issue starts the next federal season at 482 tests and three detections. Including that week reproduces the published Public Health Ontario bulletin pair of 65,446 tests and 3,522 detections on its longer reporting interval. [Ontario bulletin boundary check](2026-12-08_will_ontario_seasonal_bulletin_boundaries.md)

Keep original same-issue pairs and availability flags in the Canadian comparator. The dated revisions support a separate reporting-vintage sensitivity. Will can request the dated laboratory-by-report-week corrections for 15, 22 and 29 December, including the Toronto, Hamilton and London additions and CHEO subtraction, with specimen week, assay and care-setting fields. Dated patient residence or referral margins still govern whether Torkel can assess weather on a defensible observation footprint. [Comparability and missingness rules](../notes/audits/canada-rvdss-native-week-support.md) · [Canadian qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

## Reproduce the source checks

Retrieve the six issues in both languages using the source ledger and save them as `YYYY-MM-DD-en.html` and `YYYY-MM-DD-fr.html`. The replay checks all 36 table and figure section digests. It keeps the three omitted early report weeks in the English holiday figures and the 27 April row in the English season-end figure. The original weekly controls come from the pinned federal archive. [Source ledger and digests](../data/canada-rvdss-ontario-2018-19-revision-sources.csv) · [Federal archive](../data/pilots/canada-rvdss/)

```sh
python3 -B scripts/audit_canada_rvdss_ontario_2018_19_revisions.py "$PHAC_BILINGUAL" \
  > results/ontario-2018-19-reporting-revisions.json
sha256sum results/ontario-2018-19-reporting-revisions.json
```

The receipt reproduced byte for byte at SHA-256 `00525ff079dd64db2c5a7a79082ed2d019a9af71ed9aeb1d10e0862313751f22`. A separate standard-library reader matched 204 Ontario table pairs across languages and independently enumerated the integer allocations for all 52 season-end weeks. Substituting a changed figure value failed before output. The existing six-issue 2019 revision receipt reproduced at its published digest. Julia 1.11.2 setup, all 321 Python fixtures and Git whitespace checks passed.
