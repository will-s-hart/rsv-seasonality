# Monthly nationality coverage bounds for Japan’s pilot birth inputs

14 December 2026 · [Starting main `48da6bf0a7f4bd5be2e5deefc22c2ba8911f9b0e`](https://github.com/will-s-hart/rsv-seasonality/commit/48da6bf0a7f4bd5be2e5deefc22c2ba8911f9b0e) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The final MHLW foreign-birth appendix bounds the number of additional births compatible with the published margins for each of the 84 months from 2013 through 2019. The largest compatible increase relative to the matched main-table month is **153 / 2,285 (6.70%)** in Hokkaido in February 2019 and **133 / 1,150 (11.57%)** in Okinawa in February 2018. The appendix covers births to two foreign-national parents and nonmarital births to a foreign-national mother. The actual prefecture-month intersections remain unavailable in these tables. [Annual coverage audit](2026-12-10_will_japan_natality_nationality.md) · [Published source pins](../data/natality-sources.toml)

| Area | Months with a tighter ceiling than the annual area count | Greatest compatible addition by count | Greatest compatible addition relative to the same month’s main count |
| --- | ---: | --- | --- |
| Hokkaido | 8 / 84 | 153 in all 12 months of 2019 | February 2019, 153 / 2,285 (6.70%) |
| Okinawa | 58 / 84 | September 2018, 145 | February 2018, 133 / 1,150 (11.57%) |
| Both prefectures | 70 / 84 | 281 in ten months of 2019 | February 2019, 277 / 3,392 (8.17%) |

The lower bound is zero for every separate month and area. This means any one month can have zero appendix births while the others absorb that area’s known annual count. For example, all twelve 2018 Okinawa upper bounds are below its annual count of 155 and range from 125 in June to 145 in September. Adding the two prefectures’ separate ceilings overstates the joint ceiling in 68 months. In February 2019 the separate ceilings sum to 281 while the joint ceiling is 277. The same national maternal-nationality counts constrain both prefectures. [December 2012 opening bounds](2026-12-11_will_japan_opening_birth_coverage.md)

## Calculation and checks

Appendix Table 2 gives national birth months and Table 4 gives annual prefecture counts. The 47 prefectures and the separate foreign-address row sum to the national figures by maternal nationality. The city reprints overlap the prefectures. Take any one maternal-nationality group and let `R` be the area’s annual total, `N` the national annual total and `M` the national total for the month. The lower bound is `max(0, R - (N - M))` and the upper bound is `min(R, M)`. At either endpoint the remaining counts can be allocated to the other months and the other areas to meet all row and column totals. Summing across the nine disjoint nationality groups gives the area bounds. For the joint bound use the two prefectures’ annual sum within each group before applying the cap. Each result bounds one month at a time. The annual counts also constrain a multi-month allocation. [Official appendix definition](https://www.mhlw.go.jp/toukei/saikin/hw/jinkou/kakutei19/dl/12_betu.pdf) · [Main input scope](../data/pilots/demography/README.md)

All 14 e-Stat CSVs matched their existing SHA-256 pins. The command reconciles the monthly and annual counts and checks the committed demography digests. A separate iconv read and 504 transportation linear programs reproduced both endpoints for all 252 area-month combinations. Each program used nonnegative counts over two prefectures and the remaining national area, the 12 months and the nine maternal-nationality groups. Every optimum had an integer allocation that met all margins exactly. The independent calculation also matched the 168 input prefecture-month denominators and their 84 paired sums. The unflagged annual command reproduced its earlier output byte for byte. An altered archive file failed the digest check before emitting any output. [Prior annual command](2026-12-10_will_japan_natality_nationality.md)

Download the `month` and `prefecture` CSVs for 2013–2019 by their numeric e-Stat IDs under `japan.foreign_births.years` in the [manifest](../data/natality-sources.toml). Save them as `IDENTIFIER.csv` and run from the repository root.

```sh
python3 -B scripts/check_japan_foreign_births.py "$FOREIGN_BIRTH_SOURCE_DIR" --monthly-bounds
```

The output SHA-256 is `8024004d13c0b116d45ddce6254590b7210728288369c85b33d037ad9d8aa0fe`. The existing staged input uses the final main series. Will can request the final appendix cross-tab by birth month, child’s prefecture of address and maternal nationality for both prefectures, with the treatment of foreign addresses and late registrations stated separately. The exact monthly amendment needs those counts. [Natality source notes](../notes/audits/natality-sources-2013-2019.md#foreign-births-registered-in-japan) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)
