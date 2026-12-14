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

## Linked birth denominator coverage

The NCHS period linked birth–infant death denominator files cover Puerto Rico and Guam occurrences in all seven baseline periods. Their 2015 and 2016 files give 11 and nine Puerto Rico occurrences to Virgin Islands mothers. Those month counts match the standalone natality archives. Standalone natality also records 1,314 and 1,178 births in the Virgin Islands to resident mothers in those years. Both sources agree on the Puerto Rico maternal-residence totals for all 84 months.

The linked 2017 denominator carries 17 Puerto Rico occurrences to Virgin Islands mothers and the standalone release carries nine. The difference is spread across seven months, and accounts for the entire eight-birth difference in Puerto Rico occurrences. Ask NCHS for the natality file vintage and the inclusion or revision rules used for the linked denominator. The territorial registrar’s original annual and monthly residence counts still gate the five uncovered years. [Linked denominator receipts and replay](../Reports/2026-12-10_will_usvi_linked_birth_denominators.md)

The [2017 occurrence-geography replay](../Reports/2026-12-10_will_usvi_2017_linked_occurrence_geography.md) compares the files at their shared San Juan versus other Puerto Rico occurrence resolution. All 49 populated cells for other residence codes agree. The linked count for Virgin Islands maternal residence is four higher in San Juan and four higher elsewhere. Seven of the eight counts fall before September. Will can ask NCHS for the source vintage and publication rules for the two common occurrence groups. The documented user-created 2017 cohort reuses the period denominator.

The [PAHO Core Indicators audit](../Reports/2026-12-11_will_usvi_paho_birth_indicator_provenance.md) traced the 2015 and 2016 civil-registration figures to the same NCHS maternal-residence reports. All seven PAHO estimates match the UN World Population Prospects 2024 series. The two published PAHO under-registration percentages reproduce from the relative gaps between the observed and modeled annual totals. The five missing residence years still require the original registrar counts.

The [newborn hearing-screening audit](../Reports/2026-12-11_will_region2_newborn_screening_controls.md) finds no Virgin Islands row in the 2013–2019 CDC screening tables. Puerto Rico’s 2019 screening program gives 18,745 births, compared with 20,431 in the survey’s vital-records column and 20,408 in the pinned NCHS occurrence file. The local Virgin Islands Title V report gives 1,029 at-least-one screens and 1,071 before-discharge screens in 2014, with both denominators printed as 1,294. Will can ask the relevant screening programs and registrars for the original extracts, coverage and screening timing before using these figures as occurrence controls. The missing maternal-residence months and historical RSV surveillance footprint remain open.

## Virgin Islands occurrence sources

The Virgin Islands Title V annual reports explicitly label Form 4 counts as births by occurrence. They give 1,294 for 2014, 1,309 for 2015, 1,167 for 2016, 975 for 2017, 976 for 2018 and 1,114 for 2019. The 2018 child health narrative also reports 568 for St. Thomas–St. John and 408 for St. Croix. The 2017 narrative describes births outside the territory and relocations after hurricanes Irma and Maria. Maternal residence and out-of-territory registration still require a separate tabulation. [Source receipts and comparison](../Reports/2026-12-08_will_usvi_occurrence_controls.md)

The [local health assessment check](../Reports/2026-12-14_will_usvi_birth_occurrence_and_transfers.md) confirms that the 976 babies in 2018 were delivered in Virgin Islands facilities, including 15 infants subsequently transferred outside the territory. The assessment also identifies missing 2013 and 2014 birth and fetal death data. Will can ask for the source extract behind the 2013 Title V figure and request separate counts for maternal residence, place of delivery, pre-delivery referral and postnatal transfer.

The UN Demographic Yearbook reports a provisional 1,197 for 2018 and credits NCHS. The UNdata monthly table assigns source year 2020 to the provisional rows labeled 2018. All twelve counts and the 1,197 total exactly match the pinned NCHS 2016 archive’s U.S. Virgin Islands place-of-occurrence counts. The reason for the UN birth-year label remains open. Preserve the maternal-residence gap for 2018 while asking UNSD and NCHS for the original submission and table. [UN 2019 Table 9 and footnote 22](https://unstats.un.org/unsd/demographic-social/products/dyb/documents/dyb2019/table09.pdf#page=3) · [Monthly source replay](../Reports/2026-12-09_will_usvi_un_monthly_source.md)

The provisional UN figure appears under 2018 in four Yearbook editions, 2019–2022. Both federal 2018 releases explicitly mark Virgin Islands data unavailable. The Yearbook’s 2015, 2016, 2020 and 2021 counts reproduce the corresponding NCHS maternal-residence totals, with distinct local occurrence totals in all four years. The comparison narrows the source request to the original NCHS or UN submission for 2018 and keeps the five uncovered baseline years pending. [Yearbook and NCHS release check](../Reports/2026-12-09_will_usvi_un_birth_vintages.md)

The territorial Department of Health announced electronic registry implementation in June 2017 and described the transition from paper hospital submissions to real-time electronic birth registration in December 2023 and January 2024. The 2019 code calls for an annual report of births registered in the preceding calendar year and directs initial certification to the district of occurrence. Will can request the annual report tables and the registrar’s event-year, maternal-residence and occurrence cross-tab, with the legacy-to-electronic backfill and interstate exchange coverage identified separately. [Registration and reporting provenance](../Reports/2026-12-09_will_usvi_birth_registration_provenance.md)

The [national natality residence check](../Reports/2026-12-11_will_usvi_national_birth_residence_fields.md) reconciles the combined residence flag for births in the 50 states and DC with Table A in all five missing years. The state/DC files aggregate births to all mothers residing outside the 50 states and DC, including USVI residents, so those counts bound only that occurrence component. The restricted layout identifies infant birth year, month, occurrence jurisdiction and maternal residence `VI`. Will can request those aggregate counts and confirm per-year coverage and the overlap with the registrar's returns.

The [post-gap federal territory replay](../Reports/2026-12-11_will_usvi_residence_resumption_controls.md) verifies 36 months after occurrence records return in 2020. The three NCHS residence totals include 2, 1 and 3 Puerto Rico occurrences. The federal files record 930, 918 and 869 USVI occurrences, compared with 974, 906 and 870 in Title V Form 4. They include 52, 13 and 1 local occurrences with unclassifiable maternal residence. Will can request the underlying extract dates and residence coding, using these later years to check the tabulation sought for the five missing pilot years.

The [NAPHSIS vital-records exchange audit](../Reports/2026-12-12_will_territorial_vital_records_exchange.md) recovered the 2019 map, which lists Puerto Rico as using STEVE and the Virgin Islands in its No STEVE category. The July 2025 map retains both classifications. Will can ask NAPHSIS for dated jurisdiction and route coverage and ask the registrars for separate paper, electronic and backfilled receipts before comparing their residence totals with NCHS. The historical months and detailed routing remain open.

## Reproduce the monthly tabulation

Save the original ZIPs in an ignored local data directory. Decode the 2015 member with a PPMd-capable ZIP reader and preserve its bytes. The run used libarchive 3.7.4 because Python's `zipfile` and the runner's `unzip` lacked PPMd support. For example, libarchive's `bsdtar -xOf` can write that member to a local file. The script verifies both files' digests and the decoded member's byte length and CRC. It also confirms the archive members, layouts and annual controls before writing output. [Read-only replay script](../scripts/summarize_territorial_natality.py).

```sh
python3 -B scripts/summarize_territorial_natality.py data/raw/territorial-natality \
    --decoded-2015 data/raw/territorial-natality/Nat2015PublicPS.c20160517.r20160907.txt
```

The script writes 168 month-by-geography rows to stdout. FIPS 72 and 78 denote Puerto Rico and the U.S. Virgin Islands. The `verified_annual` coverage label means the twelve months match a published annual control. The 60 unavailable rows have blank births. Keep these extracts outside Git. The complete Puerto Rico series can support a scope sensitivity after the joint geography decision. A full HHS Region 2 baseline still needs the missing U.S. Virgin Islands births and a decision about the population series, surveillance catchment and regional weighting. [Analysis plan](analysis-plan.md#natality-source-audit).
