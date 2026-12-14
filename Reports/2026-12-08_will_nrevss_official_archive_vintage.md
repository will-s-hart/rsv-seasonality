# Compare the archived official NREVSS export with the pilot pin

8 December 2026 · Starting main `cb046e53a64152e5ae1a174a5ce257de957ed2ea` · [Retrospective cutoff issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

The full official CDC CSV preserved on **2 June 2023** matches all 10,313 current historical NREVSS rows by diagnostic method, HHS region and Saturday week end. All eight fields match, including detections, tests and the supplied flag. The archived CSV places 1,291 keys at different row positions from the ordered project pin. The archive covers 5,210 PCR and 5,103 antigen rows, with 365 weeks per method in each pilot region over MMWR years 2013–2019. It establishes an earlier full file reference than the previously checked December 2023 study copy. [Full CDC export capture](https://web.archive.org/web/20230602024219id_/https://data.cdc.gov/api/views/52kb-ccu2/rows.csv?accessType=DOWNLOAD) · [December study comparison](2026-12-06_will_nrevss_replication_vintage.md)

| Archived response | Capture timestamp in UTC | SHA-256 after HTTP decompression |
| --- | --- | --- |
| Official catalogue HTML | 2022-10-21 17:26:03 | `4f32474752fad77177efe03c057f49367512442c2bc1b217f0bffd2031a626d8` |
| Full legacy CSV export | 2023-06-02 02:42:19 | `cad7fe88b43397ac6e8a1c42be028d076789c61739898eeb88ad073dec9b1f60` |
| Resource CSV without a query limit | 2023-06-02 02:42:41 | `c3a6f8ca0cd5d721b8a6221a0bae2b5edbeb2af6b2675898b5f2b697eb1312d9` |

The archived catalogue describes dataset `52kb-ccu2` as published and records 21 October 2022 at 13:28:24 UTC for publication and 13:28:18 UTC for the row update. The next-day HHS inventory points to the legacy live export. The separately captured June resource CSV contains 1,000 rows, all matching the ordered pin’s first 1,000 rows. The full legacy capture supplies the verified complete row contents. [October catalogue capture](https://web.archive.org/web/20221021172603id_/https://data.cdc.gov/Laboratory-Surveillance/Respiratory-Syncytial-Virus-Laboratory-Data-NREVSS/52kb-ccu2) · [HHS export list](https://us-dhhs-aa.s3.us-east-2.amazonaws.com/7zgq-bp9w_2022-10-22T00-10-15.txt) · [June resource capture](https://web.archive.org/web/20230602024241id_/https://data.cdc.gov/resource/52kb-ccu2.csv)

Two downloads of the legacy replay produced the same decoded bytes and named the exact capture time in the replay headers. A direct parser matched all eight fields by native key. A separate SQLite set comparison found zero differences in either direction for the full file and verified the resource rows as a subset. The three-file command reproduced the match, preserved the earlier two-file command's bytes and rejected a changed archive before writing output. All 221 Python fixtures, Julia 1.11.2 setup and the Git whitespace check passed. [Download and verification commands](../notes/audits/nrevss-replication-vintage.md) · [Current source pin](../scripts/surveillance_sources.sha256)

Will can cite the June capture for the retrospective file and ask CDC for dated weekly releases and the history of corrected reports and flags. The current evidence leaves the October 2022 row contents and original availability by reporting week unresolved.
