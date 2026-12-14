# Puerto Rico occurrence geography in the 2017 Virgin Islands birth discrepancy

10 December 2026 · Starting GitHub main `dbbfaec5bcad0674848e51a7b34867bc1444405f` · [Geography issue #50](https://github.com/will-s-hart/rsv-seasonality/issues/50)

The 2017 NCHS files publish different municipal detail for births in Puerto Rico. After grouping births by San Juan versus all other Puerto Rico occurrence codes, the eight-record difference stays confined to U.S. Virgin Islands maternal residence. The linked denominator has four more counts in each occurrence group. Every populated month and occurrence group for each other residence code agrees across the two files. [Prior territory-level comparison](2026-12-10_will_usvi_linked_birth_denominators.md)

| Puerto Rico place of occurrence | Standalone natality, all residences | Linked denominator, all residences | Standalone, Virgin Islands residents | Linked, Virgin Islands residents |
| --- | ---: | ---: | ---: | ---: |
| San Juan (`127`) | 7,359 | 7,363 | 4 | 8 |
| Other published codes combined | 17,014 | 17,018 | 5 | 9 |
| Total | 24,373 | 24,381 | 9 | 17 |

The standalone archive contains five named municipality codes and `999` for Puerto Rico occurrence. The linked archive contains only San Juan and `999`. The four municipality codes published only in the standalone archive cover 7,848 births. The comparison uses the shared split and does not assign the linked `999` births to individual municipalities. Both files identify Virgin Islands residence at positions 89–90 of the birth record. The separate country-code table uses `VI` for the British Virgin Islands and `VQ` for the U.S. Virgin Islands, so the field position matters. [Standalone geography layout, pp. 40–41](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/natality/UserGuide2017.pdf#page=40) · [Country codes, p. 47](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/natality/UserGuide2017.pdf#page=47) · [Linked archive geography addendum](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Datasets/DVS/periodlinkedter/LinkPE17PS.zip)

Across the 56 populated month, occurrence-group and residence combinations, 49 agree. The seven other combinations are all higher in the linked file and sum to eight additional counts, seven for January through July and one for November. The territorial Title V application describes deliveries outside the territory after the September hurricanes. That account cannot explain the January–July difference through post-hurricane deliveries. The two releases do not establish when earlier records were submitted or revised. The 2017 cohort instructions use the same period denominator, so rebuilding the cohort would reuse this source. [2017 relocation account, p. 105](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2019#page=105) · [2017 cohort instructions, p. 3](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/period-cohort-linked/18PE17CO_linkedUG.pdf#page=3)

## Verification

The original public-use ZIPs match the digests below. Python checked the record widths before line endings, the 2017 birth year and valid birth months on all 29,851 standalone and 27,673 linked records. Python and the independent `awk` projection below agreed on every aggregate cell. Poppler and MuPDF verified the linked guide's printed controls, including 24,381 Puerto Rico occurrences and 24,310 Puerto Rico residents. The standalone guide also prints 24,310 Puerto Rico residents. Both archives reproduce 3,292 Guam occurrences. The linked guide’s 3,287 Guam maternal residents also matches standalone when restricted to the linked file’s territory coverage. Standalone publishes 3,297 Guam maternal residents in all, including ten births occurring in the Northern Mariana Islands. [Linked Documentation Table 1, p. 54](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/periodlinked/LinkPE17Guide.pdf#page=54) · [Standalone Table A, p. 88](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/natality/UserGuide2017.pdf#page=88)

| Public source | SHA-256 |
| --- | --- |
| [Standalone 2017 natality ZIP](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Datasets/DVS/natality/Nat2017ps.zip) | `6e02d9d3e7879bf07251bcb5c7ff4ac0d980a306cc3fa0b9f045917f56229b36` |
| [2017 period linked ZIP](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Datasets/DVS/periodlinkedter/LinkPE17PS.zip) | `085557682937d4daffbe325ff6657afcc3ac4ff5c47710069dbdf412236ec440` |
| [Standalone layout](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/natality/UserGuide2017.pdf) | `be30837777af096f008f38a5949b2f115731ab1c9f6e2ad34884fea0af59b604` |
| [2017 period linked guide](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/periodlinked/LinkPE17Guide.pdf) | `1871bb1e8c1daa5e8c32147eb1e50fde6be6bcba44e0251c2ddf69c775da117c` |
| [2017 cohort instructions](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/period-cohort-linked/18PE17CO_linkedUG.pdf) | `d45465571fbbe5e3b8483be71e941f8c53bcfb0728f459032420988c093af7d3` |

Save the source ZIPs as `natality.zip` and `linked.zip` in an ignored working directory. The following command emits sorted counts by birth month, occurrence group and residence code. Keep the public-use files and the generated tabulations outside Git.

```bash
set -euo pipefail
summarize() {
    unzip -p "$1" "$2" |
        LC_ALL=C awk 'substr($0, 24, 2) == "PR" {
            county = (substr($0, 28, 3) == "127") ? "127" : "other"
            key = substr($0, 13, 2) "\t" county "\t" substr($0, 89, 2)
            totals[key]++
        }
        END {
            for (key in totals) print key "\t" totals[key]
        }' |
        LC_ALL=C sort
}
summarize natality.zip Nat2017PublicPS.c20180516.r20180809.txt > natality-geography.tsv
summarize linked.zip VS17LINK.Public.PSDENOMPUB > linked-geography.tsv
sha256sum natality-geography.tsv linked-geography.tsv
```

The standalone and linked table digests are `cf71a1b1ab1b5bf417a8e6071628927bcdb96f28498b1fb7a54c6b0c240b6fa6` and `8de60efa8d65c46ede68aa78b6e67dff4b83e54cc67cfc4c4bf66375f318a24e`, respectively.

Will can ask NCHS which Puerto Rico extract supplied the 2017 linked denominator and how the release retained or revised the additional counts in both occurrence groups. The request should include when the January–July records were supplied and the rule behind the coarser municipal detail. The registrar still needs to provide compatible monthly maternal-residence and occurrence counts for 2013, 2014 and 2017–2019. [Territorial natality audit](../notes/audits/territorial-natality-2013-2019.md#linked-birth-denominator-coverage) · [Region 2 decision](https://github.com/will-s-hart/rsv-seasonality/issues/50#issuecomment-7457106083)
