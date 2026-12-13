# Virgin Islands 2013 live births and birthweight reporting scope

10 December 2026 · Starting GitHub main `02bd2cd1d0520377769b37fa9fc54e9057a29924` · [Geography issue #50](https://github.com/will-s-hart/rsv-seasonality/issues/50)

Two Title V narratives in one report give 2013 low-birthweight rates of 8.7% and 10.5% for the Virgin Islands. The revised KIDS COUNT book gives 116 low-weight births and explicitly says its 23 very-low-weight births are additional. Both Title V percentages can be reproduced arithmetically from that book's 1,330 live births. The original tabulations and rules for assigning a birth to each district remain open. [KIDS COUNT, p. 24](https://cfvi.net/wp-content/uploads/2026/10/2015-data-book-revised-3-27-20.pdf#page=24) · [Title V, p. 21](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2018#page=21) · [Title V, p. 31](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2018#page=31)

| KIDS COUNT category as described on p. 24 | Births | Share of 1,330 live births |
| --- | ---: | ---: |
| Low birthweight, excluding the 23 the narrative reports separately | 116 | 8.7% |
| Very low birthweight, described as under 3 pounds, 4 ounces | 23 | 1.7% |
| Sum of the two printed counts | 139 | 10.5% |

The Data Book's indicator notes define low birthweight as under 5.5 pounds and very low birthweight as under 3.3 pounds. Its narrative explicitly excludes the 23 from the 116. Adding the printed counts gives an inclusive arithmetic comparison. The Title V passages give neither underlying counts nor exact matching definitions. [KIDS COUNT, pp. 24 and 31](https://cfvi.net/wp-content/uploads/2026/10/2015-data-book-revised-3-27-20.pdf#page=31)

The Title V narrative also gives 12.7% for St. Croix and 8.5% for St. Thomas. If these used the KIDS COUNT denominators of 646 for St. Croix and 684 for the combined St. Thomas–St. John district, each printed rate would allow exactly one integer numerator at one-decimal rounding. Those conditional numerators are 82 and 58, which sum to 140. The territory-wide KIDS COUNT sum is 139. The check depends on a matching geographic scope and denominator. The Title V passage uses the label St. Thomas and supplies no district denominator, so the conditional numerators cannot serve as observed district counts. [Title V, p. 31](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2018#page=31) · [KIDS COUNT district denominators, p. 24](https://cfvi.net/wp-content/uploads/2026/10/2015-data-book-revised-3-27-20.pdf#page=24)

The FY 2016 Title V application separately reports 1,328 pregnant females in 2013 from Roy L. Schneider and Juan Luis hospitals. The FY 2017 application gives 1,334 live-birth admissions from territorial nurseries. The Vital Statistics narrative gives 1,320 births with no maternal-residence definition. These sources describe separate units or extracts. The public HRSA report selector starts at FY 2016 applications. The FY 2015 print request returned the FY 2027 application and FY 2025 annual report, and its supporting-document catalogue entry returned a null result. The four scanned FY 2016 appendix pages cover population, income and FY 2013 TANF recipients. The original 2013 Form 4 remains unverified. [Pregnant-female denominator, p. 179](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2016#page=179) · [Nursery admissions, p. 220](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2017#page=220) · [Vital Statistics narrative, p. 11](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2016#page=11) · [HRSA catalogue](https://mchb.tvisdata.hrsa.gov/Home/StateApplicationOrAnnualReport) · [FY 2016 appendix](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?fileType=1&state=VI&year=2016)

## Verification

Poppler and MuPDF agreed on the labeled counts, rates and report pages. OCR identified the contents of all four scanned appendix pages. Exact rational arithmetic reproduced the reported territory-wide percentages and enumerated the possible rounded district numerators. The 2013 Form 4 occurrence count and an independently scoped district residence series remain open.

| Public PDF | SHA-256 |
| --- | --- |
| Revised 2015 Virgin Islands KIDS COUNT Data Book | `dc6e5cc0eb00ef6e53731325307e206b54b8ccf9b3e8669f94d01871e2c6fa19` |
| FY 2018 Title V application and FY 2016 annual report | `146d7792aa021e685af119e245432f50e09e8a3a1485c161986a4c0f4ea6f622` |
| FY 2016 Title V application and FY 2014 annual report | `de1e5aa61d7d10a5d82e22f9651362d2b8ec8657b9901b501875ecb5d6f83d54` |
| FY 2017 Title V application and FY 2015 annual report | `e02b880382a2024833ec4d866400b4183875298585d9bab18bcf5238bbe0aa23` |
| [FY 2015 print request response](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2015) | `1460358d5cfa5bfe56b7c86e0ddceb0870e90bf0ad7390e7ad491bc4cc25df69` |
| FY 2016 Title V scanned appendix | `cd2417f26f5bba9586b8194cfd525d657ebe8b764756953abe4f38b44e2d7cc0` |

Will can request the original 2013 Form 4 and the district tabulation behind the weight categories, including gram thresholds, district assignment, occurrence and maternal-residence counts, out-of-territory coverage, and extraction and registration dates. The published controls count 1,330 KIDS COUNT live births, 1,328 pregnant females and 1,334 nursery admissions. [KIDS COUNT district audit](2026-12-10_will_usvi_kids_count_birth_denominators.md) · [Title V occurrence audit](2026-12-08_will_usvi_occurrence_controls.md) · [Geography issue #50](https://github.com/will-s-hart/rsv-seasonality/issues/50)
