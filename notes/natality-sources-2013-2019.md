# Aggregate natality sources, 2013–2019

The [source manifest](../data/natality-sources.toml) records the official releases, scope, SHA-256 pins and national controls for calendar-month live births. The department audit on 24 November 2026 verified 3,948 Japan prefecture-months and 4,284 US state/DC-months at the reconciliation levels below. The earlier Cloud proxy returned 403. These checks support natality input acquisition and reconciliation. Panel assembly, territory coverage and modelling decisions remain open.

## Japan

Volume 2 Table 2 has one file per birth year. The 2013–2017 files are titled `出生数，性・出生月・市部－郡部（全国）・都道府県（２１大都市再掲）別` (births by sex, birth month, nationwide city/county and prefecture, with 21 major cities reprinted). The 2018–2019 title is `出生数，市部－郡部－都道府県（特別区－指定都市再掲）・出生月・性別` (births by city/county, prefecture, birth month and sex, with special wards and designated cities reprinted). Each CP932 CSV has a published annual total and January–December counts in total/male/female triplets. There is no age dimension. The final main tables cover Japanese vital events in Japan. MHLW separately tabulates foreign nationals in Japan, Japanese nationals abroad, and prior-year events. The address used to classify births by prefecture is the child's. The wider resident-population denominator may include other nationalities. [MHLW final survey scope and symbols](https://www.mhlw.go.jp/toukei/saikin/hw/jinkou/kakutei19/dl/01_cho.pdf), [MHLW 2017 report Table 3-3-1, note 1](https://www.mhlw.go.jp/toukei/saikin/hw/jinkou/houkoku17/dl/03.pdf).

| Birth year | Monthly Table 2 catalogue | Counts-only annual Table 4-3 catalogue | Shared catalogue date |
| --- | --- | --- | --- |
| 2013 | [000027231494](https://www.e-stat.go.jp/stat-search/files?stat_infid=000027231494) | [000027231405](https://www.e-stat.go.jp/stat-search/files?stat_infid=000027231405) | 2021-04-20 |
| 2014 | [000031288423](https://www.e-stat.go.jp/stat-search/files?stat_infid=000031288423) | [000031288385](https://www.e-stat.go.jp/stat-search/files?stat_infid=000031288385) | 2021-04-20 |
| 2015 | [000032018395](https://www.e-stat.go.jp/stat-search/files?stat_infid=000032018395) | [000032018217](https://www.e-stat.go.jp/stat-search/files?stat_infid=000032018217) | 2021-03-31 |
| 2016 | [000032018686](https://www.e-stat.go.jp/stat-search/files?stat_infid=000032018686) | [000032018648](https://www.e-stat.go.jp/stat-search/files?stat_infid=000032018648) | 2021-03-31 |
| 2017 | [000032019031](https://www.e-stat.go.jp/stat-search/files?stat_infid=000032019031) | [000032018993](https://www.e-stat.go.jp/stat-search/files?stat_infid=000032018993) | 2021-03-31 |
| 2018 | [000031881344](https://www.e-stat.go.jp/stat-search/files?stat_infid=000031881344) | [000031881306](https://www.e-stat.go.jp/stat-search/files?stat_infid=000031881306) | 2019-11-28 |
| 2019 | [000031981544](https://www.e-stat.go.jp/stat-search/files?stat_infid=000031981544) | [000031981506](https://www.e-stat.go.jp/stat-search/files?stat_infid=000031981506) | 2020-09-17 |

The supplied download ID `000031981506` is the **2019 release of Volume 1 Table 4-3**, titled `都道府県別にみた年次別出生数` (annual birth counts by prefecture). It has selected historical annual columns through 2019, includes 2018, and omits 2013. The audit paired each monthly file with its own counts-only annual sibling using the same release year and catalogue date. Table 4-3 specifies the child's address from 1955 onward. Both tables carry the post-recalculation footnote for the 2013–2017 releases. The 2018 and 2019 annual files also describe the historical revision for earlier columns. The comparison uses the release-year column only. The April 2022 correction notice does not identify these main births tables. The 2019 MHLW summary Table 2-1 independently agrees with all seven revised national totals. [2019 counts-only Table 4-3 CSV](https://www.e-stat.go.jp/stat-search/file-download?fileKind=1&statInfId=000031981506), [official recalculation notice](https://www.e-stat.go.jp/stat-search/file-download?statInfId=000032075548&fileKind=2), [April 2022 correction notice](https://www.e-stat.go.jp/stat-search/file-download?statInfId=000032192895&fileKind=2), [MHLW Table 2-1](https://www.mhlw.go.jp/toukei/saikin/hw/jinkou/kakutei19/dl/04_h2-1.pdf).

In all seven Table 2 files, the note includes foreign residence in the national total. The published `外　国` row is the address-abroad component within the main table's universe. Table 4-3 uses `不詳` in a historical footnote about 1950. No baseline Table 2 or matched Table 4-3 current-year column has a separate unknown-residence row. The seven vintage contracts declare abroad present and unknown absent. Both-sex, male and female counts independently reconcile across each month's 47 prefectures plus abroad and across the published annual totals. The two nationwide urban/rural counts also sum to the prefecture subtotal at each period and sex. The code excludes those overlapping rows and the 21 city/ward reprints from the normalized panel. [Combined e-Stat Table 2 notes](https://www.e-stat.go.jp/dbview?sid=0003411628), [prefecture codes](https://www.e-stat.go.jp/regional-statistics/ssdsview/prefectures).

All 329 prefecture-year both-sex totals matched the sum of twelve months, the published Table 2 annual totals and the matched independent Table 4-3 cells. The national and abroad annual totals also matched in all seven years. The independently checked 2018 national, abroad and 47-prefecture totals are 918,400, 39 and 918,361. The 2019 totals are 865,239, 27 and 865,212. The normalized audit has 4,459 period/geography rows across prefectures, national and abroad, each with three sex measures. All 31 observed ASCII `-` markers were in the abroad row. They represent the official `－` zero-count symbol. Selected baseline cells had zero missing or unavailable values. The legend's `…` means unknown or inappropriate to publish and `・` means inapplicable. The parser rejects those markers in selected cells. The comparison validates month coverage and arithmetic and independently checks counts at annual granularity. [MHLW legend, section 2](https://www.mhlw.go.jp/toukei/saikin/hw/jinkou/kakutei19/dl/01_cho.pdf).

## United States and territories

The standard CDC WONDER Natality 2007–2024 request form (D66) returned two aggregate TSV results on 24 November 2026. Select 2013–2019, all locations and characteristics, and births only. Group the state/DC request by State, Year, Month and the national request by Year, Month. Turn on Show Totals and leave Show Zero Values and Show Suppressed Values off. The state and national queries provide their own annual subtotals. By-residence tabulations cover live births occurring in the 50 states and DC to residents of those jurisdictions and assign state by the mother's legal residence. Each count represents liveborn infants across all characteristics. The audit retained and checksummed the native TSV bodies with their query notes using the eLinks Save as command. The normalized rows match those from the earlier Lynx source-view captures. [WONDER collection](https://wonder.cdc.gov/natality.html), [request form](https://wonder.cdc.gov/natality-current.html), [documentation and residence definition](https://wonder.cdc.gov/wonder/help/natality.html), [data-use terms](https://wonder.cdc.gov/datause.html).

Use the first count column of the NCHS final report by place of residence, labelled All races (2013–2015) or All races and origins (2016–2019). For the independent monthly controls use the observed Number column of Internet Table I-2. The table also reports rates and seasonal adjustments. The source manifest pins the PDFs and their URLs. Stacks serves DS2 for 2013, 2014 and 2019. The expected Stacks DS2 paths for 2015–2018 returned HTTP 404, and the supplements linked from the final reports were available directly from NCHS.

| Birth year | Final DS1 report | Residence table and PDF pages | Internet Table I-2 supplement | PDF page |
| --- | --- | --- | --- | --- |
| 2013 | [221896](https://stacks.cdc.gov/view/cdc/221896/cdc_221896_DS1.pdf) | 10, 35 | [Stacks DS2](https://stacks.cdc.gov/view/cdc/221896/cdc_221896_DS2.pdf) | 4 |
| 2014 | [221898](https://stacks.cdc.gov/view/cdc/221898/cdc_221898_DS1.pdf) | 10, 35 | [Stacks DS2](https://stacks.cdc.gov/view/cdc/221898/cdc_221898_DS2.pdf) | 4 |
| 2015 | [222008](https://stacks.cdc.gov/view/cdc/222008/cdc_222008_DS1.pdf) | 10, 38–39 | [NCHS supplement](https://www.cdc.gov/nchs/data/nvsr/nvsr66/nvsr66_01_tables.pdf) | 4 |
| 2016 | [231864](https://stacks.cdc.gov/view/cdc/231864/cdc_231864_DS1.pdf) | 6, 25–26 | [NCHS supplement](https://www.cdc.gov/nchs/data/nvsr/nvsr67/nvsr67_01_tables.pdf) | 5 |
| 2017 | [231869](https://stacks.cdc.gov/view/cdc/231869/cdc_231869_DS1.pdf) | 6, 20–21 | [NCHS supplement](https://www.cdc.gov/nchs/data/nvsr/nvsr67/nvsr67_08_tables-508.pdf) | 3 |
| 2018 | [231883](https://stacks.cdc.gov/view/cdc/231883/cdc_231883_DS1.pdf) | 6, 20–21 | [NCHS supplement](https://www.cdc.gov/nchs/data/nvsr/nvsr68/nvsr68_13_tables-508.pdf) | 4 |
| 2019 | [231899](https://stacks.cdc.gov/view/cdc/231899/cdc_231899_DS1.pdf) | 6, 21–22 | [Stacks DS2](https://stacks.cdc.gov/view/cdc/231899/cdc_231899_DS2.pdf) | 3 |

All 357 coordinator state/DC-year controls and all 84 coordinator national month controls matched a separate extraction from the primary reports. The seven annual sums from each set of controls matched the published national totals. The audit separately reconciled the 4,284 WONDER state/DC-months to WONDER's 357 state/DC-year subtotals and those subtotals to the report controls. State/DC monthly sums matched the separate WONDER national month result, which in turn matched all 84 NCHS months. Each national series also matched its seven published annual counts. There were no absent, suppressed or unavailable cells in the selected grid. This is coverage and arithmetic reconciliation of the state/DC months and independent validation at the state/DC-year and national-month levels.

The final reports list territory rows separately from the United States total. Puerto Rico, Guam and Northern Marianas have annual counts in all seven reviewed residence tables. U.S. Virgin Islands counts appear in 2015–2016, with unavailable rows in 2013–2014 and 2017–2019. American Samoa counts appear in 2013–2017, with unavailable rows in 2018–2019. Keep those records separate from the state/DC checks. WONDER's Region 2 includes New York and New Jersey. HHS Region 2 also includes Puerto Rico and the U.S. Virgin Islands. The [territorial natality replay](territorial-natality-2013-2019.md) checks which maternal-residence months are covered. [WONDER geography](https://wonder.cdc.gov/wonder/help/natality.html), [HHS Region 2](https://www.hhs.gov/about/agencies/iea/regional-offices/region-2/index.html).

### Territorial natality file inventory

On 2 December 2026, the NCHS birth-data catalogue listed seven separate U.S. territories natality ZIPs for 2013–2019. The annual guides document birth year and month plus maternal residence territory, including `PR` and `VI`. The separate occurrence field identifies where a birth occurred. Use maternal residence across the reporting-territory records to derive months. The files cover births registered in the reporting territories. [NCHS birth-data catalogue](https://www.cdc.gov/nchs/data_access/VitalStatsOnline.htm) · [Scope and residence definitions](https://wonder.cdc.gov/controller/pdf/NatalityPublicUseUserGuide2019-508.pdf#page=50).

| Birth year | Official territory archive | Layout guide |
| --- | --- | --- |
| 2013 | [Nat2013ps.zip](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Datasets/DVS/natality/Nat2013ps.zip) | [2013](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/natality/UserGuide2013.pdf) |
| 2014 | [Nat2014ps.zip](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Datasets/DVS/natality/Nat2014ps.zip) | [2014](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/natality/UserGuide2014.pdf) |
| 2015 | [Nat2015ps.zip](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Datasets/DVS/natality/Nat2015ps.zip) | [2015](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/natality/UserGuide2015.pdf) |
| 2016 | [Nat2016ps.zip](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Datasets/DVS/natality/Nat2016ps.zip) | [2016](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/natality/UserGuide2016.pdf) |
| 2017 | [Nat2017ps.zip](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Datasets/DVS/natality/Nat2017ps.zip) | [2017](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/natality/UserGuide2017.pdf) |
| 2018 | [Nat2018ps.zip](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Datasets/DVS/natality/Nat2018ps.zip) | [2018](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/natality/UserGuide2018-508.pdf) |
| 2019 | [Nat2019ps.zip](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Datasets/DVS/natality/Nat2019ps.zip) | [2019](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/natality/UserGuide2019-508.pdf) |

| Layout | Birth year (`DOB_YY`) | Birth month (`DOB_MM`) | Maternal residence (`MRTERR`) | Occurrence territory |
| --- | --- | --- | --- | --- |
| 2013 | 15–18 | 19–20 | 109–110 | 30–31 (`OTERR`) |
| 2014–2019 | 9–12 | 13–14 | 89–90 | 24–25 (`OCTERR`) |

Positions are inclusive and one-based. The 2013 guide carries `2012` in the birth-year field example, so verify the record year against the archive year. The 2014–2019 geography positions are in the separate territories layout. [2013 layout](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/natality/UserGuide2013.pdf#page=10) · [2019 territories layout](https://wonder.cdc.gov/controller/pdf/NatalityPublicUseUserGuide2019-508.pdf#page=40).

The U.S. Virgin Islands annual residence rows show 1,325 births in 2015 and 1,187 in 2016. Table A in both corresponding layout guides marks the Virgin Islands residence total unavailable, while other residence tables in the guides include those counts. The 2019 guide explicitly says the U.S. Virgin Islands did not report. Inspect the ZIP members and their records before deciding which months are covered. Missing territory data stay missing. [2015 final report](https://stacks.cdc.gov/view/cdc/222008/cdc_222008_DS1.pdf#page=39) · [2016 final report](https://stacks.cdc.gov/view/cdc/231864/cdc_231864_DS1.pdf#page=26) · [2015 guide Table A](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/natality/UserGuide2015.pdf#page=40) · [2016 guide Table A](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/natality/UserGuide2016.pdf#page=89) · [2019 guide](https://wonder.cdc.gov/controller/pdf/NatalityPublicUseUserGuide2019-508.pdf).

The Puerto Rico Department of Health's local report gives monthly counts by occurrence and separate maternal-residence tables. Its monthly tables sum to 24,395, 21,486 and 20,436 births in 2017, 2018 and 2019. The NCHS annual maternal-residence totals are 24,310, 21,424 and 20,353. The sources provide no month-by-residence reconciliation for these differences. A Virgin Islands needs assessment reproduces monthly Vital Records counts for St. Thomas–St. John in 2015–2018. It covers one district and lacks a maternal-residence definition. [Puerto Rico report Tables 12 and 13](https://estadisticas.pr/files/Inventario/publicaciones/Informe%20de%20Estadisticas%20Vitales_Nacimientos%202017-2020.pdf) · [Virgin Islands assessment Table 2.5](https://cfvi.net/files/galleries/CFVI-CERC-Community-Needs-Assessment-E-Report_February-2019_Bookmarked.pdf#page=84).

The initial archive test returned a proxy CONNECT 403. The subsequent [territorial natality replay](territorial-natality-2013-2019.md) recovered all seven archives, matched annual controls and recorded the remaining U.S. Virgin Islands gaps.

## Stage and validate locally

Use an ignored local data directory or an equivalent private directory outside the checkout. Preserve original bytes where available, plus an acquisition receipt with the official URLs, source version, retrieval time in UTC, filename, byte size, SHA-256, scope and reuse terms. The audit's original e-Stat CSVs, NCHS PDFs and two dated WONDER TSVs are pinned in the manifest. A new WONDER export can have a different SHA-256 because the provider includes the query timestamp. The earlier browser captures and independent transcriptions have local receipt hashes. [e-Stat reuse terms](https://www.e-stat.go.jp/en/terms-of-use), [NCHS report rights](https://stacks.cdc.gov/view/cdc/231899), [WONDER data-use terms](https://wonder.cdc.gov/datause.html).

- For Japan, download file kind `1` using the manifest IDs. Name the original CSVs `jp-table2-YEAR.csv` and `jp-table43-YEAR.csv`. The staging command checks the pinned bytes, compares the two official tables and writes the UTF-8 normalized extract and vintage-specific residence contract into a new output directory.
- For the US, save the two original grouped TSVs with their query notes and totals. With eLinks, use File > Save as on the result. Name the files `us-wonder-state.tsv` and `us-wonder-national.tsv`. Compare the digests with your acquisition receipt and record the query date.
- For US annual controls, transcribe directly from the published residence tables into `year,location_id,births,report_url,residence_table`, using two-digit Census FIPS, the exact manifest URLs and the listed table numbers. For national monthly controls use `year,month,births,report_url`, `01`–`12`, and the manifest supplement URLs. Keep these inputs independent of WONDER.
- Write normalized UTF-8 extracts with `year,month,location_id,births,male,female` for Japan and `year,month,location_id,births` for the US. Use four-digit years and `annual` for a published annual count. The validators reconcile on location and period keys and require complete grids.

```sh
mkdir -p data/processed/natality
python3 -B scripts/stage_japan_natality.py data/raw/natality data/processed/natality/japan-release
python3 -B scripts/check_natality.py japan data/processed/natality/japan-release/japan.csv \
  --japan-residence-contract data/processed/natality/japan-release/japan-residence-contract.csv \
  --confirm-japan-control-scope
python3 -B scripts/stage_us_natality.py \
  data/raw/natality/us-wonder-state.tsv \
  data/raw/natality/us-wonder-national.tsv data/processed/natality/us.csv
python3 -B scripts/check_natality.py us data/processed/natality/us.csv \
  --us-annual-controls data/processed/natality/us-annual-controls.csv \
  --us-national-month-controls data/processed/natality/us-national-month-controls.csv
python3 -B -m unittest discover -s scripts -p 'test_*.py'
julia --startup-file=no --project=. scripts/check_setup.jl
```

The Python fixtures use synthetic counts for parser and validation failure cases, including reallocations that preserve annual or national totals. The Julia command checks package loading. Keep provider files, session-free exports, transcriptions, processed CSVs and run logs outside Git.
