# Ontario’s linked laboratory cohort and federal reporting labels

8 December 2026 · Starting main `13eaef6fe9b00c1b0c20aa8931a25ace8c4607cc` · [Canadian qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

Public methods for the Ontario linked cohort document specimen collection date, assay, result and patient postal code in the provincial laboratory system. Two of its five named hospital laboratories, CHEO and Sick Kids, have individual PHAC labels throughout the overlapping 72 preserved weekly reports. Both show varying federal RSV test support. The published cohort selected linked inpatients younger than five who had been tested for influenza A, influenza B and RSV and met the single-virus positivity criterion. The federal denominator describes specimens across settings and methods. The publications can guide a request for aligned eligible denominators and an explicit facility crosswalk. [Thesis methods, printed pages 35–43](https://utoronto.scholaris.ca/bitstreams/0df97b81-57c4-4f6a-b5e1-bc029cdcb634/download#page=49) · [Published hospitalized cohort](https://pubmed.ncbi.nlm.nih.gov/30882725/) · [Ontario surveillance scope](../notes/audits/canada-rvdss-ontario-reporting-vintages.md)

## Matching the historical labels

The thesis collection period ran from 1 May 2009 through 31 May 2014. Its overlap with the project calendar is 73 complete federal reporting weeks ending 12 January 2013 through 31 May 2014. I verified the preserved 35 direct PDFs and 37 additional archived Table 1 pages against their source digests. The report ending 21 December 2013 remains missing. The 11 PHO network labels were listed on every preserved date and each reported a positive test denominator on 67–71 dates. The province and laboratory tables use report weeks. The thesis's specimen dates offer a separate time key for a linked extract. [Direct report ledger](../data/pilots/canada-rvdss-early/sources.csv) · [Recovered federal Table 1 ledger](../data/pilots/canada-rvdss-library-archive/sources.csv)

| Pediatric study’s in-house laboratory | Corresponding individual federal label during the overlap | Dates with reported RSV tests above zero |
| --- | --- | ---: |
| Children’s Hospital of Eastern Ontario | CHEO, Ottawa | 28 of 72 |
| Hospital for Sick Children | Sick Kids, Toronto | 61 of 72 |
| St. Joseph’s Healthcare Hamilton | Individual Hamilton hospital row absent | — |
| North York General Hospital | Individual row absent | — |
| William Osler Health System | Individual row absent | — |

The federal St. Joseph’s row in this interval was in London, with 59 dates of positive test volume. Hamilton’s public-health laboratory supplied a separate federal row. The thesis mentions Sunnybrook as a broader data-sharing partner outside the five hospitals in its pediatric analysis. Individual federal labels and the provincial rows give no specimen-level overlap or referral allocation. A later ICES birth-cohort study reached June 2016 and included both administrative RSV hospitalizations and laboratory-confirmed cases. It also reported changing assay use. These studies establish historical linkage and scope differences while leaving the federal all-age denominator unresolved. [Thesis hospital list, printed page 37](https://utoronto.scholaris.ca/bitstreams/0df97b81-57c4-4f6a-b5e1-bc029cdcb634/download#page=51) · [Later Ontario birth cohort](https://pmc.ncbi.nlm.nih.gov/articles/PMC10389057/)

Will can ask Public Health Ontario and the ICES research service whether the 2013–2014 overlap and 2015–2016 winter support separate aggregates by federal report week, specimen collection week, performing facility, age, assay and care setting. Ask for tests and detections by patient-residence geography, an unknown-geography count, and the source rules for repeat specimens, referrals and release revisions. Begin with the 11 PHO labels, CHEO and Sick Kids where the published name evidence is available, and ask how the other hospital streams entered the federal denominator. Torkel can assess weather after the aggregate footprint and its reporting coverage are documented. [ICES request route](https://www.ices.on.ca/services-for-researchers/submit-a-request/) · [Qualification tracker](https://github.com/will-s-hart/rsv-seasonality/issues/107)

## Replay

Two downloads of the University of Toronto thesis PDF agreed at SHA-256 `f8c03ae052a3ff33baa3594dbd18f6facd9d4530446a989b3d2f01ba51ed68f1`. A separate Poppler layout and HTML cell replay confirmed all 72 published labels and positive-test date counts for CHEO, Sick Kids and St. Joseph’s London. A changed thesis digest failed before output. All 190 Python fixtures and Julia 1.11.2 setup passed. The roster JSON from the pinned reports has SHA-256 `6f8954a153f0e2aa7aaa29ffa4273504f54a708fc4023e615306639a2016f8a4`. [Institutional thesis record](https://hdl.handle.net/1807/95641)

```sh
python3 -B scripts/check_canada_rvdss_ontario_linked_roster.py "$THESIS_PDF" "$PHAC_PDFS" "$PHAC_LIBRARY" \
    > results/ontario-linked-roster.json
```
