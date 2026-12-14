# Japan RSV antigen billing and sentinel notifications

3 December 2026. At national scale, outpatient and inpatient antigen billing and paediatric sentinel notifications all peak in September within the eight fully matched months from April to November 2019. At annual scale, directions agree less often in Hokkaido and Okinawa than they do nationally. These are service counts and notifications on their original scales. [NDB extract and provenance](../../data/pilots/ndb-rsv-antigen/) · [Final NESID source audit](surveillance-audit-2013-2019.md#japan-idwr-and-nesid)

## Matched dates and comparison

Use the qualitative RSV antigen billing code `160117610` separately for outpatient and inpatient care. National and provider-prefecture service counts cover fiscal years starting on 1 April. The complete fiscal matches are FY2014–FY2018. Compare annual reports nationally and for Hokkaido and Okinawa. A separate NDB table gives national service months for FY2019. The matched months end in November because the pinned NESID diagnosis-year grid ends on 29 December 2019. December 30 and 31 belong to diagnosis-year 2020. The monthly comparison therefore covers the national April–November window. [NDB tabulations](../../data/pilots/ndb-rsv-antigen/README.md) · [NESID week conventions](weekly-observations-2013-2019.md)

Sum NESID case counts from weeks wholly inside each period to get a lower bound. For the upper bound, also count every case from weeks that overlap its start or end. This allows an arbitrary distribution of diagnosis days within each week. Treat adjacent annual directions as determinate only when the two count bounds are disjoint. All 12 adjacent comparisons meet that criterion. Across the four changes per geography, outpatient directions agree 4/4 nationally, 2/4 in Hokkaido and 3/4 in Okinawa. Inpatient directions agree 3/4, 2/4 and 2/4 respectively. From FY2017 to FY2018 both billing counts rose in both prefectures while sentinel counts fell. Okinawa's lower FY2017 count still exceeds its upper FY2018 count by ten notifications. [Full comparison tables](#comparison-tables)

September's lower national notification count of 37,504 exceeds the next-highest monthly upper bound, August's 25,954. September has 23,819 outpatient bills and 15,554 inpatient bills, the highest service month in either setting across the published FY2019 billing table. National counts for ages 0–4 account for 99.8–99.9% of the reported outpatient services and 84.5–89.3% of inpatient services, using the national totals and summing the two published 0–4 cells. Prefecture, month and age are separate tabulations. The observed age mix therefore describes the national billing series at fiscal-year resolution. [Published source workbooks](../../data/pilots/ndb-rsv-antigen/sources.csv)

## Use in the observation analysis

Use these results as a retrospective timing cross-check and as evidence for considering location-specific reporting scales. A bill counts a service under one code. Repeat services, other assays, patient eligibility, service and diagnosis dates, and differences in provider coverage can all affect comparisons. Provider-prefecture totals include providers outside the designated paediatric sentinel network. A weekly ascertainment or coverage adjustment requires testing or reporting records from that network by week, location and, where possible, age. Use the existing Japan count and sentinel-site inputs while pursuing that evidence. Keep this retrospective diagnostic separate from fitting or selecting models using the temporal holdout. [Japanese notification definitions and reimbursement](surveillance-audit-2013-2019.md) · [Japan likelihood interface](../modelling-methodology.md#aggregate-observation-interface)

## Reproduce the comparison

Stage the official files and install the workbook readers using the [surveillance audit instructions](surveillance-audit-2013-2019.md#reproduce-the-tabulations). The comparison verifies the existing surveillance pins before reading NESID. The optional billing replay downloads the 13 MHLW workbooks and verifies each one against its recorded SHA-256.

```sh
(cd data/pilots/ndb-rsv-antigen && sha256sum -c SHA256SUMS)
python3 -B scripts/extract_ndb_rsv_antigen.py /tmp/ndb-rsv-antigen-counts.csv
cmp /tmp/ndb-rsv-antigen-counts.csv data/pilots/ndb-rsv-antigen/counts.csv
python3 -B scripts/compare_japan_ndb_billing.py data/raw/surveillance-audit
```

## Comparison tables

| Fiscal year | Area | NDB outpatient | NDB inpatient | NESID notifications |
| --- | --- | ---: | ---: | ---: |
| 2014 | Japan | 151,691 | 128,118 | 105,266–106,540 |
| 2014 | Hokkaido | 10,643 | 7,505 | 5,969–6,057 |
| 2014 | Okinawa | 6,357 | 4,458 | 1,334–1,415 |
| 2015 | Japan | 157,067 | 129,267 | 114,234–115,582 |
| 2015 | Hokkaido | 10,023 | 7,491 | 6,289–6,364 |
| 2015 | Okinawa | 7,877 | 4,127 | 1,810–1,923 |
| 2016 | Japan | 152,795 | 124,326 | 96,549–97,777 |
| 2016 | Hokkaido | 9,914 | 7,373 | 5,086–5,160 |
| 2016 | Okinawa | 7,300 | 3,587 | 1,512–1,613 |
| 2017 | Japan | 184,051 | 138,812 | 143,849–145,649 |
| 2017 | Hokkaido | 12,053 | 8,242 | 7,115–7,274 |
| 2017 | Okinawa | 8,793 | 4,302 | 2,344–2,439 |
| 2018 | Japan | 173,653 | 141,322 | 121,274–122,424 |
| 2018 | Hokkaido | 12,221 | 8,920 | 6,315–6,416 |
| 2018 | Okinawa | 9,244 | 4,789 | 2,272–2,334 |

| Service month | NDB outpatient | NDB inpatient | NESID notifications, Japan |
| --- | ---: | ---: | ---: |
| 2019-04 | 17,533 | 12,638 | 6,681–7,380 |
| 2019-05 | 14,943 | 12,495 | 2,694–4,159 |
| 2019-06 | 13,118 | 11,675 | 3,420–4,186 |
| 2019-07 | 14,328 | 12,775 | 8,530–12,986 |
| 2019-08 | 16,389 | 13,265 | 13,757–25,954 |
| 2019-09 | 23,819 | 15,554 | 37,504–51,807 |
| 2019-10 | 18,809 | 13,401 | 12,947–22,328 |
| 2019-11 | 12,779 | 10,514 | 5,537–10,016 |

| Fiscal year | National outpatient, age 0–4 | National inpatient, age 0–4 |
| --- | ---: | ---: |
| 2014 | 99.8% | 89.3% |
| 2015 | 99.9% | 87.4% |
| 2016 | 99.9% | 87.3% |
| 2017 | 99.9% | 87.3% |
| 2018 | 99.9% | 86.5% |
| 2019 | 99.8% | 84.5% |
