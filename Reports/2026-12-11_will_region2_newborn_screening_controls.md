# Historical newborn hearing-screening birth denominators in HHS Region 2

11 December 2026 · Starting GitHub main `22e7bc4b6d3038052fcd9f17e03a7b376ab1f647` · [Geography issue #50](https://github.com/will-s-hart/rsv-seasonality/issues/50)

The CDC Hearing Screening and Follow-up Survey (HSFS) published rows for New Jersey and New York in 2013–2019 and Puerto Rico in 2015–2019. The U.S. Virgin Islands has no jurisdiction row in the seven published screening tables. Puerto Rico’s 2019 survey reported 18,745 births to the screening program and 20,431 births according to vital records. The same 18,556 documented screens give 99.0% or 90.8% coverage using the two denominators. The pinned NCHS natality file gives 20,408 Puerto Rico occurrences and 20,353 Puerto Rico maternal-residence births. The three occurrence series preserve distinct source definitions. [CDC annual data archive](https://www.cdc.gov/ncbddd/hearingloss/ehdi-data.html) · [2019 CDC screening table](https://archive.cdc.gov/www_cdc_gov/ncbddd/hearingloss/2019-data/02-screen.html) · [NCHS territory file pins](../data/natality-sources.toml)

## Puerto Rico survey and natality totals

| Birth year | Reported to EHDI program | Vital records in HSFS | NCHS Puerto Rico occurrence | NCHS Puerto Rico maternal residence | Documented screens in HSFS |
| --- | ---: | ---: | ---: | ---: | ---: |
| 2013 | — | — | 36,576 | 36,486 | — |
| 2014 | — | — | 34,507 | 34,434 | — |
| 2015 | 31,394 | 31,241 | 31,235 | 31,157 | 30,666 |
| 2016 | 28,342 | 28,342 | 28,326 | 28,257 | 26,742 |
| 2017 | 24,388 | 24,388 | 24,373 | 24,310 | 23,784 |
| 2018 | 21,487 | 21,487 | 21,482 | 21,424 | 21,118 |
| 2019 | 18,745 | 20,431 | 20,408 | 20,353 | 18,556 |

The dashes mark absent jurisdiction rows. The survey labels its two birth columns as occurrence. Puerto Rico carries no footnote marking a substitution between them. The five HSFS vital-records figures exceed the respective NCHS occurrence totals by 6, 16, 15, 5 and 23. In 2019 the HSFS reasons table accounts for 189 births without documented screening within the program total. The additional 1,686 births in the HSFS vital-records column require the program’s source reconciliation. [2019 reasons table](https://archive.cdc.gov/www_cdc_gov/ncbddd/hearingloss/2019-data/05-no-screen-reasons.html) · [NCHS geography coverage](../notes/audits/territorial-natality-2013-2019.md)

## U.S. Virgin Islands program controls

The Virgin Islands Title V reports contain local newborn hearing-screening counts. Form 4 uses at least one screen and a birth-occurrence denominator. The earlier National Performance Measure 12 (NPM 12) counts screens before hospital discharge and labels the source as live-birth admissions at both territorial hospitals. The 2014 Form 4 and NPM 12 have the same numerical denominator of 1,294. The at-least-one count is 42 below the before-discharge count. A common cohort and consistent definitions would require at least as many screens in Form 4. The 2013 NPM 12 note describes 128 of 278 infants screened within two weeks after discharge, and its admissions count exceeds before-discharge screens by 168. In 2014 the corresponding numbers are 204 in the note and 223 by subtraction. Keep the published values with their reporting scope pending reconciliation. [2013–2014 NPM 12 source](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2016#page=174) · [2014 Form 4 hearing row](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2016#page=94) · [NPM 12 follow-up in the 2017 application](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2017#page=208)

| Birth year | Form 4 occurrence | Form 4 at least one hearing screen | NPM 12 hospital admissions | NPM 12 screened before discharge |
| --- | ---: | ---: | ---: | ---: |
| 2013 | — | — | 1,334 | 1,166 |
| 2014 | 1,294 | 1,029 | 1,294 | 1,071 |
| 2015 | 1,309 | 1,222 | 1,309 | 1,131 |
| 2016 | 1,167 | 1,120 | — | — |
| 2017 | 975 | 790 | — | — |
| 2018 | 976 | 834 | — | — |
| 2019 | 1,114 | 1,010 | — | — |

Dashes mark values outside the verified Form 4 and NPM 12 extracts. The 2016 Form 4 occurrence footnote cites provisional nurse liaison reports from both district hospitals. The 2017 Form 4 field note records missed screening on weekends and holidays and incomplete follow-up. The 2018 note describes changes to hospital screening and follow-up staffing. These coverage histories concern hearing-screening documentation. The five missing years of monthly USVI maternal-residence counts and the historical RSV surveillance footprint still gate a full Region 2 sensitivity. [2016 occurrence field note](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2018#page=159) · [2017 hearing field note](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2019#page=160) · [2018 hearing field note](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2020#page=159) · [Existing occurrence audit](2026-12-08_will_usvi_occurrence_controls.md)

## Source verification and replay

Two PDF readers, Poppler and PyMuPDF, agreed on 19 HHS Region 2 jurisdiction-year rows in the CDC tables and their two denominators, screen counts and rates. The 2015–2019 screening and reasons HTML tables independently match the published screen summary rows and reproduce the number without documented screening from the program denominator. The 2018 PDF link in the CDC archive returned HTTP 404. Two Internet Archive captures served identical PDF bytes, and their SHA-1 matched the 2020 capture index digest `IYA4R3FANK4FQS3GO5NZ2DYJFKIMAM4M`. Both PDF readers also agreed on all six local Form 4 occurrence and screening pairs and three NPM 12 pairs. [CDC annual data archive](https://www.cdc.gov/ncbddd/hearingloss/ehdi-data.html) · [2018 PDF capture](https://web.archive.org/web/20201016201027id_/https://www.cdc.gov/ncbddd/hearingloss/2018-data/documents/02_2018-HSFS_Screen.pdf)

| CDC PDF and table pages | SHA-256 |
| --- | --- |
| [2013, pp. 6–7](https://archive.cdc.gov/www_cdc_gov/ncbddd/hearingloss/annual-data-files/2013-Annual-EHDI-Data.pdf#page=6) | `f3612e2425dcef8ab4aa98986a8d7a78a78b3347288f4ded527c3cde0d55d518` |
| [2014, pp. 6–7](https://archive.cdc.gov/www_cdc_gov/ncbddd/hearingloss/annual-data-files/2014-Annual-EHDI-Data.pdf#page=6) | `0aee7a0f8ff505e2ebb96d909fcd73cd8490f2ff1eb4ee5afab4f6fd8e780eea` |
| [2015, pp. 1–2](https://archive.cdc.gov/www_cdc_gov/ncbddd/hearingloss/2015-data/02-2015-HSFS-Screen-HTML.pdf) | `97bc27a741ab3a7f2934e5ca49cef736e6bcec3601c563be51c0fd65ad60e5ae` |
| [2016, pp. 1–2](https://archive.cdc.gov/www_cdc_gov/ncbddd/hearingloss/2016-data/02-2016-HSFS-Screen-h.pdf) | `7cf4b74a1e35a76ef50b2aa21f6e0f87730ab74d54592fbb50c70abdd36f3050` |
| [2017, pp. 1–2](https://archive.cdc.gov/www_cdc_gov/ncbddd/hearingloss/2017-data/documents/02-2017-HSFS-Screen.pdf) | `de92c82f69c6760a35282a9bcabd20b7dd8094721e9b214b018d68c824a36eb2` |
| [2018, pp. 1–2](https://web.archive.org/web/20201016201027id_/https://www.cdc.gov/ncbddd/hearingloss/2018-data/documents/02_2018-HSFS_Screen.pdf) | `844c716e213d670410708e908f35c05a1b013f3a0ff43c013efdf0a8855ae056` |
| [2019, pp. 1–2](https://archive.cdc.gov/www_cdc_gov/ncbddd/hearingloss/2019-data/documents/02-2019-HSFS-Screen-h.pdf) | `ab70f1787e0126f4bbb07a00af024be36a604eb8d12e8478ac40843b2a4c874b` |

For the CDC PDFs, use `pdftotext -f FIRST -l LAST -layout FILE -` on the indicated pages. Read the first five data columns after the jurisdiction name. The corresponding archived HTML paths end in `02-screen.html` and `05-no-screen-reasons.html` under `2015-data/` through `2019-data/`. Verify `births reported to EHDI − total screened = total without documented screening` on the three reported Region 2 rows in each year. The previously pinned Title V PDFs provide Form 4 hearing rows on pages 94, 104, 158, 159, 158 and 147 for years 2014–2019, respectively. For those rows use `Number Receiving at Least One Screen`. [Title V PDF pins and occurrence pages](2026-12-08_will_usvi_occurrence_controls.md)

The seven NCHS archives and the decoded 2015 member match their committed pins. Reuse the territorial verifier’s width, year, month, occurrence and residence rules to reproduce the two Puerto Rico columns. The occurrence totals also matched an independent fixed-position awk pass. Here `NCHS_DIR` holds the original ZIPs and `NCHS_DECODED_2015` points to the PPMd-decoded member. [Archive staging and layouts](../notes/audits/territorial-natality-2013-2019.md#reproduce-the-monthly-tabulation)

```sh
PYTHONPATH=scripts python3 -B - "$NCHS_DIR" "$NCHS_DECODED_2015" <<'PY'
from pathlib import Path
import sys
import tomllib

from summarize_territorial_natality import CONTRACT, MONTHS, count_months, read_member

with CONTRACT.open('rb') as stream:
    releases = tomllib.load(stream)['territories']['years']
for year in range(2013, 2020):
    release = releases[str(year)]
    data = read_member(Path(sys.argv[1]), year, release, Path(sys.argv[2]))
    months, occurrences = count_months(data, year)
    residence = sum(months[b'PR', month] for month in MONTHS)
    assert residence == release['pr_annual']
    print(year, occurrences[b'PR'], residence)
PY
```

Will can ask Puerto Rico’s EHDI program and vital registrar which extracts produced 18,745 and 20,431, including event dates, occurrence geography, hospital coverage and the reason for the 2019 difference from the 20,408 NCHS records. Will can ask the Virgin Islands Title V program and registrar for the original 2013–2015 hospital admissions and screening tabulations, with before-discharge and outpatient timing, report dates and district coverage identified. Keep the separate request for 2013, 2014 and 2017–2019 birth-month counts by maternal residence and occurrence, including off-island births. [Current geography decision](https://github.com/will-s-hart/rsv-seasonality/issues/50#issuecomment-7457106083)
