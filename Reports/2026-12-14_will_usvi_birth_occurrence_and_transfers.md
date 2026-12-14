# Virgin Islands birth occurrence and newborn transfers

14 December 2026 · [Starting main `e09df2bcfcd339fc39ca23af97e87169c451137b`](https://github.com/will-s-hart/rsv-seasonality/commit/e09df2bcfcd339fc39ca23af97e87169c451137b) · [Region 2 issue #50](https://github.com/will-s-hart/rsv-seasonality/issues/50)

The 2020 Virgin Islands Community Health Assessment reports 976 babies delivered in Virgin Islands health care facilities in 2018. It explicitly includes 15 infants subsequently transferred to facilities outside the territory. The summary labels the same total “deliveries to USVI women,” while the detailed paragraph identifies where the babies were delivered. The FY 2018 Title V Form 4 reports the same 976 as births by occurrence. Keep that value as a local occurrence control. The transfers are part of the 976 and describe postnatal care. [Assessment summary, PDF p. 43](https://doh.vi.gov/wp-content/uploads/2021/02/USVI_CHA-2020_Final_06.02.20_0.pdf#page=43) · [Detailed birth count and transfer subset, PDF p. 45](https://doh.vi.gov/wp-content/uploads/2021/02/USVI_CHA-2020_Final_06.02.20_0.pdf#page=45) · [Title V Form 4, PDF p. 157](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2020#page=157)

The 2017 Title V narrative describes both births outside the territory and relocation to the mainland directly after birth. The next report gives a separate example of a selected clinic cohort. Six of 53 enrolled prenatal clients had a preterm delivery, yielding seven infants because one pregnancy was a twin gestation. None of those infants transferred outside the territory for services. The public 2018 NCHS territory file separately gives two Puerto Rico deliveries to Virgin Islands residents and zero Virgin Islands occurrences. The local reports and the federal archive describe distinct cohorts and stages of care. [2017 Title V narrative, PDF p. 105](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2019#page=105) · [2018 clinic cohort, PDF pp. 77–78](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2020#page=77) · [NCHS archive audit](../notes/audits/territorial-natality-2013-2019.md)

The assessment also states that its 2013 and 2014 birth and fetal death vital statistics were missing and identifies collection and analysis difficulties. The earlier Title V report attributes a 2013 figure of 1,320 births to the territorial Division of Vital Statistics and Research. The extract date, cohort definition and maternal-residence coverage of that count remain open. [Assessment coverage, PDF p. 52](https://doh.vi.gov/wp-content/uploads/2021/02/USVI_CHA-2020_Final_06.02.20_0.pdf#page=52) · [2013 Title V citation, PDF p. 12](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2019#page=12)

Will can ask the registrar and hospital data stewards for separate monthly aggregates of infant delivery occurrence and mother's residence at delivery, with pre-delivery referrals and postnatal transfers identified separately. Ask which original extract supplied the 2013 count and how its coverage and indicator fields differ from the assessment's missing data. The five incomplete residence years still gate full Region 2 demographic coverage. [Existing residence and registration request](2026-12-09_will_usvi_birth_registration_provenance.md) · [Region 2 issue #50](https://github.com/will-s-hart/rsv-seasonality/issues/50)

## Source verification

Poppler and PyMuPDF independently verified 14 source statements or counts on eight PDF pages. The four source files and federal user guide matched earlier SHA-256 pins. To reproduce the PDF checks, inspect the linked page numbers with `pdftotext -layout -f PAGE -l PAGE FILE -`. The summary's 976 sits next to “Number of deliveries to USVI women in 2018.” The detailed paragraph's transfer count belongs to that same local facility cohort.

| Public source | SHA-256 |
| --- | --- |
| [2020 Virgin Islands Community Health Assessment](https://doh.vi.gov/wp-content/uploads/2021/02/USVI_CHA-2020_Final_06.02.20_0.pdf) | `817ee3ad445b01021fcc7be210b96d5025eb925d7997cbf5c1507771dd3f6c39` |
| [FY 2017 Title V report](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2019) | `48e310d0a5a2a1fcd4ac48723b185b4254d0a64675699a46fcfe3bfdbad4531c` |
| [FY 2018 Title V report](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2020) | `f97f7230801786197a31035f6b1830e534bf81b841f353ef2c443022d1ce7977` |
| [NCHS 2018 territory ZIP](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Datasets/DVS/natality/Nat2018ps.zip) | `20b828b219878369b2c9998806ba5e124b6e6716841bcf97e059084ed99d3b69` |
| [NCHS 2018 natality guide](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/natality/UserGuide2018.pdf) | `98723925cb412301bed96d78e6de03ea4a3be6802a3f1061962dbf796ca5a595` |

AWK and Python independently parsed all 25,919 federal territory records using one-based positions 24–25 for occurrence and 89–90 for maternal residence. They agreed on 21,482 Puerto Rico occurrences, 21,424 Puerto Rico residents, zero Virgin Islands occurrences, and two Puerto Rico occurrences to Virgin Islands residents. [Year-specific source pin and annual control](../data/natality-sources.toml)

```sh
unzip -p Nat2018ps.zip | LC_ALL=C awk '
    substr($0,24,2) == "VI" { local_occurrence++ }
    substr($0,24,2) == "PR" { pr_occurrence++ }
    substr($0,89,2) == "PR" { pr_residence++ }
    substr($0,89,2) == "VI" { vi_residence[substr($0,24,2)]++ }
    END { print NR, pr_occurrence+0, pr_residence+0, local_occurrence+0, vi_residence["PR"]+0 }
'
```
