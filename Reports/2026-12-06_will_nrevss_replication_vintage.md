# Historical NREVSS release comparison

6 December 2026 · Started from GitHub main `a58f0fe178457264d44c312d1c020cb2fb38b098`.

All 10,313 rows in the current SHA-pinned CDC NREVSS source match the rows in a study replication file recorded on 5 December 2023. The match includes season, week code, week-ending date, HHS region, method, positives, tests and flag. Every key matches and row order is identical. The April 2024 tagged release retains the same bytes under the final filename. [Historical commit](https://github.com/erg6437/RSV-Molecular-Epidemiology/commit/9cdfc24352ffd02bc88c6c29fb2f689e1774a03c) · [Replication release](https://github.com/erg6437/RSV-Molecular-Epidemiology/releases/tag/v1.0.0) · [CDC source](https://data.cdc.gov/Laboratory-Surveillance/Respiratory-Syncytial-Virus-Laboratory-Data-NREVSS/52kb-ccu2/about_data).

| Scope | PCR rows | Antigen rows |
| --- | ---: | ---: |
| All ten regions, July 2010–June 2020 | 5,210 | 5,103 |
| HHS Region 1, MMWR years 2013–2019 | 365 | 365 |
| HHS Region 5, MMWR years 2013–2019 | 365 | 365 |

The HHS archive inventory has ten records dating from October 2022 through September 2026. All ten objects were accessible. Each contained a list of live export or query URLs. The oldest record links to the legacy CSV export. The newest links to the v3 CSV export. All ten inventory rows leave row and column counts blank. The archive dates the catalogue references and leaves the October 2022 row contents and weekly publication history unresolved. [HHS archive inventory](https://healthdata.gov/d/p87i-ihrp) · [October 2022 object](https://us-dhhs-aa.s3.us-east-2.amazonaws.com/7zgq-bp9w_2022-10-22T00-10-15.txt) · [September 2026 object](https://us-dhhs-aa.s3.us-east-2.amazonaws.com/7zgq-bp9w_2026-09-23T00-00-25.txt).

The fresh ordered download matched the existing project pin. An independent SQLite comparison reproduced equality and pilot coverage across all four inputs, including the current legacy and v3 portal CSVs. The v3 export inserts thousands separators into 11 detection entries and 1,909 test entries. Both input pin checks rejected an altered file. Julia 1.11.2 setup and all 135 Python fixtures passed. [Commands and provenance](../notes/surveillance-audit-2013-2019.md#comparison-with-a-dated-replication-copy) · [Comparator](../scripts/check_nrevss_replication_vintage.py).

Will can keep the verified source pin for the retrospective pilot. A real-time replay still needs original weekly vintages or an auditable revision history. Weekly laboratory participation and the NREVSS catchment remain unresolved. [Cutoff decision](https://github.com/will-s-hart/rsv-seasonality/issues/34) · [US panel scope](https://github.com/will-s-hart/rsv-seasonality/issues/50).
