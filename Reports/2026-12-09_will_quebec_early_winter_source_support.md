# Quebec’s 2013–14 RSV issues and historical laboratory participation

9 December 2026 · Starting GitHub main `73e6ed7b25fd0f50dbc6cb38a7e0c9f10d1779b2` · [Canadian comparator qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

INSPQ preserves 29 weekly Quebec RSV reports from 12 October 2013 through 26 April 2014. The provincial source supplies **58 positives in 613 tests on 21 December** and **127 in 967 on 28 December**. The original PHAC issue remains unavailable for 21 December. All six Quebec reporting groups and the provincial row print zero RSV tests and positives in the federal 28 December issue. The two Quebec-only pairs add 185 detections and 1,580 tests to the 27 weeks where both sources have identical positive-denominator pairs. [INSPQ 21 December, pages 1–2](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20132014/2013-51.pdf) · [INSPQ 28 December, pages 1–2](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20132014/2013-52.pdf) · [PHAC 28 December, page 1](https://www.canada.ca/content/dam/phac-aspc/migration/phac-aspc/bid-bmi/dsd-dsm/rvdi-divr/2013-2014/52/assets/pdf/rvdi2013-52.pdf#page=1)

| Native Saturday | INSPQ positives / tests | Culture | Antigen | RT-PCR | Original PHAC provincial pair |
| --- | ---: | ---: | ---: | ---: | --- |
| 21 December 2013 | 58 / 613 | 4 / 203 | 48 / 281 | 6 / 129 | Issue unavailable |
| 28 December 2013 | 127 / 967 | 2 / 190 | 58 / 257 | 67 / 520 | 0 / 0 |

Use the recovered pairs as separately labelled provincial evidence. With all 29 INSPQ weeks, Quebec’s weekly peak and the complete three-week pooled peak both remain on 1 March 2014, at 17.66% and 16.30%, respectively. These peak estimates also hold across the 27 same-issue match dates. The 83-week matched comparison uses original PHAC support for both provinces and their selected contributors. The Quebec-only extension leaves the federal gap and zero explicit and supplies no additional common federal weeks. [Matched contributor comparison](2026-12-09_will_canada_matched_cohort_timing.md) · [Federal archive status](../data/pilots/canada-rvdss-library-archive/sources.csv)

## What the published laboratory counts cover

The LSPQ’s three activity reports describe a hospital sentinel network in 16 of 18 Quebec health regions. They report 46 laboratories in fiscal 2013–14 and 2014–15, followed by 45 in 2015–16. All three describe weekly reporting of positive tests and the volume of specimens analyzed, with aggregates passed to the PHAC respiratory-virus surveillance program. The weekly issues separately print the number reporting and the total listed in an influenza section. [2013–14, PDF page 24](https://www.inspq.qc.ca/sites/default/files/publications/1977_rapport_activites_lspq.pdf#page=24) · [2014–15, PDF page 26](https://www.inspq.qc.ca/sites/default/files/publications/2090_rapport_activite_laboratoire_sante_publique.pdf#page=26) · [2015–16, PDF page 25](https://www.inspq.qc.ca/sites/default/files/publications/2212_rapport_activites_laboratoire_sante_publique.pdf#page=25)

| Winter window | Weekly PDFs | Influenza sentinels listed | Influenza laboratories reporting | Weeks with all listed labs reporting |
| --- | ---: | --- | ---: | ---: |
| 2013–14 | 29 of 29 | 45 throughout | 39–45 | 14 |
| 2014–15 | 28 of 29 | 45 for 9 issues, then 46 for 19 | 41–46 | 9 |
| 2015–16 | 29 of 29 | 46 throughout | 42–46 | 16 |

The 6 December 2014 influenza footer says 44 of 45. The next issue, 13 December, says 43 of 46. The higher listed total persists through 25 April among the available issues, including the published provincial-versus-federal denominator discrepancy on 13 December. The timing is established for the influenza footer. A dated facility roster and reporting instructions are needed to determine the reason for the change and what it meant for RSV, including care setting, testing method, and the treatment of absent and zero submissions. Keep the annual counts and weekly influenza footers as separate evidence when tracing the RSV footprint. [6 December, page 2](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20142015/2014-49.pdf#page=2) · [13 December, page 2](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20142015/2014-50.pdf#page=2) · [2014–15 assay reconciliation](2026-12-09_will_quebec_2014_15_assay_receipt.md)

Will can ask LSPQ for its outbound PHAC submission receipts for 21 and 28 December 2013, including which labs contributed the RSV counts and whether the province’s 28 December totals were sent at first publication, in a correction, or through a separate route. Ask which facility entry, report rule or data revision accounts for the change from 45 to 46 in the 13 December 2014 influenza footer. A verified RSV-specific lab and eligibility crosswalk remains the prerequisite for Torkel’s geographic comparison. [Canadian qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

## Replay

The current 2013–14 season index returned HTTP 404. The official PDF directory served all 29 documents recorded in the [new source ledger](../data/canada-rvdss-quebec-2013-14-sources.csv). Open page 2 for the native Saturday, provincial RSV pair and the separate influenza footer. The early pairs were read from the image pages. For both December dates, page 1 independently gives the same provincial RSV totals, the three assay pairs and six regional group pairs. The saved source PDFs and generated files belong in ignored directories.

Put the PDFs from the early ledger, [2014–15 assay receipt](../data/canada-rvdss-quebec-2014-15-assay-receipt.csv), [2015–16 source ledger](../data/canada-rvdss-quebec-assay-sources.csv), and [three activity reports](../data/canada-rvdss-quebec-network-activity.csv) in one directory using their recorded filenames. The 14 February 2015 PDF entry has no pin. With Poppler available, run:

```sh
python3 -B scripts/audit_canada_rvdss_quebec_early_winter.py "$LSPQ_INPUTS" \
  > results/canada-quebec-early-winter-source-support.csv
```

The replay verifies 86 weekly PDF hashes and three activity-report hashes. It uses the [page 2 image transcriptions](../data/canada-rvdss-quebec-influenza-participation-image-rows.csv) for 2013–14 and the seven scanned 2014–15 PDFs. It reuses the two image-page receipts and full specimen-week audit for 2015–16. The 87-row receipt preserves 14 February 2015 as unavailable and matches the 2013–14 pairs against the pinned federal extracts. The replay SHA-256 is `5a7236d10b1f29c40576bb78b1f9bc54c360c44005e018d391541f9d85bc84d3`. A second download matched the 29 early-week and three annual PDF pins. The federal 21 December URL still returned HTTP 404, and the 28 December PDF matched its pin and printed Quebec zero pairs. A changed annual report and a changed December weekly PDF each failed before output. Julia 1.11.2 setup, all 223 Python fixtures and the Git whitespace check passed. The calculation uses historical training weeks.
