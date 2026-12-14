# Virgin Islands birth counts in PAHO’s Core Indicators

11 December 2026 · Starting GitHub main `c6304711040b085e4be7f61e3e074da1637cebb3` · [Geography issue #50](https://github.com/will-s-hart/rsv-seasonality/issues/50)

The Pan American Health Organization (PAHO) civil-registration indicator has two U.S. Virgin Islands rows in 2013–2019. They cite the same NCHS final reports that give 1,325 maternal-residence births in 2015 and 1,187 in 2016. The separate PAHO estimated-birth indicator carries seven annual values from the UN’s World Population Prospects 2024. This catalogue supplies two more paths to the audited federal controls and leaves five baseline years without observed residence totals. [PAHO data catalogue](https://opendata.paho.org/en/core-indicators/download-dataset) · [Territorial natality replay](../notes/audits/territorial-natality-2013-2019.md)

| Birth year | PAHO 185 civil-registration live births | PAHO 97 and UN WPP 2024 estimates, in births | PAHO 190 under-registration percentage |
| --- | ---: | ---: | ---: |
| 2013 | — | 1,414 | — |
| 2014 | — | 1,378 | — |
| 2015 | 1,325 | 1,345 | 1.486989% |
| 2016 | 1,187 | 1,286 | 7.698289% |
| 2017 | — | 1,224 | — |
| 2018 | — | 1,158 | — |
| 2019 | — | 1,086 | — |

The export identifies `VIR`, uses annual `period_id`, and labels indicator 185 `Number of live births`. Its row metadata gives `Civil registration`, `National Statistics Institute / National Statistics Office`, and `Civil registry`. The two `source_url` values lead to the NCHS maternal-residence tables published on 5 January 2017 and 31 January 2018. The preceding PAHO row for 2012 similarly cites the 30 December 2013 NCHS report and reproduces its 1,415 residence births. The export also has one Virgin Islands `Number of births` row (indicator 153), dated 2021. [NCHS 2012 Table 10](https://www.cdc.gov/nchs/data/nvsr/nvsr62/nvsr62_09.pdf#page=36) · [NCHS 2015 Table 10](https://www.cdc.gov/nchs/data/nvsr/nvsr66/nvsr66_01.pdf#page=39) · [NCHS 2016 Table 6](https://www.cdc.gov/nchs/data/nvsr/nvsr67/nvsr67_01.pdf#page=26)

PAHO labels indicator 97 `Births (thousands)` and describes it as corrected or predicted. The seven export values equal the primary WPP 2024 `Births` cells for `VIR` after conversion from thousands. Indicator 190 cites PAHO’s 2026 calculation. For 2015, `100 × (1,345 − 1,325) / 1,345` reproduces 1.48698884758365%. For 2016, `100 × (1,286 − 1,187) / 1,286` reproduces 7.69828926905133%. These are gaps relative to a modeled annual denominator. The subtraction yields 20 and 99 births, respectively, with no case-level evidence of delayed or missing registrations. [PAHO technical specifications](https://opendata.paho.org/en/core-indicators/technical-specifications) · [UN World Population Prospects 2024](https://population.un.org/wpp/)

The 2018 WPP estimate of 1,158 is a different series from the provisional 1,197 in the UN Demographic Yearbook and the 976 births by occurrence in Title V. Keep all three source definitions when requesting the original records. Will can ask for the 2013, 2014 and 2017–2019 monthly maternal-residence births, cross-tabulated by occurrence geography and with coverage of births outside the territory. [UN monthly source audit](2026-12-09_will_usvi_un_monthly_source.md) · [Title V occurrence controls](2026-12-08_will_usvi_occurrence_controls.md)

## Source verification

The PAHO catalogue labels the download October 20th, 2026. The archive filename and member use `20261023`, and the HTTP `Last-Modified` timestamp is 23 October 2026 at 19:58:23 UTC. Two downloads on 11 December 2026 agreed byte for byte. Python’s CSV parser and a separate `unzip` and `awk` extraction agreed on all eleven Virgin Islands baseline rows in indicators 97, 185 and 190 and the absence of indicator 153. A fresh read of the WPP release also reproduced all seven estimates. Decimal arithmetic matched both published percentages within `1e-13` percentage points. Poppler and PyMuPDF agreed on the three cited NCHS control rows. Raw source files stayed outside Git.

| Public source | SHA-256 |
| --- | --- |
| [PAHO 2026 Core Indicators ZIP](https://opendata.paho.org/sites/default/files/data/2026-10/paho-core-indicators-2026-20261023.zip) | `30ef2dd61bb8bf93c0d2d6a73d02e9ae90268c69e7303667fe501f1e5ca3934a` |
| [UN WPP 2024 demographic indicators, CSV gzip](https://population.un.org/wpp/assets/Excel%20Files/1_Indicator%20%28Standard%29/CSV_FILES/WPP2024_Demographic_Indicators_Medium.csv.gz) | `286ac36bb1415e2e1ade03acfef0a29f0e4c087e2f78e38c48f50c5df89082bc` |
| [NCHS final births for 2012](https://www.cdc.gov/nchs/data/nvsr/nvsr62/nvsr62_09.pdf) | `835a6a41392389b7cf6d49b751b2907285a31efa4b56f1d12f4549fe2b23b923` |
| [NCHS final births for 2015](https://www.cdc.gov/nchs/data/nvsr/nvsr66/nvsr66_01.pdf) | `b5e65fe9a1b718f97f458f81ad2d69bf38265cc90ee6ce19ccffd44cc14257b0` |
| [NCHS final births for 2016](https://www.cdc.gov/nchs/data/nvsr/nvsr67/nvsr67_01.pdf) | `9b512cdc8ac4b89b155d6e09d7c6e653b381b93a30422c41ab642bf0b238e782` |

Save the linked PAHO and UN files as `paho-core.zip` and `un-wpp.csv.gz` in an ignored data directory. From that directory the following commands return the PAHO indicator code, year and value, and the WPP year and value in thousands.

```sh
unzip -p paho-core.zip PAHO-Core-Indicators-2026-20261023.csv |
    LC_ALL=C awk -F, '$1 == "VIR" && $4 >= 2013 && $4 <= 2019 &&
        ($2 == 97 || $2 == 153 || $2 == 185 || $2 == 190) {print $2, $4, $6}' |
    LC_ALL=C sort -k1,1n -k2,2n
gzip -cd un-wpp.csv.gz |
    LC_ALL=C awk -F, '$4 == "VIR" && $13 >= 2013 && $13 <= 2019 {print $13, $26}'
```
