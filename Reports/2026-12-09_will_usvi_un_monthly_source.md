# Trace the provisional 2018 Virgin Islands birth counts to the 2016 archive

9 December 2026 · Starting GitHub main `7c7ad93a9adf613f1f47c0973d735fbf65a53737` · [Geography issue #50](https://github.com/will-s-hart/rsv-seasonality/issues/50)

All twelve monthly counts UNdata labels **2018** match the **2016** NCHS file when selected by U.S. Virgin Islands place of occurrence. Both series total 1,197. The UN rows say `Provisional figure`, `Source Year 2020` and `Data tabulated by year of occurrence`, and their footnote credits NCHS National Vital Statistics Reports. The birth-year tabulation label supplies no maternal-residence definition. The exact match across all twelve months shows that the provisional series duplicates the published 2016 occurrence counts. The original submission and the reason for the 2018 label remain unresolved. [UNdata monthly records](https://data.un.org/Data.aspx?d=POP&f=tableCode%3A55%3BcountryCode%3A850%3BrefYear%3A2018) · [Pinned 2016 NCHS archive](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Datasets/DVS/natality/Nat2016ps.zip)

| Birth month | UNdata labeled 2018 | NCHS 2016, occurrence in U.S. Virgin Islands |
| --- | ---: | ---: |
| January | 131 | 131 |
| February | 86 | 86 |
| March | 121 | 121 |
| April | 84 | 84 |
| May | 84 | 84 |
| June | 80 | 80 |
| July | 85 | 85 |
| August | 85 | 85 |
| September | 119 | 119 |
| October | 113 | 113 |
| November | 102 | 102 |
| December | 107 | 107 |
| Total | 1,197 | 1,197 |

The corresponding NCHS 2016 maternal-residence total is 1,187. The local Title V report labels 976 births by occurrence for 2018. Both the U.S. provisional and final 2018 birth reports say Virgin Islands data were unavailable in those releases. The 2018 NCHS territorial archive contains two maternal-residence records that occurred in Puerto Rico and supplies zero Virgin Islands occurrence records. Keep the UN counts as a source discrepancy and leave the missing maternal-residence months unfilled. [Territorial replay](../notes/audits/territorial-natality-2013-2019.md) · [2018 Title V comparison](2026-12-08_will_usvi_occurrence_controls.md) · [UN and U.S. annual vintages](2026-12-09_will_usvi_un_birth_vintages.md)

## Source replay

The country-filtered and 2018-filtered UNdata pages agree on thirteen records, comprising the total and January through December. The `Live births by sex and urban/rural residence` record gives the same total and source year on the `Total / Both Sexes` row. The 2018-filtered monthly page retrieved on 9 December has SHA-256 `a4985588a453f808890d355aadde51891fe78d9254844d1bad5c486d3fdd7e93`. [Country-filtered monthly records](https://data.un.org/Data.aspx?d=POP&f=tableCode%3A55%3BcountryCode%3A850) · [UNdata annual total](https://data.un.org/Data.aspx?d=POP&f=tableCode%3A4%3BcountryCode%3A850%3BrefYear%3A2018) · [2019 Yearbook, Table 9](https://unstats.un.org/unsd/demographic-social/products/dyb/documents/dyb2019/table09.pdf#page=3)

A fresh CDC download matched the 2016 archive pin `9f5295ff1602ec8df4ee1aeef4bc127cd4ea1a761865e834b07e67bde2e0fddc` and matched a preserved copy byte for byte. The existing archive reader verified the ZIP member and CRC. Independent Python and `awk` tabulations gave identical month counts using positions 9–12 for birth year, 13–14 for birth month and 24–25 for `OCTERR`. The preserved NCHS birth archives for 2013–2019 matched the existing pins. Only 2016 reproduced the twelve UN monthly values. [Archive pins](../data/natality-sources.toml) · [Federal field definitions](../notes/audits/natality-sources-2013-2019.md#territorial-natality-file-inventory)

```sh
unzip -p "$NCHS_2016_ARCHIVE" |
  awk 'substr($0,9,4)=="2016" && substr($0,24,2)=="VI" {n[substr($0,13,2)+0]++}
       END {for (m=1;m<=12;m++) print m,n[m]}'
```

Will can ask UNSD and NCHS for the original Source Year 2020 submission and published table behind the 2018 label, supplying the full month-by-month match. The registrar still needs to provide birth-year and month counts by maternal residence separately from occurrence geography. Torkel can cite the duplicate counts when refreshing the conditional Region 2 proposal. [Geography decision](https://github.com/will-s-hart/rsv-seasonality/issues/50#issuecomment-7457106083) · [Region proposal #51](https://github.com/will-s-hart/rsv-seasonality/pull/51)
