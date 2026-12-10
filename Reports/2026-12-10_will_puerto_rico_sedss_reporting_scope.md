# Puerto Rico SEDSS tests and changing recruitment coverage

10 December 2026 · Starting GitHub main `5743bf316bf059cd4c6d15468e8bd1ce9595aad1` · [Geography issue #50](https://github.com/will-s-hart/rsv-seasonality/issues/50)

The CDC Sentinel Enhanced Dengue Surveillance System (SEDSS) supplement records 1,112 confirmed RSV visits across calendar years 2013–2019. Its regional figure labels 40,252 RSV tests over the longer May 2012–December 2022 reporting period. The Ponce health region accounts for 34,257 tests, or 85.11% of those labels. These are counts from a selected acute febrile illness surveillance network. The historical contribution of those tests to NREVSS Region 2 remains unresolved. [CDC report](https://www.cdc.gov/mmwr/volumes/73/ss/ss7303a1.htm) · [CDC supplement, Figure 2 and Table 3](https://stacks.cdc.gov/view/cdc/153721/cdc_153721_DS1.pdf#page=2)

## Annual detections and site recruitment

The CDC analyzed unique visits, including repeat visits by some participants. Supplementary Table 3 gives annual confirmed RSV case counts. Its percentages use the 1,489 RSV cases across the full reporting period as the denominator. Supplementary Table 1 records recruitment by facility. The two tables do not tabulate RSV tests by year and facility. [CDC report, data analysis and Table 2](https://www.cdc.gov/mmwr/volumes/73/ss/ss7303a1.htm#T2_down) · [Recruitment table](https://stacks.cdc.gov/view/cdc/153721/cdc_153721_DS1.pdf#page=8) · [Annual detections table](https://stacks.cdc.gov/view/cdc/153721/cdc_153721_DS1.pdf#page=10)

| Year | RSV-positive visits | Recruited at Ponce hospital | Guayama hospital | Carolina hospital | Ponce clinic |
| --- | ---: | ---: | ---: | ---: | ---: |
| 2013 | 64 | 2,395 | 1,091 | 99 | — |
| 2014 | 84 | 2,478 | 1,235 | 668 | — |
| 2015 | 118 | 1,700 | 567 | 669 | — |
| 2016 | 166 | 4,427 | — | — | 1,860 |
| 2017 | 203 | 2,548 | — | — | 1,065 |
| 2018 | 135 | 2,444 | — | — | 1,362 |
| 2019 | 342 | 3,155 | — | — | 1,754 |

The CDC methods date Guayama enrollment to February 2013–September 2015 and Carolina to July 2013–August 2015. Centro de Emergencia y Medicina Integrada (Ponce clinic) joined in 2016. Auxilio Mutuo Hospital joined in November 2018, and the supplement reports that its eligible-patient counts were unavailable for 2018–2020. Table 1 supplies no recruitment rows for that hospital in those years. The fever-based enrollment rule included additional symptom combinations from June 2016 to June 2018. The respiratory enrollment expansion in April 2020 falls outside the baseline. [CDC report, surveillance sites and procedures](https://www.cdc.gov/mmwr/volumes/73/ss/pdfs/ss7303a1-H.pdf#page=5) · [Supplementary Table 1](https://stacks.cdc.gov/view/cdc/153721/cdc_153721_DS1.pdf#page=8)

## What the published test denominators cover

The caption of Supplementary Figure 2 identifies the numeric labels as numbers of tests. From left to right, the RSV panel gives Aguadilla 32, Arecibo 142, Bayamón 691, Caguas 414, Fajardo 241, Mayagüez 96, Metro 4,379 and Ponce 34,257. Ponce and Metro together account for 95.99% of the displayed tests. These geographic strata are the Puerto Rico Department of Health regions. The report describes participant residence as concentrated near the enrollment facilities, while the respiratory tests were performed at CDC’s San Juan laboratory. Clinical enrollment site, regional test label and performing laboratory describe different geographies. [Regional test figure](https://stacks.cdc.gov/view/cdc/153721/cdc_153721_DS1.pdf#page=2) · [CDC report, results and limitations](https://www.cdc.gov/mmwr/volumes/73/ss/ss7303a1.htm)

The earlier pediatric SEDSS paper publishes paired RSV counts for its selected sites from 7 May 2012 through 31 December 2018. Table 2 gives 343/4,025 under age two, 275/4,280 at ages two through five and 79/5,721 at ages six through 18. The three rows sum to 697 positives among 14,026 tested, compared with 14,738 children in the analytic sample across diagnostic streams. Its methods date Ponce clinic enrollment from April 2016 and its Guayama subset through May 2015. The pediatric comparison uses three southern sites and leaves the later San Juan site and 2019 outside its sample. Its paired age counts do not establish site-week denominators for the broader CDC series. [Pediatric sites and dates](https://journals.plos.org/plosone/article/file?id=10.1371/journal.pone.0247481&type=printable#page=2) · [Pediatric Table 2](https://doi.org/10.1371/journal.pone.0247481.t002)

## Next records needed

Will can ask CDC’s SEDSS and NREVSS teams whether RSV tests from the named SEDSS enrollment sites, including the added November 2018 San Juan hospital, entered the historical public-use Region 2 counts. If they did, request aggregate pairs by performing laboratory identifier, enrollment site, specimen collection week, NREVSS reporting week, and assay. Request the date rules, referral deduplication and regional assignment together with the pairs so they can be reconciled to `52kb-ccu2`. For a separate SEDSS comparison, request tested visits and detections for the same site-week and age groups, dates of eligibility changes, and the scope of the 2018–2020 Auxilio Mutuo recruitment gap. Torkel can use the verified reporting footprint once it is established. Region 2 remains deferred under the joint pilot decision. [Existing NREVSS crosswalk request](https://github.com/will-s-hart/rsv-seasonality/issues/50#issuecomment-7566117683) · [Historical series](https://data.cdc.gov/api/views/52kb-ccu2)

## Source verification

The run retrieved the public 30 May 2024 CDC report and supplement, and the 19 February 2021 PLOS ONE article, on 10 December 2026. Poppler 25.03.0 and MuPDF via PyMuPDF 1.26.6 agreed on 26 site-year rows, all 11 RSV year rows and the total, and all eight test labels of Figure 2 in left-to-right order. The annual cases sum to 1,489 and reproduce the printed shares at their displayed precision. The pediatric article XML and the printable PDF independently reproduce the three age-specific pairs and percentages. The supplement matches a second download and the preserved 9 December copy byte for byte. The source files stay outside Git. [CDC reuse policy](https://www.cdc.gov/other/agencymaterials.html) · [PLOS article and licence](https://doi.org/10.1371/journal.pone.0247481)

| Source | SHA-256 |
| --- | --- |
| [CDC report PDF](https://www.cdc.gov/mmwr/volumes/73/ss/pdfs/ss7303a1-H.pdf) | `4fc59db81c12610ec489d6520458876729d94ee1218bc20649d5c0e5eadf5382` |
| [CDC report HTML](https://www.cdc.gov/mmwr/volumes/73/ss/ss7303a1.htm) | `448b541758fed3a0ec8e785a04c52e13bfcaadb444bded406d14c7d94797227f` |
| [CDC supplement PDF](https://stacks.cdc.gov/view/cdc/153721/cdc_153721_DS1.pdf) | `e34e71d1f4ed796a14e8e4853efde6cd09455a4531c3d933f16767a15b2d86bb` |
| [Pediatric article PDF](https://journals.plos.org/plosone/article/file?id=10.1371/journal.pone.0247481&type=printable) | `2fe352b78a5be4cc1af81094aa9e3a0907dbbfbcabd8e6e23c48d1c996d1aebd` |
| [Pediatric article XML](https://journals.plos.org/plosone/article/file?id=10.1371/journal.pone.0247481&type=manuscript) | `f202156ac9a6b1322732130dbbb6dd6e98b855aa9e0a535c93bdf8a1bc5ba42a` |
