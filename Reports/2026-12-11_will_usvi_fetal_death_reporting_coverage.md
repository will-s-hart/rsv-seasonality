# Virgin Islands reporting coverage across two federal vital-record series

11 December 2026 · [Starting GitHub main `a29aefd39d52a9c265b29d4e2c62985791ca7fe6`](https://github.com/will-s-hart/rsv-seasonality/commit/a29aefd39d52a9c265b29d4e2c62985791ca7fe6) · [Geography issue #50](https://github.com/will-s-hart/rsv-seasonality/issues/50)

The National Center for Health Statistics (NCHS) fetal-death guides document no U.S. Virgin Islands (USVI) submission for 2013, 2014 and 2017–2019. Those are the five years with no local live-birth records in the pinned public territories archives. The 2014 fetal-death release still contains three records for USVI residents, all from Puerto Rico. In 2020, NCHS says it received 11 USVI fetal-death records and excluded them from the public file due to the small number of events. The final 2020 live-birth release again publishes a USVI residence total. Each vital-record series has its own scope and release history. The five missing monthly live-birth series remain open. [Pinned live-birth reconciliation](../notes/audits/territorial-natality-2013-2019.md) · [NCHS 2020 final births, Table 6](https://www.cdc.gov/nchs/data/nvsr/nvsr70/nvsr70-17.pdf#page=21) · [NCHS 2020 fetal-death guide, p. 4](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/fetaldeath/2020fetaluserguide.pdf#page=4)

| Event year | USVI fetal-death submission status in guide | Public territories file records, all jurisdictions | Public fetal deaths occurring in USVI, all gestations | Public fetal deaths to USVI residents, all gestations | Of resident records, events in Puerto Rico |
| --- | --- | ---: | ---: | ---: | ---: |
| 2013 | Did not report | 467 | 0 | 0 | 0 |
| 2014 | Did not report | 478 | 0 | 3 | 3 |
| 2015 | Included | 440 | 23 | 23 | 1 |
| 2016 | Included | 385 | 23 | 24 | 1 |
| 2017 | Did not report | 313 | 0 | 0 | 0 |
| 2018 | Did not report | 307 | 0 | 0 | 0 |
| 2019 | Did not report | 247 | 0 | 0 | 0 |
| 2020 | 11 reported, public exclusion | 272 | 0 | 0 | 0 |

Table 2 of the 2014, 2015 and 2016 guides counts 3, 18 and 19 USVI-residence events, respectively, at stated or presumed 20 weeks or more. All three match the public files when applying the documented tabulation flags. Table 3 gives 22 USVI occurrences in 2015, while both territories ZIP editions give 23. One occurrence has residence `XX` and residence status `4`. Omitting status `4` reproduces all five published territorial occurrence totals for 2015, including Puerto Rico’s 356 instead of 360. The 2016 Table 3 gives 23 USVI occurrences and six Northern Marianas occurrences, matching the records with all residence statuses included. Ask NCHS which filter or extract it used for the 2015 table. [2014 guide, Table 2](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/fetaldeath/2014FetalUserGuide.pdf#page=44) · [2015 guide, Tables 2 and 3](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/fetaldeath/2015FetalUserGuide.pdf#page=57) · [2016 guide, Tables 2 and 3](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/fetaldeath/2016FetalUserGuide.pdf#page=44)

The 2015 and 2016 files mark all 46 USVI occurrence rows `A`, the published code for the 2003 fetal-death form. The 2017 guide corrects the earlier guides and states that USVI was still using the 1989 fetal-death form in 2015–2016. Use the correction for those years. Ask NCHS whether it revised the public `VERSION` field or redistributed the affected data under another issue date. [2015 guide, revision history](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/fetaldeath/2015FetalUserGuide.pdf#page=6) · [2016 guide, revision history](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/fetaldeath/2016FetalUserGuide.pdf#page=7) · [2017 correction, p. 14](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/fetaldeath/2017FetalUserGuide.pdf#page=14)

## Source verification and replay

The catalogue identifies separate reports and territories ZIPs. The checks read only the occurrence, maternal residence, residence status, version and tabulation fields and kept aggregate counts. Python’s `zipfile` and a separate `unzip` and awk pass agreed on the four geography counts in the table, the three 20-week residence totals and the 46 version flags. Poppler and PyMuPDF agreed on the federal table values and scope notes. The two ZIPs without causes of death reproduce the corresponding geography and coverage counts from the main ZIPs. [NCHS fetal-death catalogue](https://www.cdc.gov/nchs/data_access/vitalstatsonline.htm#Fetal_Death)

| Year | Guide SHA-256 | Territories ZIP SHA-256 |
| --- | --- | --- |
| 2013 | `b72abb47def89ac71041289f32d47d9df0497d4e0becfaa3ea1d8ecf2253dfac` | `9e39de593bf4b8b9c59d6497038b36897429c9074a2577b216ea29290889c8e2` |
| 2014 | `58d554b83c24567d38d2f9cd24bffb51597ba50d0422d63008bf629969e9fcb2` | `f39d3929043b1ca661b66f3b51dcdd72777bb40027e6a406b5c1a0587c4be48a` |
| 2015 | `57ea74354c163995b900933ca2bf10f417216293acb95f03b4623d9a48568021` | `c91f89f7ce3e04d49ea44c3b796a7bc04c01127dce7f3c4c672e946e385ca82e` |
| 2016 | `279e49dad94b3380890c4e43cdaa7d56647ed90ecc55a7b341bcf5f49542d14a` | `381838499fd08e544a29a9e9de3bf64fde2026f7dcb2dcc0aa0f2bdd07d8ec08` |
| 2017 | `7474a1dbbad1341101d38896b1ab296fe0d2d3dfbca74ed604d76c4d5d68aaa6` | `6b9c36e671cc0e3a809c91c58a394042b86bd1e1fb816037d10e8cfa964fc6e7` |
| 2018 | `d20152b6d939cc156158ab8945e5877e18a90f613c667514ad98483749657385` | `5a3b32cec87f6eaad1abcbd8a3fe7ca165eb76d797410d1e7cad5a1b3d5fa89e` |
| 2019 | `47fab7cca670aa8098eef4eeda18bfa6cdcf4b16d58b68585b1f27bf81f6c53c` | `06070f209a912b5fdbdb429c2289facc1ed3d961147b5252fa9d372055854d1f` |
| 2020 | `3771d8c766d97b9469ec1c1645e9752081550db319ccc62bb896b8d21e723e9a` | `462b20157ac51b8e7fb592eb9370d8eb1d49e6f667fbcc3623d19aa3ef5060da` |

Download the guides and main coverage ZIPs into a scratch directory and compare the printed SHA-256 values with the table. Columns in the replay are event year, all records, USVI occurrences, USVI residence, Puerto Rico occurrences among USVI residents, eligible USVI residence after the fetal-death tabulation flag, and USVI occurrences coded as revised. The final check prints 2015 occurrence counts by territory under both residence-status rules.

```sh
set -eu
cdc=https://ftp.cdc.gov/pub/Health_Statistics/NCHS
for year in 2013 2014 2015 2016 2017 2018 2019 2020; do
    guide="${year}FetalUserGuide.pdf"
    archive="Fetal${year}PS_COD.zip"
    occ=26 res=102 flag=10
    if [ "$year" = 2013 ]; then
        archive="Fetal${year}PS.zip"
        occ=30 res=109 flag=9
    fi
    if [ "$year" = 2020 ]; then guide=2020fetaluserguide.pdf; fi
    curl -fLsS "$cdc/Dataset_Documentation/DVS/fetaldeath/$guide" -o "fetal-$year.pdf"
    curl -fLsS "$cdc/Datasets/DVS/fetaldeathter/$archive" -o "fetal-$year.zip"
    sha256sum "fetal-$year.pdf" "fetal-$year.zip"
    unzip -p "fetal-$year.zip" | LC_ALL=C awk -v y="$year" -v o="$occ" -v r="$res" -v f="$flag" '
        {
            here = substr($0, o, 2); home = substr($0, r, 2)
            if (here == "VI") { local_events++; revised += substr($0,7,1) == "A" }
            if (home == "VI") {
                residents++; pr += here == "PR"; eligible += substr($0,f,1) == "2"
            }
        }
        END {print y, NR, local_events+0, residents+0, pr+0, eligible+0, revised+0}'
done
unzip -p fetal-2015.zip | LC_ALL=C awk '
    {territory = substr($0,26,2); full[territory]++; keep[territory] += substr($0,131,1) != "4"}
    END {for (territory in full) print territory, full[territory], keep[territory]}' | sort
```

The optional [2014 without-cause ZIP](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Datasets/DVS/fetaldeathter/Fetal2014PS.zip) has SHA-256 `aa853f61b738cb13e2d869b3f2e6f80e76e87e69d721b0188f78d5c3a7609629`. The [2015 without-cause ZIP](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Datasets/DVS/fetaldeathter/Fetal2015PS.zip) has SHA-256 `cdc0d0db6209f194d4eeb1438ec4eeb3f0120610cb4e134683a2afbfdba56a01`.

Will can request a year-by-event-type transmission and publication statement from NCHS and the territorial registrar. For the five missing live-birth years, ask which local occurrence and off-island records were received, when each extract was transmitted and accepted, and whether later corrections or backfills are available. Request aggregate live births to USVI-resident mothers by birth month and occurrence jurisdiction, with the exact source vintage. The 2015–2016 live-birth reconciliations give controls for that tabulation. [Geography issue #50](https://github.com/will-s-hart/rsv-seasonality/issues/50)
