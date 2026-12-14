# Virgin Islands district birth denominators in the 2020 home visiting assessment

13 December 2026 · Starting GitHub main `02824001a40e86f56124708226133dcc6c815c60` · [Geography issue #50](https://github.com/will-s-hart/rsv-seasonality/issues/50)

The December 2020 U.S. Virgin Islands Maternal, Infant and Early Childhood Home Visiting needs assessment publishes low-birthweight, very-low-birthweight and preterm delivery rates by district and for the whole territory. Its narrative credits Maternal and Child Health and Children with Special Health Care Needs program nursing staff for the data. Appendix II gives rates per 1,000 live births and supplies three St. Croix rates in 2014 and nine rates per year for 2015–2018. The chart gives no birth counts or definition of maternal residence. [Department of Health catalogue](https://doh.vi.gov/programs/maternal-and-child-health/) · [Source narrative, PDF p. 25](https://doh.vi.gov/wp-content/uploads/2025/07/MIECHV-2020-NA-Report_FN_09-30-2020_Revised_Dec-09-2020_FN2.pdf#page=25) · [Appendix II, PDF p. 46](https://doh.vi.gov/wp-content/uploads/2025/07/MIECHV-2020-NA-Report_FN_09-30-2020_Revised_Dec-09-2020_FN2.pdf#page=46)

| Year | Outcome | St. Croix | St. Thomas–St. John | Territory |
| --- | --- | ---: | ---: | ---: |
| 2014 | Low birthweight | 37.8 | — | — |
| 2014 | Very low birthweight | 10.3 | — | — |
| 2014 | Preterm delivery | 49.8 | — | — |
| 2015 | Low birthweight | 72.4 | 22.2 | 44.6 |
| 2015 | Very low birthweight | 8.6 | 12.5 | 10.8 |
| 2015 | Preterm delivery | 70.7 | 83.3 | 77.7 |
| 2016 | Low birthweight | 50.0 | 46.5 | 48.0 |
| 2016 | Very low birthweight | 0.0 | 46.3 | 27.6 |
| 2016 | Preterm delivery | 48.0 | 93.0 | 73.7 |
| 2017 | Low birthweight | 39.1 | 51.9 | 46.2 |
| 2017 | Very low birthweight | 8.7 | 40.6 | 25.9 |
| 2017 | Preterm delivery | 57.5 | 88.9 | 74.9 |
| 2018 | Low birthweight | 90.7 | 37.0 | 59.4 |
| 2018 | Very low birthweight | 24.5 | 105.6 | 20.7 |
| 2018 | Preterm delivery | 120.1 | 105.6 | 111.7 |

## Compatibility with published occurrence totals

Assume each displayed rate was rounded to the nearest tenth and the two district numerators and denominators sum to the territorial values. For each of 2016–2018, exactly one district split of the Title V occurrence total reproduces every low-birthweight and preterm rate. The implied district numerators are shown in St. Croix, St. Thomas–St. John order. [Title V occurrence controls](2026-12-08_will_usvi_occurrence_controls.md) · [2017 district narrative, PDF p. 105](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2019#page=105) · [2018 district narrative, PDF p. 106](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2020#page=106)

| Year | Title V total | Compatible St. Croix births | Compatible St. Thomas–St. John births | Low-birthweight numerators | Preterm numerators |
| --- | ---: | ---: | ---: | --- | --- |
| 2016 | 1,167 | 500 | 667 | 25, 31 | 24, 62 |
| 2017 | 975 | 435 | 540 | 17, 28 | 25, 48 |
| 2018 | 976 | 408 | 568 | 37, 21 | 49, 60 |

The 2018 split exactly matches the Title V district narrative. The 2017 split implies 540 St. Thomas–St. John births, one fewer than in that year's Title V narrative. The implied St. Thomas–St. John counts in 2016–2018 are 11, 13 and two below the corresponding annual totals in the February 2019 needs assessment. Those differences concern separate extracts with unresolved residence and occurrence definitions. [February 2019 assessment, Table 2.5](https://cfvi.net/wp-content/uploads/2026/10/CFVI-CERC-Community-Needs-Assessment-E-Report_February-2019_Bookmarked.pdf#page=84) · [Assessment receipt in PR #330](https://github.com/will-s-hart/rsv-seasonality/pull/330)

The 2015 Title V total of 1,309, NCHS occurrence total of 1,347, NCHS maternal-residence total of 1,325 and KIDS COUNT total of 1,357 each fail to reproduce all three sets of chart rates. Searching positive district denominators with a territorial sum up to 2,000 gives one jointly compatible solution of 580 and 720 births. It implies district numerators of 42 and 16 for low birthweight, five and nine for very low birthweight, and 41 and 60 for preterm delivery. The search ceiling is above every published comparator. The 1,300 is a conditional reconstruction from chart labels. [2015 comparison sources](2026-12-10_will_usvi_kids_count_birth_denominators.md) · [2015 Title V, PDF p. 103](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2017#page=103)

The very-low-birthweight rates cannot be pooled across the two districts using the Title V occurrence total in 2016, 2017 or 2018. In 2018 the territorial rate of 20.7 per 1,000 is below both district rates, even allowing for rounding. If the chart used the published 2018 district counts of 408 and 568, its district labels imply 10 and 60 very-low-birthweight infants, which would pool to 71.7 per 1,000. Will can ask the program for the original Appendix II workbook and dated birth-month and district tabulation, with numerator definitions, maternal residence, occurrence jurisdiction, revisions and treatment of late and off-island records. The 24 verified maternal-residence months and five incomplete maternal-residence years retain their existing coverage status. [Territorial natality audit](../notes/audits/territorial-natality-2013-2019.md)

## Verification and reproduction

The Department of Health's 2,720,756-byte assessment PDF downloaded on 13 December 2026 and had SHA-256 `bdb1b8a4b94e99cd297a0d8d1428840a5b6709ca5d36cfdfe0e026c89da82908`. Poppler 25.03.0 and PyMuPDF 1.26.6 agreed on the values and positions of all 39 chart labels. The four Title V PDFs matched the existing audit pins, and the district narrative and community assessment counts were read from the pinned source pages. [Title V SHA-256 table](2026-12-08_will_usvi_occurrence_controls.md#virgin-islands-title-v-birth-occurrence-and-the-2018-source-discrepancy) · [Community assessment source pins](https://github.com/will-s-hart/rsv-seasonality/blob/f68f3527d7cc09d87a44fc0a465ff39093e1cd20/Reports/2026-12-12_will_usvi_st_thomas_st_john_monthly_birth_controls.md#verification-and-reproduction)

Run `pdftotext -layout -f 46 -l 46 miechv-assessment.pdf -` and use the chart legend to assign the labels. For a printed rate of `r/10` per 1,000 and a candidate birth denominator `d`, integer numerators `n` satisfy `(2r − 1)d ≤ 20000n < (2r + 1)d` under half-up rounding. For a fixed territorial total `D`, try St. Croix denominators `1` through `D − 1`, use `D − d` for St. Thomas–St. John and require the district numerators to sum to a compatible territorial numerator for each outcome. In the 2015 bounded check, repeat this for territorial totals from 2 through 2,000. Exact interval arithmetic and an independent decimal calculation agreed on all four district splits, numerators and exclusions above. The arithmetic tests compatibility under the stated assumptions. Source PDFs stayed outside Git.
