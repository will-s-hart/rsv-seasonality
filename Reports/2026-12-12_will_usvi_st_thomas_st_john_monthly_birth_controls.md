# St. Thomas–St. John monthly birth counts around the 2017 hurricanes

12 December 2026 · Starting GitHub main `26bb25159785e6d8fdd9c0d040df94a5a3fbc1f5` · [Geography issue #50](https://github.com/will-s-hart/rsv-seasonality/issues/50)

The Virgin Islands Department of Health’s Office of Vital Statistics supplied 48 monthly St. Thomas–St. John birth counts for 2015–2018 to the February 2019 Community Needs Assessment. Each year’s monthly counts reproduce its printed total. The previous PDF URL returned HTTP 404. The publisher’s current catalogue links the complete report. Table 2.5 is on printed page 58, PDF page 84. The assessment identifies the district and source office. Its accompanying text does not specify whether district assignment uses place of occurrence or maternal residence, or how out-of-territory deliveries and late registrations were handled. [Publisher catalogue](https://cfvi.net/community-needs-assessment/) · [Assessment, Table 2.5](https://cfvi.net/wp-content/uploads/2026/10/CFVI-CERC-Community-Needs-Assessment-E-Report_February-2019_Bookmarked.pdf#page=84)

| Birth year | Assessment district total | Other published district count | Assessment minus comparator | Comparator |
| --- | ---: | ---: | ---: | --- |
| 2015 | 725 | 753 | −28 | [CFVI KIDS COUNT, PDF p. 24](https://cfvi.net/wp-content/uploads/2026/10/2019-KC-DB_Final-Version_11_6_2019_Additional-Reduced-Version-0001.pdf#page=24) |
| 2016 | 678 | Unverified | — | — |
| 2017 | 553 | 541 | +12 | [Title V child health narrative, PDF p. 105](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2019#page=105) |
| 2018 | 570 | 568 | +2 | [Title V child health narrative, PDF p. 106](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2020#page=106) |

In the assessment series, the district records 186 births in October–December 2016, 111 in the same months in 2017 and 176 in 2018. The 2017 fourth-quarter count is 75 lower than in 2016, a 40.3% decrease. The assessment and Title V describe deliveries outside the territory and relocations after Hurricanes Irma and Maria. The counts establish the timing of the decline in this extract. Attribution and the number of off-island deliveries would require matched records by birth month, district and maternal residence. [Assessment discussion and monthly table](https://cfvi.net/wp-content/uploads/2026/10/CFVI-CERC-Community-Needs-Assessment-E-Report_February-2019_Bookmarked.pdf#page=84) · [2017 Title V narrative](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2019#page=105)

The district count is below the whole-territory NCHS occurrence count in all 24 comparable months. All 1,347 records with Virgin Islands occurrence in 2015 and all 1,197 in 2016 use `OCNTYFIPS=999`, which the layouts define as a county of fewer than 100,000 people. The federal files pool those records, so they supply no named district comparison. The 24 verified territory-wide maternal-residence months and the 60 incomplete months remain as recorded in the NCHS audit. [2015 NCHS layout, PDF p. 37](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/natality/UserGuide2015.pdf#page=37) · [2016 NCHS layout, PDF p. 40](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/natality/UserGuide2016.pdf#page=40) · [Territorial natality audit](../notes/audits/territorial-natality-2013-2019.md)

Will can ask the Office of Vital Statistics for the dated extracts behind Table 2.5, KIDS COUNT and the Title V narrative. Request the 2015–2018 aggregates by birth month, district, maternal residence and occurrence jurisdiction, with the rules for delayed registrations, off-island delivery and the dates of any revisions. The 2017 and 2018 same-district differences give specific totals for the program to reconcile during the post-storm reporting check. [Title V recovery plan](2026-12-12_will_usvi_title_v_birth_and_screening_scope.md) · [Geography issue #50](https://github.com/will-s-hart/rsv-seasonality/issues/50)

## Verification and reproduction

Poppler and PyMuPDF independently extracted all 48 monthly cells, the four printed totals and the three district comparison counts. `pdftotext -layout -f 84 -l 84 assessment.pdf -` prints Table 2.5. Sum each year’s 12 cells and sum October–December separately. Extract the comparison cells on the pages linked above. The federal ZIPs and decoded 2015 member matched the existing pins. The read-only archive validator checks the layout and the annual residence totals. To repeat the occurrence check, keep the `VI` records from positions 24–25 of the validated member, count months from positions 13–14 and tally the three-character values from positions 28–30. Positions are one-based and inclusive. [Federal source pins](../data/natality-sources.toml) · [Archive validation and 2015 decoding](../notes/audits/territorial-natality-2013-2019.md#reproduce-the-monthly-tabulation)

| PDF | SHA-256 |
| --- | --- |
| February 2019 Community Needs Assessment, 24,586,309 bytes | `4bf51a304a594ce599cd75a3c4422811d7da29f268c63c397fd86adcc4c7450f` |
| 2019 KIDS COUNT Data Book | `c58c4ab2ad1e64b2ae4cda63866bbfcfbe6c14633cc5120a8f4419f0a08547ae` |
| Title V FY 2019 application and FY 2017 annual report | `48e310d0a5a2a1fcd4ac48723b185b4254d0a64675699a46fcfe3bfdbad4531c` |
| Title V FY 2020 application and FY 2018 annual report | `f97f7230801786197a31035f6b1830e534bf81b841f353ef2c443022d1ce7977` |
| NCHS 2015 natality layout | `156ab8d2889801f3173266e097ce506c298893a6b5223688e6dd5bd403eb8448` |
| NCHS 2016 natality layout | `d8b58a0e422fdd364b93a2a523293673db2e3dea90e526141e5e91a8d91655ff` |
