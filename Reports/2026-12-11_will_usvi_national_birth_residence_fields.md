# Virgin Islands maternal residence in the national natality releases

11 December 2026 · Starting main `d3e4b3acbc32b9a65b07ad42539b56b4eed84559` · [Region 2 decision #50](https://github.com/will-s-hart/rsv-seasonality/issues/50)

The five national files bound the number of registered births in the 50 states and DC to U.S. Virgin Islands (USVI) residents. The public files put those records in a combined category for mothers residing outside the 50 states and DC. Its size ranges from 8,583 to 10,099 across the five missing years. Each total is an upper bound for the state/DC portion alone. It is too broad to estimate the number of USVI residents who gave birth there or to supply any of the missing months. The existing territory files separately identify the 26 Puerto Rico deliveries to USVI residents. [National file catalogue](https://www.cdc.gov/nchs/data_access/vitalstatsonline.htm) · [Territory archive audit](../notes/audits/territorial-natality-2013-2019.md)

| Birth year | Births occurring in the 50 states or DC | Births to residents of the 50 states or DC in that file | Births to all other residents in that file |
| --- | ---: | ---: | ---: |
| 2013 | 3,940,764 | 3,932,181 | 8,583 |
| 2014 | 3,998,175 | 3,988,076 | 10,099 |
| 2017 | 3,864,754 | 3,855,500 | 9,254 |
| 2018 | 3,801,534 | 3,791,712 | 9,822 |
| 2019 | 3,757,582 | 3,747,540 | 10,042 |

## What a geographic extract could resolve

The 2019 restricted layout gives infant birth year and month as `DOB_YY` and `DOB_MM`. It names the place-of-birth jurisdiction `OSTATE` and the mother's residential jurisdiction `MRSTATE`. Both geography fields define `VI` and `PR` separately. `XOSTATE` and `XMRSTATE` are the expanded geography fields. The state/DC residence flag `RESTATUS=4` covers residence outside the 50 states and DC, including US territories. Territory files use a separate definition for that flag. The documented fields support an aggregate request for USVI residence at delivery by infant birth month and occurrence jurisdiction, subject to confirmation that NCHS has the necessary files and fields in each year. [Restricted layout, birth date and occurrence](https://www.cdc.gov/nchs/data/nvss/2019-natality-file-layout.pdf#page=2) · [Maternal residence](https://www.cdc.gov/nchs/data/nvss/2019-natality-file-layout.pdf#page=8) · [Residence flag](https://www.cdc.gov/nchs/data/nvss/2019-natality-file-layout.pdf#page=11)

A 2026 restricted-file study included USVI maternal residence in an analysis pooling January 2014 through December 2023. Its study population comprised hospital singleton live births with additional eligibility filters. Figure 1 shows a pooled USVI estimate. Supplement 1's pre-pandemic analysis still pools territory residence, and Supplement 2 directs data requests to the national source through a data use agreement. The study establishes that USVI residence can be identified in the pooled files it used. The published results leave the coverage of each missing year unresolved. [Study methods](https://pmc.ncbi.nlm.nih.gov/articles/PMC13022733/#H1-2-ZOI260145) · [Public supplements](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC13022733/supplementaryFiles)

An independent qualitative study recruited 18 women who were in the USVI during the 2017 hurricanes and were pregnant during or became pregnant within two months after the storms. Four reported delivering at mainland hospitals and 14 delivered in the USVI. Table 2 agrees with the results paragraph. The published cohort does not provide each of the four delivery dates or maternal residence as registered at delivery. Its purposive recruitment and storm-time residence definition support keeping mainland deliveries in the records request. These counts cannot be added to the Puerto Rico natality totals or used to estimate the Virgin Islands resident birth series. [Post-hurricane study, Table 2](https://pmc.ncbi.nlm.nih.gov/articles/PMC9759877/#Tab2)

Will can request the monthly aggregate for maternal residence `VI` by place of occurrence in the USVI, Puerto Rico, the 50 states and DC, and other or unknown jurisdictions. Ask NCHS which geography fields, occurrence sources and vintages support each missing year, including whether the USVI occurrence records exist in the restricted files. Ask the registrar which out-of-territory births enter its extract and how it reconciles duplicates with NCHS. The verified 2015 and 2016 residence totals provide controls. The five missing years remain open for the full Region 2 sensitivity. [NCHS restricted-file documentation](https://www.cdc.gov/nchs/nvss/nvss-restricted-data.htm) · [Original registrar request](2026-12-09_will_usvi_birth_registration_provenance.md) · [Region 2 decision](https://github.com/will-s-hart/rsv-seasonality/issues/50)

## Source verification

I downloaded all five federal ZIPs and their year-specific guides on 11 December 2026. All 19,362,809 records had residence flags from 1 through 4. A streaming fixed-width read reproduced both United States totals in Table A for every year. In each case, the count flagged 4 equaled occurrences minus births to residents of the 50 states and DC. The 2013 layout uses position 138, and the four later layouts use position 104. A separate PDF parser reproduced all five printed pairs. An independent Python read matched the four 2017 status counts. The restricted study's methods agreed in the NCBI and Europe PMC records. The source files remain outside Git.

| Year | National ZIP and SHA-256 | NCHS Table A guide and SHA-256 |
| --- | --- | --- |
| 2013 | [Nat2013us.zip](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Datasets/DVS/natality/Nat2013us.zip) · `1479de693e61b1aadd04458a2961046f263dd81a2a0ad5acf72802091a366bdb` | [2013 guide](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/natality/UserGuide2013.pdf#page=122) · `176d20195ad88552614bbef2a79e7eaf1dd60a95d004295c2f362f9489875ac9` |
| 2014 | [Nat2014us.zip](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Datasets/DVS/natality/Nat2014us.zip) · `38d009deb578ec93f95b29c2c6cac668c89bbc51d5c7e0a6e2e268876163e55d` | [2014 guide](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/natality/UserGuide2014.pdf#page=126) · `b9beb4043e93167be4ec6c91f6ea28be1fb53c400f1338be77de5d2bec959654` |
| 2017 | [Nat2017US.zip](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Datasets/DVS/natality/Nat2017US.zip) · `24a19e1137cd44468e198300c729b7c40f4b88f8da0c08502934e463a0b9444d` | [2017 guide](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/natality/UserGuide2017.pdf#page=87) · `be30837777af096f008f38a5949b2f115731ab1c9f6e2ad34884fea0af59b604` |
| 2018 | [Nat2018us.zip](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Datasets/DVS/natality/Nat2018us.zip) · `d1cba3693416697f16f55c0a032e50ce0f7a256afd80690afded06ebd295a1c6` | [2018 guide](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/natality/UserGuide2018.pdf#page=86) · `98723925cb412301bed96d78e6de03ea4a3be6802a3f1061962dbf796ca5a595` |
| 2019 | [Nat2019us.zip](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Datasets/DVS/natality/Nat2019us.zip) · `453080600d044766d4549d7ade90b06ae03d6f415844288dbbfd66f7765312b1` | [2019 guide](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/natality/UserGuide2019-508.pdf#page=86) · `780fdc49088976934f520f06f61549f4a0dc38c830735abbf3e9f4796b4a868f` |

The restricted layout PDF has SHA-256 `797071bd0bfea7e029199304cbeb82b561a8dbb8679db910de276e3edb247b8d`. The two study supplement PDFs have SHA-256 `fe07427a912e0912a8dcbaf4b112190f026bb2bc9ddf78727098fad88da9395b` and `d1a2d1d441bd98fbe7daaae45ea9f1815f58c892479e1ebca5c02d41bd14be40`. The Europe PMC article XMLs have SHA-256 `abf943d23b02041a1aebd6a96d008c1207e38a96390a24c1d27e915bb550e912` for the restricted-file study and `590dcbc3ef64e8e322cf1e59221eb310f1529bcb6069ff3e8791182924307d8a` for the hurricane study. [Restricted layout](https://www.cdc.gov/nchs/data/nvss/2019-natality-file-layout.pdf) · [Supplements](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC13022733/supplementaryFiles) · [Restricted study XML](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC13022733/fullTextXML) · [Hurricane study XML](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC9759877/fullTextXML)

To reproduce the table, verify the ZIP hashes and run this block in the directory containing the downloads. Use an `unzip` build that supports Deflate64. The output columns are ZIP filename, all occurrences, occurrences to state/DC residents, and occurrences to other residents.

```bash
set -euo pipefail
for archive in Nat2013us.zip Nat2014us.zip Nat2017US.zip Nat2018us.zip Nat2019us.zip; do
    position=104
    if [[ $archive == Nat2013us.zip ]]; then
        position=138
    fi
    unzip -p "$archive" | LC_ALL=C awk -v archive="$archive" -v position="$position" '
        {
            status = substr($0, position, 1)
            if (status !~ /^[1234]$/) invalid++
            counts[status]++
        }
        END {
            if (invalid || NR == 0) exit 1
            print archive, NR, counts[1] + counts[2] + counts[3], counts[4]
        }
    '
done
```
