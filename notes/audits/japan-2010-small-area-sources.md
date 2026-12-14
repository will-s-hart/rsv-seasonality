# 2010 Japan census small-area inputs

Statistics Bureau of Japan's 2010 Population Census small-area Table 2 provides the published population counts for Hokkaido and Okinawa. The matching e-Stat boundary product is the 2010 town/aza Shapefile in JGD2000. The four original files retrieved on 4 December 2026 have [SHA-256 pins](../../data/japan-2010-small-area-sources.csv). Each prefecture's Table 2 municipality totals and boundary population aggregates agree with the official census total. [Hokkaido Table 2](https://www.e-stat.go.jp/stat-search/files?stat_infid=000012671650) · [Okinawa Table 2](https://www.e-stat.go.jp/stat-search/files?stat_infid=000012671639) · [Boundary layout](https://www.e-stat.go.jp/help/data-definition-information/downloaddata/A002005212010.pdf)

| Prefecture | Residents | Table 2 rows | Boundary features | Explicit combined-area links | Published combined totals |
| --- | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | 5,506,419 | 25,480 | 22,628 | 1,334 | 983 |
| Okinawa | 1,392,818 | 1,462 | 1,432 | 11 | 11 |

Use the published Table 2 population totals with its disclosure markers and forward and reverse combined-area links. The GIS population products use a different disclosure treatment. All explicit Table 2 links in the two prefectures reconcile to the published lists of areas included in the combined totals. Fifty-seven of the Hokkaido destination keys have geometry under their children. A further 33 withheld Hokkaido parent rows have child geometry and no direct boundary or explicit combined-area link. The replay outputs aggregate counts so the published disclosure groups remain intact. [Provider notes on disclosure](https://www.e-stat.go.jp/help/data-definition-information/about-recorded-data) · [Boundary link codes](https://www.e-stat.go.jp/help/data-definition-information/downloaddata/00200521K.pdf)

## Population owners for boundary pieces

On 5 December, a key-by-key replay assigned each linked polygon to its direct Table 2 row or the explicitly listed combined destination. Counts were summed once per published numeric owner. The resulting totals matched each of the 188 Hokkaido and 41 Okinawa municipality and ward controls before allocation to ERA5. There are several polygon pieces for 166 Hokkaido keys and 73 Okinawa keys. The join accounts for every piece of each key. [Statistics Bureau legend](https://www.stat.go.jp/data/kokusei/2010/syou1/tyuui.html) · [Issue #22](https://github.com/will-s-hart/rsv-seasonality/issues/22)

| Prefecture | Numeric population owners | Pieces linked to an owner | Pieces carrying the published no-count marker | Unlinked pieces with zero GIS population |
| --- | ---: | ---: | ---: | ---: |
| Hokkaido | 19,514 | 20,964 | 1,664 | 0 |
| Okinawa | 1,179 | 1,361 | 68 | 3 |

The 33 withheld Hokkaido parents have 117 child keys with geometry. Fifty-four are explicitly combined into 36 published destinations outside their withheld parent. The other 63 show the provider's no-count marker and have zero GIS population. These child dispositions account for every published child row under the 33 parents. The parent rows add no population assignment. Okinawa's three unlinked pieces share the prefecture-only GIS key `47` and carry zero GIS population. Keep those pieces available for boundary QA. [Boundary layout](https://www.e-stat.go.jp/help/data-definition-information/downloaddata/A002005212010.pdf)

The 57 Hokkaido combined destinations without direct geometry have 128 explicitly linked child keys and 37 no-count child keys. Use the explicitly linked shapes for population-bearing area in those groups. The no-count children stay in the wider geographic coverage check with zero allocation. The published child `AREA` values show why this affects weights. Among the 22 affected parents, the no-count share of summed child area is 24.4% at the median and 85.4% at the maximum.

Torkel can dissolve the published owner groups, validate geometry and land intersections, and reconcile residents after allocation to grid cells. Will can check the resulting geographic and date support. The key audit and the separate GDAL read establish which pieces enter each ownership group. The polygon union, inhabited-island coverage and ERA5 cell weights remain pending. [Issue #22](https://github.com/will-s-hart/rsv-seasonality/issues/22)

Save the four files under their manifest filenames in an ignored local directory. Python 3.11 or later and PyShp 2.3.1 can replay the byte, population and link checks.

```sh
python -m pip install 'pyshp==2.3.1'
python -B scripts/check_japan_2010_small_areas.py "$JP_SMALL_AREA_INPUTS"
```
