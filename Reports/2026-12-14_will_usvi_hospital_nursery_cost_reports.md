# Virgin Islands hospital nursery reporting across the natality gap

14 December 2026 · Starting GitHub main `48da6bf0a7f4bd5be2e5deefc22c2ba8911f9b0e` · [Geography issue #50](https://github.com/will-s-hart/rsv-seasonality/issues/50)

Both Virgin Islands hospitals reported nursery inpatient days to CMS for every fiscal year from 2013 to 2020, including the periods around the five years with incomplete federal natality releases. The hospital reports establish a separate record of service activity. On matching October–September windows, the St. Thomas–St. John district birth tally fell from 628 to 505 between FY2017 and FY2018, while Schneider’s nursery days rose from 1,278 to 1,443. The opposite movements give a direct check on whether nursery days can substitute for missing births. [CMS fiscal-year cost reports](https://www.cms.gov/data-research/statistics-trends-and-reports/cost-reports/cost-reports-fiscal-year) · [February 2019 Community Needs Assessment, Table 2.5](https://cfvi.net/wp-content/uploads/2026/10/CFVI-CERC-Community-Needs-Assessment-E-Report_February-2019_Bookmarked.pdf#page=84) · [Federal natality coverage](../notes/audits/territorial-natality-2013-2019.md)

## What the hospital files report

The CMS provider index identifies Roy L. Schneider Hospital in St. Thomas as certification number `480001` and Governor Juan F. Luis Hospital in Christiansted as `480002`. Each archive has one fiscal-year report per provider. Every report runs from 1 October of the previous calendar year through 30 September. For FY2017 this includes September 2017 and ends before the last-quarter decline in the district birth tally. FY2018 includes October–December 2017. [CMS report and provider indexes](https://downloads.cms.gov/files/hcris/hosp10-reports.zip) · [District monthly replay](2026-12-12_will_usvi_st_thomas_st_john_monthly_birth_controls.md)

Worksheet S-3 Part I, line 13, column 8 supplies nursery days across all payers. The manual defines nursery days in terms of newborn occupancy. Line 32, column 8 supplies inpatient labor and delivery days and depends on census timing or allocation between ancillary labor and delivery services and routine postpartum care. The discharge columns expressly exclude newborns. No examined report has an all-payer discharge entry on the nursery row. A dash below means the labor and delivery day cell is absent from the released numeric table. [CMS Provider Reimbursement Manual, Chapter 40, §4005.1 and Worksheet S-3](https://www.cms.gov/regulations-and-guidance/guidance/manuals/downloads/p152_40.zip)

| Fiscal year | Schneider nursery days | Juan F. Luis nursery days | Schneider labor and delivery days | Juan F. Luis labor and delivery days |
| --- | ---: | ---: | ---: | ---: |
| 2013 | 2,123 | 2,280 | — | — |
| 2014 | 2,110 | 2,187 | — | 425 |
| 2015 | 1,737 | 1,929 | — | 406 |
| 2016 | 2,142 | 1,597 | 446 | 383 |
| 2017 | 1,278 | 1,475 | 48 | 382 |
| 2018 | 1,443 | 1,308 | 54 | 253 |
| 2019 | 1,956 | 1,407 | 13 | 285 |
| 2020 | 1,812 | 1,269 | 23 | 280 |

## Match observation windows before comparing totals

Reaggregating the published 48 district birth counts to the hospital calendar gives 695, 628 and 505 in FY2016–FY2018. The FY2018 district tally declined by 19.6% from FY2017 while Schneider’s recorded nursery days increased by 12.9%. The district’s coverage and geographic assignment still require confirmation. An estimate of days per infant would require matched birth and stay records with the same facility coverage. [District monthly table](https://cfvi.net/wp-content/uploads/2026/10/CFVI-CERC-Community-Needs-Assessment-E-Report_February-2019_Bookmarked.pdf#page=84)

FY2016 has full overlapping federal territorial records. On the same October 2015–September 2016 window NCHS gives 1,262 Virgin Islands occurrences and 1,250 births to Virgin Islands residents in the reporting territories. The two hospitals reported 3,739 nursery days and 829 labor and delivery days. These four totals describe different events and coverage. The two NCHS calendar-year totals still reproduce the published occurrence and residence controls for both years. [Territorial source pins and layouts](../data/natality-sources.toml) · [NCHS coverage definitions](../notes/audits/territorial-natality-2013-2019.md)

Will can request the hospital birth logs as aggregate month-of-birth counts with facility, maternal residence, newborn transfers and late additions identified. Ask the two hospitals for the worksheet source extracts covering FY2017 and FY2018 and any changes in service-date assignment or coding. Compare the hospital occurrence counts with the district and registrar returns, including non-hospital deliveries. Ask the registrar for a separate residence cross-tab including out-of-territory deliveries and revisions. The five incomplete maternal-residence years still require those original records. [Title V source and recovery plan](2026-12-12_will_usvi_title_v_birth_and_screening_scope.md) · [Registration provenance](2026-12-09_will_usvi_birth_registration_provenance.md)

## Verification and reproduction

A streaming Python ZIP read and a separate `unzip` and AWK projection agreed on 160,519,683 numeric rows and all 34 selected cells across eight archives. Both required the two provider numbers and joined the worksheet cells on report ID. The Python reader verified every fiscal window and checked each selected cell for duplicate keys. Poppler and PyMuPDF independently confirmed the instruction text and form labels in Chapter 40 and all 48 monthly district counts. Python and AWK independently reproduced the three district fiscal-year figures and both FY2016 NCHS totals. The pinned NCHS ZIPs and decoded 2015 member matched the repository’s existing SHA-256 values.

Download one archive at a time when space is limited and match its SHA-256. The numeric member can exceed 680 MB uncompressed. Stream it through the projection. CMS describes the underlying collection as a highest-status selection of the available reports, so later releases may revise the bytes or report IDs. These cost reports carry statuses 1–4 across the 16 records. [CMS release description](https://www.cms.gov/data-research/statistics-trends-and-reports/cost-reports/hospital-2552-2010-form) · [HCRIS data dictionary and worksheet codes](https://www.cms.gov/files/zip/hospital2010-documentation.zip)

```bash
set -o pipefail
year=2017
archive="hosp10fy${year}.zip"
unzip -p "$archive" "HOSP10_${year}_nmrc.csv" |
  LC_ALL=C awk -F, '
    NR == FNR {
      if ($3 ~ /^48/) {
        provider[$1]=$3
        print $3, $1, $5, $6, $7 > "/dev/stderr"
      }
      next
    }
    { rows++ }
    $1 in provider && $2 == "S300001" &&
      ($3 == "01300" || $3 == "03200" || $3 == "03201") &&
      ($4 == "00700" || $4 == "00800" || $4 == "01500") {
        sub(/\r$/, "", $5)
        print provider[$1], $1, $3, $4, $5
      }
    END { print "Numeric rows", rows > "/dev/stderr" }
  ' <(unzip -p "$archive" "HOSP10_${year}_rpt.csv") -
```

For the district windows extract PDF page 84 and sum October–December of the preceding calendar year with January–September of the named fiscal year. For the federal archives, use the [2015 decoding receipt](../notes/audits/territorial-natality-2013-2019.md#reproduce-the-monthly-tabulation) and the one-based inclusive birth-date positions 9–14, occurrence positions 24–25 and maternal-residence positions 89–90. Keep dates `201510` through `201609` and tally `VI` in each geography field separately.

| Source | Bytes | SHA-256 |
| --- | ---: | --- |
| [FY2013](https://downloads.cms.gov/files/hcris/hosp10fy2013.zip) | 140,955,634 | `6693b8174b9d6d10c3dab75f7bdaad829c33b9feabea6367d02827a233163951` |
| [FY2014](https://downloads.cms.gov/files/hcris/hosp10fy2014.zip) | 139,663,440 | `9608b4a65830a25b423a7a68f44b53dc3fc35c1cc163309a1530b7fb1bb20662` |
| [FY2015](https://downloads.cms.gov/files/hcris/hosp10fy2015.zip) | 139,591,078 | `45e2fe181aa3dc648fc7ea169ea7c72c25127ddbda699b8b148cf99b968ba367` |
| [FY2016](https://downloads.cms.gov/files/hcris/hosp10fy2016.zip) | 139,117,658 | `f1215113d3458437ac973c14d2250fe6a19406efd9bb5d63d76258cff4693daf` |
| [FY2017](https://downloads.cms.gov/files/hcris/hosp10fy2017.zip) | 139,098,891 | `b3f66b7188b2dfb08e4d8ead4a3004cf5db8e144b54eebabb6f2b551ccdb45cb` |
| [FY2018](https://downloads.cms.gov/files/hcris/hosp10fy2018.zip) | 139,460,292 | `2a3e60f4e4e88410d90df790e6d2c1d0f23d7883eba57be1ce32b22dacbc373a` |
| [FY2019](https://downloads.cms.gov/files/hcris/hosp10fy2019.zip) | 138,909,879 | `a1b7f2048034d1c00a6b366d87f1ea57a73867f8778091d4bbafaa43c0cf2012` |
| [FY2020](https://downloads.cms.gov/files/hcris/hosp10fy2020.zip) | 137,366,306 | `90a42362736f9ab479a8907474ce93ced20929fa72ce69a59125eebef1eb522d` |
| [CMS provider reports](https://downloads.cms.gov/files/hcris/hosp10-reports.zip) | 10,865,019 | `307feaf283c7796fe6bde2f6f86ef4e47a20d95e751c13bb109e1fcd062a7d06` |
| [HCRIS documentation](https://www.cms.gov/files/zip/hospital2010-documentation.zip) | 1,066,422 | `dc5eac80548ee28483e54d6b4edfe87725f5984a73fb0d24ee57d21ada4b6aea` |
| [CMS manual and worksheet](https://www.cms.gov/regulations-and-guidance/guidance/manuals/downloads/p152_40.zip) | 7,154,622 | `83de4a1d9a330e2e2d791ef0825b6498be937d513b3d0452b6ad137d91a31081` |
| [February 2019 district assessment](https://cfvi.net/wp-content/uploads/2026/10/CFVI-CERC-Community-Needs-Assessment-E-Report_February-2019_Bookmarked.pdf#page=84) | 24,586,309 | `4bf51a304a594ce599cd75a3c4422811d7da29f268c63c397fd86adcc4c7450f` |
