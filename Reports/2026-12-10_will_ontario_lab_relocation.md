# Ontario public health laboratory chronology around the Toronto relocation

10 December 2026 · Starting GitHub main `ed83a505932d1b0c5ff47fb4b65eb498a5bec61e` · [Canadian comparator qualification](https://github.com/will-s-hart/rsv-seasonality/issues/107)

Public Health Ontario completed its Toronto laboratory move from Resources Road to MaRS II in January 2015. PHO describes a 12-week move period during which the laboratory remained operational. Federal Table 1 uses **P.H.O.L. - Toronto** on every available weekly report from 4 October 2014 through 28 February 2015, on both sides of the documented move. The label therefore spans a physical relocation. The exact service cutover dates, specimen referrals and reporting unit membership remain open. [PHO 2013–14 annual report, PDF p. 32](https://www.publichealthontario.ca/-/media/Documents/A/2015/annual-report-2013-14.pdf#page=32) · [PHO 2014–15 annual report, PDF p. 14](https://www.publichealthontario.ca/-/media/Documents/A/2016/annual-report-2014-15.pdf#page=14)

PHO also records consolidation of a Regional Infection Control Network office into its Orillia regional laboratory site in 2014–15. This is an organizational change at the site. The annual report gives no change date for the routing of specimens or assignment of laboratory counts. A later annual report separately describes delayed relocation of Toronto's operational support facility and biorepository and the associated decommissioning of the Resources Road facility. [2014–15 annual report, PDF p. 11](https://www.publichealthontario.ca/-/media/Documents/A/2016/annual-report-2014-15.pdf#page=11) · [2015–16 annual report, PDF p. 39](https://www.publichealthontario.ca/-/media/Documents/A/2016/annual-report-2015-16.pdf#page=39)

| Original federal reporting label | Weekly pages with one row | Cumulative pages with one row |
| --- | ---: | ---: |
| P.H.O.L. - Toronto | 21 | 21 |
| Orillia P.H.L. | 21 | 21 |
| Peterborough P.H.L. | 21 | 21 |
| Toronto Medical Laboratory | 21 | 21 |

Toronto Medical Laboratory appears as a separate row in all 21 issues. The project's existing label crosswalk maps the first three printed labels to the PHAC/Delphi identifiers `cphl toronto`, `orillia phl` and `peterborough phl`. The earlier source uses the printed **P.H.O.L. - Toronto** alias and supplies no basis for splitting that row by processing site. The issue ending 27 December 2014 remains unavailable at the recorded federal URL, which returned HTTP 404 again on 10 December 2026. [Committed crosswalk](../data/canada-rvdss-lab-labels.csv) · [Federal source ledger](../data/pilots/canada-rvdss-early/sources.csv) · [4 October 2014 Table 1](https://www.canada.ca/content/dam/phac-aspc/migration/phac-aspc/bid-bmi/dsd-dsm/rvdi-divr/2014-2015/40/assets/pdf/rvdi2014-40.pdf#page=1) · [28 February 2015 Table 1](https://www.canada.ca/content/dam/phac-aspc/migration/phac-aspc/bid-bmi/dsd-dsm/rvdi-divr/2014-2015/08/assets/pdf/rvdi2015-08.pdf#page=1)

## Verification

Select the 22 Saturday endings from 4 October 2014 through 28 February 2015 in the committed federal source ledger. Download its 21 rows marked `verified` and compare each file with its recorded SHA-256. All 21 matched on 10 December 2026. Poppler `pdftotext -f 1 -l 2 -layout` and PyMuPDF agreed on the four exact labels once on each of the first two pages, which are Table 1 (current week) and Table 2 (cumulative). These are 168 label occurrences on 42 pages. Both readers also verified the PHO source passages. [Official PHO annual report catalogue](https://www.publichealthontario.ca/en/About/Corporate-Reporting/Annual-Reports)

| Source | SHA-256 |
| --- | --- |
| PHO 2013–14 annual report | `d50a7b039624925c0b6f117d63da8c3df3d21510999d71f75f00c4ab0e06902d` |
| PHO 2014–15 annual report | `66c5654d1321b9527780373afb0ebf13ad5171a7a8583ce9e23539061cfe4014` |
| PHO 2015–16 annual report | `281effd8f8443a225b0a4a5203be8fb1eb4c520b2c09ee11fd92d731106bfc84` |
| Federal source ledger | `3b83e94fdf0d40cb6b97b0fafe05b10597fa7b8b207c8d66d5fb0aae48e9a472` |

Will can ask PHO and PHAC for the effective specimen-receipt and processing dates, weekly facility and referral assignments under the Toronto and Orillia labels around the move, and assay and care-setting definitions. A source record of the transition would clarify whether a consistently named reporting stream keeps a comparable denominator across the relocation. [Contributor denominator audit](2026-12-10_will_canada_contributor_denominators.md) · [Qualification issue #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)
