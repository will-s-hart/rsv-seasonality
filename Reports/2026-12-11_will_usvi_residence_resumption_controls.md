# Virgin Islands births after federal occurrence records resumed

11 December 2026 · Starting GitHub main `50b69589de74d9ca2143550a1480ca4233565767` · [Region 2 decision #50](https://github.com/will-s-hart/rsv-seasonality/issues/50)

The public NCHS territory files again contain U.S. Virgin Islands (USVI) occurrences in 2020. The first three years after the 2017–2019 gap give a check on the requested residence and occurrence fields. All 36 birth months have both a USVI occurrence and a USVI maternal-residence count. In each year, adding the USVI-resident births in Puerto Rico to those in the USVI reproduces the published NCHS residence total. The public territory files cover occurrences in the reporting territories. Identifying state/DC deliveries to USVI residents still requires the restricted national geography. [Pilot-year coverage](../notes/audits/territorial-natality-2013-2019.md) · [National geography receipt](2026-12-11_will_usvi_national_birth_residence_fields.md)

| Birth year | Births in the USVI to USVI residents | Births in Puerto Rico to USVI residents | Total USVI resident births in territory file and NCHS tables | All USVI occurrences in territory file | Title V Form 4 occurrences | Form 4 minus territory file |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 2020 | 874 | 2 | 876 | 930 | 974 | +44 |
| 2021 | 902 | 1 | 903 | 918 | 906 | −12 |
| 2022 | 865 | 3 | 868 | 869 | 870 | +1 |

The user guides’ Table A and the final reports’ Table 6 both give 876, 903 and 868 by residence. All three Table A occurrence cells for the Virgin Islands are marked unavailable. The 930, 918 and 869 counts come from tallying `OCTERR=VI` in the public files. Title V Form 4 gives separate occurrence counts in its newborn screening tables and identifies the corresponding birth year. The direction of the gap changes between 2020 and 2021. [2020 guide](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/natality/UserGuide2020.pdf#page=88) · [2021 guide](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/natality/UserGuide2021.pdf#page=88) · [2022 guide](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/natality/UserGuide2022.pdf#page=83)

| Birth year | USVI occurrences with residence `VI` | `US` | `XX` | `ZZ` |
| --- | ---: | ---: | ---: | ---: |
| 2020 | 874 | 2 | 2 | 52 |
| 2021 | 902 | 1 | 2 | 13 |
| 2022 | 865 | 1 | 2 | 1 |

The guides define `US` as residence in the 50 states or DC, `XX` as not applicable, and `ZZ` as not classifiable. The 930 federal occurrences in 2020 already include the 52 unclassifiable records. Resolving the 44-record difference with Title V Form 4 requires comparing the occurrence extracts directly. [Territory geography layout](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/natality/UserGuide2020.pdf#page=39)

Will can request the extract dates and inclusion rules behind the 2020–2022 occurrence totals from the registrar and NCHS, with a month-by-occurrence tabulation of classified, not-applicable and unclassifiable maternal residence. For the five incomplete pilot years, ask which occurrence and residence codes were received, which classifications were available before public recoding, and whether late or off-island records were included. Use the three later years as checks on the requested tabulation. Retain the verified 24 pilot months and leave the five missing years open. [Registrar request](2026-12-09_will_usvi_birth_registration_provenance.md) · [Region 2 steering decision](https://github.com/will-s-hart/rsv-seasonality/issues/50#issuecomment-7457106083)

## Source verification

A streaming Python read checked the birth year and month in all 69,953 records. A separate `unzip` and `awk` replay matched all 66 populated month, occurrence and residence cells involving the USVI. Poppler verified the residence values and unavailable occurrence entries in each user guide, the residence totals in the final reports, and the three Title V Form 4 birth-year labels and counts. The two 2020–2021 final reports and two Title V PDFs matched the checksums in the earlier UN Yearbook audit. [Prior source receipts](2026-12-09_will_usvi_un_birth_vintages.md)

Julia 1.11.2 package setup, all 265 Python fixtures, Git whitespace and relative links passed.

| Year | Territory ZIP SHA-256 | User guide SHA-256 |
| --- | --- | --- |
| 2020 | [Nat2020ps.zip](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Datasets/DVS/natality/Nat2020ps.zip) · `213bb7172e299a5b1a25fe20dc05fe78e939c952460a5362f71f9062e36e32df` | [UserGuide2020.pdf](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/natality/UserGuide2020.pdf#page=88) · `52494052020cb8e28a6794b9087b2848ce180e5c5240a9e0146ed157a0fda245` |
| 2021 | [Nat2021ps.zip](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Datasets/DVS/natality/Nat2021ps.zip) · `8d74a4cd077a612c461daba08d2f04210daa7401934623a7695a2b05fd20aab2` | [UserGuide2021.pdf](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/natality/UserGuide2021.pdf#page=88) · `eebabdc2ce679de0ccea1b69aa41786979b9e8b99491bb64281a6f2d3565158f` |
| 2022 | [Nat2022ps.zip](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Datasets/DVS/natality/Nat2022ps.zip) · `4daabaf384110826f97b14eda899ed0afb0a51580483b14e7ff8d0e191ca6f28` | [UserGuide2022.pdf](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/natality/UserGuide2022.pdf#page=83) · `fa92a64befb4fa404e24b8c56548a0687b0b65a64cb4812073408d43afa8dec6` |

| Year | Final NCHS report SHA-256 | Title V Form 4 report SHA-256 |
| --- | --- | --- |
| 2020 | [Final Table 6](https://www.cdc.gov/nchs/data/nvsr/nvsr70/nvsr70-17.pdf#page=21) · `9d0843e9da700ca4de03f1e889e019475fd31e006b761dadc95cc6a46ac4c322` | [Title V Form 4](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2022#page=155) · `7cafe6b119594d2dbeef4cd9384413cb0ee2da3590c22603b74ebd03d995e048` |
| 2021 | [Final Table 6](https://www.cdc.gov/nchs/data/nvsr/nvsr72/nvsr72-01.pdf#page=22) · `0718d7f68dc10429f1eb9d5ddee0e6bd5db077363d77e892b32d7171875d8d1a` | [Title V Form 4](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2023#page=138) · `23a3d0f3bfbbc1351b6b52f6339a551d280df64f7e8e8139febc78a91e23ea27` |
| 2022 | [Final Table 6](https://www.cdc.gov/nchs/data/nvsr/nvsr73/nvsr73-02.pdf#page=24) · `5574c74089b3ddedd4b1b56844a0477d24e8d678545fc7772e480a318f1ff997` | [Title V Form 4](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2024#page=140) · `0f608282aaf6344b75c0dec925f7b6fde2eccccbc833f9578fb2cc0554e86e5d` |

Run from a local directory containing the verified archives. The output columns are birth month as YYYYMM, occurrence territory, maternal-residence territory and births.

```bash
set -o pipefail
for year in 2020 2021 2022; do
  unzip -p "Nat${year}ps.zip" |
    LC_ALL=C awk -v year="$year" '
      {
        birth = substr($0, 9, 6)
        occurrence = substr($0, 24, 2)
        residence = substr($0, 89, 2)
      }
      substr(birth, 1, 4) != year || substr(birth, 5, 2) + 0 < 1 ||
        substr(birth, 5, 2) + 0 > 12 { exit 1 }
      occurrence == "VI" || residence == "VI" {
        count[birth "," occurrence "," residence]++
      }
      END { for (cell in count) print cell "," count[cell] }
    ' | LC_ALL=C sort > "vi-$year.csv" || exit 1
done
sha256sum vi-2020.csv vi-2021.csv vi-2022.csv
```

The 2020 output has 28 rows and SHA-256 `730ca1d48568e441754913b479891e70efc7f3c1debff390023c392cc7335aca`. The 2021 output has 21 rows and SHA-256 `fdeaa2fea9bc7da63f9f19d4f8d030063a704b979d95cb26caca5317a793553f`. The 2022 output has 17 rows and SHA-256 `a70f4d58d521b6b45f0dfdd30e043ddbda0dde3fb79e868da9114e3bb84d8dff`.
