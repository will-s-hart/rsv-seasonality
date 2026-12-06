# Maternal-residence births in the NCHS territory archives

2 December 2026. All seven official territory ZIPs downloaded successfully after the earlier proxy failure. Each had one fixed-width member. The declared birth-year and birth-month fields matched the archive year and valid calendar months on every record. Both the archive files and the PPMd-decoded 2015 member have SHA-256 pins. The 2015 member also matched the ZIP directory's byte count and CRC. [NCHS public-use catalogue](https://www.cdc.gov/nchs/data_access/VitalStatsOnline.htm) · [Source contract](../data/natality-sources.toml) · [Layouts and original inventory](natality-sources-2013-2019.md#territorial-natality-file-inventory).

The counts below sum the birth months by maternal residence field `MRTERR` across the reporting territory files. Puerto Rico has all 84 months. The U.S. Virgin Islands has all twelve months in 2015 and 2016. All nine corresponding annual sums agree with the separately retrieved final NCHS residence controls. All seven annual report PDFs matched their existing pins. [Annual report links and table numbers](../data/natality-sources.toml) · [2015 residence table](https://stacks.cdc.gov/view/cdc/222008/cdc_222008_DS1.pdf#page=39) · [2016 residence table](https://stacks.cdc.gov/view/cdc/231864/cdc_231864_DS1.pdf#page=26).

| Year | Puerto Rico maternal residence | U.S. Virgin Islands maternal residence in archive | U.S. Virgin Islands occurrence in archive | U.S. Virgin Islands annual control |
| --- | ---: | ---: | ---: | ---: |
| 2013 | 36,486 | 6 | 0 | Unavailable |
| 2014 | 34,434 | 6 | 0 | Unavailable |
| 2015 | 31,157 | 1,325 | 1,347 | 1,325 |
| 2016 | 28,257 | 1,187 | 1,197 | 1,187 |
| 2017 | 24,310 | 9 | 0 | Unavailable |
| 2018 | 21,424 | 2 | 0 | Unavailable |
| 2019 | 20,353 | 3 | 0 | Unavailable |

In the five uncovered years, all 26 U.S. Virgin Islands maternal-residence records are births that occurred in Puerto Rico. Retain those years as unavailable for a territory-wide monthly series. The 2015 and 2016 archive records support the final residence tables despite the guides' Table A entries. The archive describes births registered in the reporting territories. Its controls reconcile at the year level, without independent month-by-residence validation. [Source scope and guide comparison](natality-sources-2013-2019.md#territorial-natality-file-inventory).

## Reproduce the monthly tabulation

Save the original ZIPs in an ignored local data directory. Decode the 2015 member with a PPMd-capable ZIP reader and preserve its bytes. The run used libarchive 3.7.4 because Python's `zipfile` and the runner's `unzip` lacked PPMd support. For example, libarchive's `bsdtar -xOf` can write that member to a local file. The script verifies both files' digests and the decoded member's byte length and CRC. It also confirms the archive members, layouts and annual controls before writing output. [Read-only replay script](../scripts/summarize_territorial_natality.py).

```sh
python3 -B scripts/summarize_territorial_natality.py data/raw/territorial-natality \
    --decoded-2015 data/raw/territorial-natality/Nat2015PublicPS.c20160517.r20160907.txt
```

The script writes 168 month-by-geography rows to stdout. FIPS 72 and 78 denote Puerto Rico and the U.S. Virgin Islands. The `verified_annual` coverage label means the twelve months match a published annual control. The 60 unavailable rows have blank births. Keep these extracts outside Git. The complete Puerto Rico series can support a scope sensitivity after the joint geography decision. A full HHS Region 2 baseline still needs the missing U.S. Virgin Islands births and a decision about the population series, surveillance catchment and regional weighting. [Analysis plan](analysis-plan.md#natality-source-audit).
