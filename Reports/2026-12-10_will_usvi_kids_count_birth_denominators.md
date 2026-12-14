# Virgin Islands district birth totals in the KIDS COUNT Data Books

10 December 2026 · Starting GitHub main `e3731c9fd19e6f7ad02e22d2301b005c9c1284bf` · [Geography issue #50](https://github.com/will-s-hart/rsv-seasonality/issues/50)

The Community Foundation of the Virgin Islands publishes district totals for 1,330 live births in 2013, 1,295 in 2014 and 1,357 in 2015. Each pair of district counts adds exactly to its territorial total. All three books repeat the total across the infant mortality, low birthweight and teen birth sections. The indicator notes credit the Virgin Islands Department of Health. The original extract date, district assignment, registration timing and coverage of off-island births still need confirmation. [CFVI publication catalogue](https://cfvi.net/publications-reports/)

| Birth year | St. Croix | St. Thomas–St. John | Territorial live births | Source edition |
| --- | ---: | ---: | ---: | --- |
| 2013 | 646 | 684 | 1,330 | [2015 Data Book, pp. 24, 30–31](https://cfvi.net/wp-content/uploads/2026/10/2015-data-book-revised-3-27-20.pdf#page=24) |
| 2014 | 575 | 720 | 1,295 | [2016 Data Book, pp. 24, 30–31](https://cfvi.net/wp-content/uploads/2026/10/2016-Data-Book.pdf#page=24) |
| 2015 | 604 | 753 | 1,357 | [2019 Data Book, pp. 24–25, 48–49](https://cfvi.net/wp-content/uploads/2026/10/2019-KC-DB_Final-Version_11_6_2019_Additional-Reduced-Version-0001.pdf#page=24) |

The 2013 KIDS COUNT total is 10 above the 1,320 the Title V narrative attributes to the Division of Vital Statistics and Research and four below the 1,334 Title V nursery admissions. The 2014 KIDS COUNT total is one above 1,294 in Title V Form 4. The 2015 KIDS COUNT total is 48 above Title V Form 4, 10 above the 1,347 NCHS occurrence records and 32 above the 1,325 reconciled NCHS maternal-residence births. Treat these as differences between named extracts while the scope of the KIDS COUNT figures is unresolved. [Title V Vital Statistics citation](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2019#page=12) · [Title V nursery admissions](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2017#page=220) · [2014 Form 4](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2016#page=92) · [2015 Form 4](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2017#page=103) · [Federal natality replay](../notes/audits/territorial-natality-2013-2019.md)

The 2019 Data Book prints one infant death and 7.4 deaths per 1,000 in 2015. One death among 1,357 births gives 0.74 per 1,000. The district numerators sum to one. The same 1,357 live births appear in the book’s low birthweight and teen birth sections and in its executive summary. Ask CFVI or Virgin Islands Health for the original indicator tabulation before using the mortality numerator or rate. [2019 page 24](https://cfvi.net/wp-content/uploads/2026/10/2019-KC-DB_Final-Version_11_6_2019_Additional-Reduced-Version-0001.pdf#page=24) · [English executive summary](https://cfvi.net/wp-content/uploads/2026/10/KC-Executive-Summary-2019-English_Updated-Final.pdf)

## Source checks

Poppler and PyMuPDF agreed on all nine birth counts, the published territory-wide mortality numerators and rates, and the Title V comparison figures. The 2013 and 2014 mortality rates reproduce from the printed counts. A fresh read of the pinned decoded 2015 NCHS member reproduced both the occurrence and residence totals. The final NCHS residence PDF confirms 1,325. [NCHS member checksum](../data/natality-sources.toml) · [NCHS 2015 residence table](https://stacks.cdc.gov/view/cdc/222008/cdc_222008_DS1.pdf#page=39)

| Data Book PDF | SHA-256 |
| --- | --- |
| 2015, revised file | `dc6e5cc0eb00ef6e53731325307e206b54b8ccf9b3e8669f94d01871e2c6fa19` |
| 2016 | `075443acd10572395fce3384bb35ee39b05038f735bc5865ba3b9f84f11c78a5` |
| 2019 | `c58c4ab2ad1e64b2ae4cda63866bbfcfbe6c14633cc5120a8f4419f0a08547ae` |

The current online KIDS COUNT indicators cite PRB analysis of NCHS microdata and give residence definitions for that analysis. Their Virgin Islands downloads returned HTTP 403. The Title V print request with `year=2015` returned the FY 2027 application and FY 2025 annual report. Its Form 4 identifies 2025 as the data year. The 2013 Form 4 occurrence count remains unverified. [Current KIDS COUNT low birthweight definition](https://datacenter.aecf.org/data/tables/5425-low-birth-weight-babies?loc=54&loct=4) · [Current infant mortality definition](https://datacenter.aecf.org/data/tables/6051-infant-mortality?loc=54&loct=4) · [Title V year request](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2015)

Will can ask CFVI and the registrar for the original district denominator tables, extraction dates, district assignment, residence or occurrence criteria, and out-of-territory coverage for 2013–2015. The registrar’s separately requested monthly maternal-residence series still gates the five missing years. Region 2 remains deferred under the steering decision. [Geography steering decision](https://github.com/will-s-hart/rsv-seasonality/issues/50#issuecomment-7457106083)
