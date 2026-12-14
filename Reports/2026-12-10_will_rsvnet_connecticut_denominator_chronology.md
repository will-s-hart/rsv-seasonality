# Connecticut RSV-NET denominator sources and publication dates

10 December 2026 · Starting main `cfe61ce190e65cdb6e74227ea90d04f04f583b02` · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

CDC’s 2022 RSV-NET methods name NCHS bridged-race estimates as the source for hospitalization rate denominators. NCHS’s contemporaneous release page identifies Vintage 2020, issued September 22, 2021, as the final postcensal vintage. The methods table says the 2018–19 surveillance population included children and adults in all participating states and tells readers to account for changes in surveillance areas and age groups over time. Connecticut’s effective roster, July reference year, and population counts by age remain open. [CDC methods, October 2022](https://web.archive.org/web/20221026190452id_/https://www.cdc.gov/rsv/research/rsv-net/overview-methods.html) · [NCHS release page, October 2022](https://web.archive.org/web/20221029180224id_/https://www.cdc.gov/nchs/nvss/bridged_race.htm)

The archived map payload has an October 25, 2022 original modification time. Its November 3 capture already records two Connecticut areas and 24% of state population. The Census Bureau first released its Vintage 2022 county estimates on March 30, 2023, 147 days after that capture. Its release notes describe the transition to nine planning regions and the minor civil division crosswalk used to produce demographic characteristics. The 23.54% pair in the earlier population check uses the later Census release. That match leaves the source of the map percentage and its two area identifiers unresolved. [November 2022 map capture](https://web.archive.org/web/20221103012416id_/https://www.cdc.gov/rsv/research/rsv-net-surveillance.json) · [Census release date](https://www.census.gov/newsroom/press-releases/2023/population-estimates-counties.html) · [Census release notes, p. 4](https://www2.census.gov/programs-surveys/popest/technical-documentation/methodology/2020-2022/2022-est-relnotes.pdf#page=4) · [Earlier population check](2026-12-10_will_rsvnet_archived_catchment_maps.md)

Yale’s December 2023 project page describes surveillance among residents of southern Connecticut. The archived page gives the program scope in those terms and links the CDC methods. To reconcile the 2018–19 weekly series, Will can request the age-specific county or town identifiers, effective weeks, July population year and counts. For the map, ask for the two area identifiers and the source, reference date and population universe behind its displayed share. Use the Connecticut site label and the 29 prespecified complete weeks for the descriptive timing comparison after the joint freeze. [Yale EIP, December 2023](https://web.archive.org/web/20231201125627id_/https://ysph.yale.edu/emerging-infections-program/projects/resp-net/rsv-net/) · [Common winter protocol](../notes/audits/rsvnet-common-winter-protocol.md)

## Source verification

The replay checked methods text, capture and publication dates, and the map’s Connecticut metadata row. The public Census CSV returned a March 30, 2023 last-modified date, corroborating the dated press release. The evidence used publication and geography metadata. The weekly hospitalization rate series remain reserved for the frozen comparison. [Census Vintage 2022 county CSV](https://www2.census.gov/programs-surveys/popest/datasets/2020-2022/counties/totals/co-est2022-alldata.csv)

| Captured source | SHA-256 |
| --- | --- |
| CDC methods HTML · October 26, 2022 capture | `573fdfb9c9afbecf462ea20414d5d87e9ed84d5f17dee61f845bb5c37a37405b` |
| NCHS release HTML · October 29, 2022 capture | `7705e5e1303f2742c0fd39e46a328a7b8d7e84d18955792d8132b368dd513032` |
| CDC map JSON · November 3, 2022 capture · decompressed | `3a91b45eff0c73e79dbfd13bb98428a96982b5619d81ac0e75977d7c941c9d49` |
| Census county release HTML · March 30, 2023 publication | `93a0c640cbf49a8427fa93f3e6d82aeb9bb5fff986faaa36af590bff7752a916` |
| Census Vintage 2022 release notes PDF · May 18, 2023 update | `695258109687351c216a0d3bd14a72284a7e27660c9114eb846af9c69a4963d8` |
| Yale EIP RSV-NET HTML · December 1, 2023 capture | `fde744c45a04801e2fcfab2f35c347410ce4644a00f6485b946e4e73f826dd5d` |
