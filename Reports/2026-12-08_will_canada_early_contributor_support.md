# Earlier Canadian fixed contributor support

8 December 2026 · Starting main `7bf5d7d584b2377733e3d78c023043813d1b1490` · [Canadian qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

Ontario’s eight selected reporting labels and Quebec’s four have eligible pairs on 126 of 138 complete native training weeks before September 2015. Together with the 70 weeks already checked, the fixed cohorts share 196 of 208 complete 2013–2016 training weeks. Over the 126 new common dates, the selected labels account for 61.88% of Ontario’s and 74.19% of Quebec’s original provincial test totals. The cohort and province comparisons use the same native dates and retain the different denominators. [Coverage and comparison rules](../notes/audits/canada-rvdss-native-week-support.md#earlier-fixed-contributor-support) · [Original cohort selection](2026-12-06_will_canada_rvdss_lab_crosswalk.md)

The earlier calendar contains 139 Saturdays from 5 January 2013 through 29 August 2015. The 5 January interval remains unassigned. The 97 direct bilingual PDFs and 40 Library and Archives Canada pages have all 12 selected labels. Two original reports are missing. Among the present rows, 19 pairs print zero tests and 10 Ontario pairs give unavailable counts. All 12 selected pairs in the federal archive’s 5 April 2014 record also agree with the direct PDF. The archive gives the native date corresponding to code `201414` and uses the earlier labels `C.P.H.L. - Toronto`, `Kingston` and `Thunder Bay`. [Direct report ledger](../data/pilots/canada-rvdss-early/sources.csv) · [Federal capture ledger](../data/pilots/canada-rvdss-library-archive/sources.csv)

The existing first two 29-week training-winter windows each have 27 common weeks for the two fixed cohorts. In 2013–2014, the missing 21 December report and Quebec’s printed `0/0` on 28 December exclude both dates. In 2014–2015 the missing 27 December report and Ontario’s 11 April counts marked unavailable exclude those dates. The latter issue still provides the original Ontario provincial pair. This replay checks coverage and leaves the previously reported provincial timing comparison on its own support. [Provincial timing and window definitions](2026-12-07_will_canada_training_winter_peaks.md)

The command below reselects the same labels after checking the two pinned Delphi lab files. It validates the original PDF digests, the native weeks and the 41 archived Table 1 cell digests, including the duplicate date control. The observed archive copies also match the pinned full-file hashes. It writes 1,668 date–label rows across the historical calendar. The result CSV SHA-256 is `5c1a61a86ade48552f63bd7ec253f43fc10e5272695571e9f3d6f7bdddaae56a`. [Delphi input receipt](../data/canada-rvdss-lab-sources.csv)

```sh
python3 -B scripts/audit_canada_rvdss_early_cohorts.py "$PHAC_PDFS" "$PHAC_LIBRARY" "$DELPHI_SNAPSHOT" \
  > results/canada-rvdss-early-cohorts.csv
```

A separate Poppler and HTML extraction matched all 1,668 pairs and flags. An independent SQL check reproduced the 129 Ontario, 132 Quebec and 126 shared complete training dates. An altered PDF failed its digest check before the command wrote any rows. All 190 existing Python fixtures, Julia 1.11.2 setup and Git whitespace checks passed.

Will can apply the verified coverage mask in a common-date reporting sensitivity and request dated participating facilities, assay and setting rules, and patient-residence or referral records. Torkel can evaluate the weather footprint once those records establish the reporting geography.
