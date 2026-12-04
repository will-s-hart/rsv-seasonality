# 2010 Japan census small-area inputs

Statistics Bureau of Japan's 2010 Population Census small-area Table 2 provides the published population counts for Hokkaido and Okinawa. The matching e-Stat boundary product is the 2010 town/aza Shapefile in JGD2000. The four original files retrieved on 4 December 2026 have [SHA-256 pins](../data/japan-2010-small-area-sources.csv). Each prefecture's Table 2 municipality totals and boundary population aggregates agree with the official census total. [Hokkaido Table 2](https://www.e-stat.go.jp/stat-search/files?stat_infid=000012671650) · [Okinawa Table 2](https://www.e-stat.go.jp/stat-search/files?stat_infid=000012671639) · [Boundary layout](https://www.e-stat.go.jp/help/data-definition-information/downloaddata/A002005212010.pdf)

| Prefecture | Residents | Table 2 rows | Boundary features | Explicit combined-area links | Published combined totals |
| --- | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | 5,506,419 | 25,480 | 22,628 | 1,334 | 983 |
| Okinawa | 1,392,818 | 1,462 | 1,432 | 11 | 11 |

Use the published Table 2 population totals with its disclosure markers and forward and reverse combined-area links. The GIS population products use a different disclosure treatment. All explicit Table 2 links in the two prefectures reconcile to the published lists of areas included in the combined totals. Fifty-seven of the Hokkaido destination keys have geometry under their children. A further 33 withheld Hokkaido parent rows have child geometry and no direct boundary or explicit combined-area link. The replay outputs aggregate counts so the published disclosure groups remain intact. [Provider notes on disclosure](https://www.e-stat.go.jp/help/data-definition-information/about-recorded-data) · [Boundary link codes](https://www.e-stat.go.jp/help/data-definition-information/downloaddata/00200521K.pdf)

There are several polygon pieces for 166 Hokkaido keys and 73 Okinawa keys. Torkel can verify the geometry for each published combined area, document the handling of the Hokkaido parent and child rows, and require an exact prefecture population reconciliation after cell allocation. Will can check the resulting geographic support and date coverage. The source audit verifies keys and totals. Building the boundary union and checking land-area intersections and inhabited islands are separate tasks. [Issue #22](https://github.com/will-s-hart/rsv-seasonality/issues/22)

Save the four files under their manifest filenames in an ignored local directory. Python 3.11 or later and PyShp 2.3.1 can replay the byte, population and link checks.

```sh
python -m pip install 'pyshp==2.3.1'
python -B scripts/check_japan_2010_small_areas.py "$JP_SMALL_AREA_INPUTS"
```
