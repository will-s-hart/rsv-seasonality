# Japan’s December 2012 birth counts and nationality coverage

11 December 2026 · Starting GitHub main `c6304711040b085e4be7f61e3e074da1637cebb3`

The final main tables verify 3,168 December 2012 births in Hokkaido and 1,438 in Okinawa. The separate foreign-birth appendix verifies 1,219 December births nationally and annual counts of 101 in Hokkaido and 95 in Okinawa. The published margins give sharp December bounds of 0–101 for Hokkaido, 0–81 for Okinawa and 0–176 for the two together. The bounds describe counts compatible with the tables. The actual prefecture-month counts remain open. [Opening input pins](../data/pilots/demography/opening-2012-sources.toml) · [2012 final appendix catalogue](https://www.e-stat.go.jp/stat-search/files?page=1&layout=datalist&cycle=7&year=20120&toukei=00450011&tstat=000001028897&tclass1=000001053058&tclass2=000001053061&tclass3=000001053071)

| Area | Main December births | Appendix annual births | Compatible appendix December births | Upper bound as share of main December births |
| --- | ---: | ---: | ---: | ---: |
| Hokkaido | 3,168 | 101 | 0–101 | 3.19% |
| Okinawa | 1,438 | 95 | 0–81 | 5.63% |
| Both prefectures | 4,606 | 196 | 0–176 | 3.82% |

The ministry includes births to two foreign-national parents and nonmarital births to a foreign-national mother in the appendix. Maternal nationality then groups the included births. Main Table 4.3 specifies the child's address from 1955 onward and identifies the maternal-address rule separately for 1950. Appendix Table 4 labels annual geography by prefecture, includes eight births in its separate foreign-address row, and reprints 21 cities or wards. The 47 prefectures plus the foreign-address row reproduce the national total of 13,484 and each maternal-nationality total. Appendix Table 2 lists national birth-month counts by sex and maternal nationality. [2012 survey overview](https://www.mhlw.go.jp/toukei/saikin/hw/jinkou/kakutei12/dl/01_tyo.pdf) · [MHLW nationality definition and annual controls](https://www.mhlw.go.jp/toukei/saikin/hw/jinkou/kakutei12/dl/12_betu.pdf) · [Main Table 4.3 note](https://www.e-stat.go.jp/stat-search/file-download?statInfId=000021996903&fileKind=1)

For each maternal-nationality group, let `R` be the selected area’s annual count, `N` the national annual count and `D` the national December count. At least `max(0, R - (N - D))` must fall in December because the other eleven months can accommodate at most `N - D`. At most `min(R, D)` can fall in December. After choosing either endpoint, the remaining births can be allocated to the other months and areas to satisfy the published margins. Summing the bounds across groups gives the table. For example, Okinawa’s annual U.S.-nationality-mother count is 33, and the national December count in that group caps the December Okinawa count at 19. For both prefectures together, the national caps reduce the upper bound by 19 births in that group and one in the UK group. [National month table](https://www.e-stat.go.jp/stat-search/file-download?statInfId=000021997190&fileKind=1) · [Prefecture-year table](https://www.e-stat.go.jp/stat-search/file-download?statInfId=000021997192&fileKind=1)

Dividing the upper bounds by 31 under the current uniform within-month allocation gives at most 3.26 extra births per day in Hokkaido and 2.61 in Okinawa, with a joint upper bound of 5.68. Use these only as demographic sensitivity limits. Will can request the final 2012 appendix cross-tab of birth month, child's prefecture of address and maternal nationality, including the separate foreign-address and prior-year-reporting treatment. The requested extract should confirm the address field and apply the appendix's parent-nationality and marital-status scope. Seek equivalent final monthly cells for 2013–2019 before extending the comparison. [Daily allocation](../notes/audits/daily-demography-committed-pilot.md#december-2012-opening-replay) · [2013–2019 coverage audit](2026-12-10_will_japan_natality_nationality.md) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Verification

The two e-Stat appendix files are listed as updated on 20 April 2021 and were retrieved on 11 December 2026 UTC. Their margins reconcile all 12 months for every nationality and sex check in Table 2. Two PDF readers matched the 30 annual total and sex cells in the separate MHLW summary, including 13,484 total, 7,009 male and 6,475 female births. All four main-source digests matched the opening manifest. Main Tables 2 and 4.3 matched all 47 prefecture annual counts. The prefectural archival tables matched the national Table 2 for all 78 annual and monthly sex cells in the two selected prefectures. A separate integer allocation reproduced both endpoints for each of the three geographies while enforcing every monthly nationality margin and the two prefectures’ annual nationality margins. The verification uses final retrospective tables.

| Source | SHA-256 |
| --- | --- |
| [Foreign-birth appendix Table 2](https://www.e-stat.go.jp/stat-search/file-download?statInfId=000021997190&fileKind=1) | `e9860fcd675ed42e07a226276ce1d0fc01d81addf506a0327d293ef4fdf374f2` |
| [Foreign-birth appendix Table 4](https://www.e-stat.go.jp/stat-search/file-download?statInfId=000021997192&fileKind=1) | `aef6d3ffc6921ff4fdaae69c98f06581c1aee93d6fcf9c2f4596e975888fb91a` |
| [Original MHLW annual appendix summary](https://www.mhlw.go.jp/toukei/saikin/hw/jinkou/kakutei12/dl/12_betu.pdf) | `09d84c2bb9b6d4bf79ee47d2c7983c193e46e8b88893d1b7f03e5f245fea9d05` |
| [Original MHLW release and reporting overview](https://www.mhlw.go.jp/toukei/saikin/hw/jinkou/kakutei12/dl/01_tyo.pdf) | `bb041d953466c945c005811efa09bf66ea36301a181a809f7969f9350c5cdda3` |

Save Tables 2 and 4 by numeric source ID under `RAW_DIR` and run from the repository root.

```sh
PYTHONPATH=scripts python3 -B - "$RAW_DIR" <<'PY'
import sys
from pathlib import Path

from check_japan_foreign_births import (
    MONTH_HEADER, PREFECTURE_HEADER, national_month_counts, numeric_cells,
    prefecture_year_counts, table_rows,
)

source_dir = Path(sys.argv[1])
month_source = {
    "stat_infid": "000021997190",
    "sha256": "e9860fcd675ed42e07a226276ce1d0fc01d81addf506a0327d293ef4fdf374f2",
}
prefecture_source = {
    "stat_infid": "000021997192",
    "sha256": "aef6d3ffc6921ff4fdaae69c98f06581c1aee93d6fcf9c2f4596e975888fb91a",
}
monthly = table_rows(source_dir, "2012", month_source, 2, MONTH_HEADER)
areas = prefecture_year_counts(
    table_rows(source_dir, "2012", prefecture_source, 4, PREFECTURE_HEADER), "2012"
)
national, annual = national_month_counts(monthly, "2012")
december = tuple(numeric_cells(row[-1:], "December")[0] for row in monthly[3::3])
assert areas["national"] == (national[0], *annual)
assert national[-1] == sum(december)

for codes in (("01",), ("47",), ("01", "47")):
    regional = tuple(map(sum, zip(*(areas[code][1:] for code in codes), strict=True)))
    margins = list(zip(regional, annual, december, strict=True))
    lower = sum(max(0, region - (national_year - national_december))
                for region, national_year, national_december in margins)
    upper = sum(min(region, national_december) for region, _, national_december in margins)
    print(",".join(codes), sum(regional), lower, upper)
PY
```
