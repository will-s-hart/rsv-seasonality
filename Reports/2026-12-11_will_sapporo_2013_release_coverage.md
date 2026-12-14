# Sapporo’s archived 2013 RSV reporting coverage

11 December 2026 · Starting GitHub main `a29aefd39d52a9c265b29d4e2c62985791ca7fe6` · [Reporting issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34) · [2014–2019 crosswalk #296](https://github.com/will-s-hart/rsv-seasonality/pull/296)

A city table captured on **30 December 2014** gives RSV report counts for **all 52 native weeks and all ten Sapporo wards in 2013**. The current city download index starts its paediatric series in 2014. The archived 2013 city totals sum to **1,898** on the 51 complete training weeks, compared with **2,012** on the same weeks in the current Hokkaido Sapporo row. The archived city totals are lower in 24 weeks and agree in the other 28 native weeks. The three regional paediatric control streams identify 37 sites in Sapporo throughout 2013. [Archived city counts](https://web.archive.org/web/20141230083950id_/http://www.city.sapporo.jp:80/eiken/infect/trend/table/t620.html) · [Current city index](https://www.city.sapporo.jp/s051/192245.html#syouni) · [Hokkaido counts](https://www.iph.pref.hokkaido.jp/kansen/613/2013.csv)

## Release dates and comparable geography

Sapporo’s index dated **27 December 2013** says that W51 (16–22 December) was posted and gives 3.38 reports per site. The capture is 27 December at 23:28:27 UTC, or 28 December in Japan. It links the city count route that survives in 2014. The pinned national rapid notice for W51 is dated **7 January 2014**, 11 days after the city update, and the linked national CSV records compilation on 25 December. The city value establishes availability of its printed rate by the December capture. The 125 city reports in the recovered 2014 table are consistent with 3.38 on 37 sites. The exact 2013 ward table served alongside the announcement and the date of the changes between editions remain open. [December 2013 city index](https://web.archive.org/web/20131227232827id_/http://www.city.sapporo.jp/eiken/infect/index.html) · [National W51 notice](https://id-info.jihs.go.jp/niid/ja/data/4171-idwr-sokuho-data-j-1351.html) · [National release ledger](../data/japan-idwr-preliminary-2013-2019.csv)

The recovered city count page is dated 26 December 2014 and describes 37 paediatric sentinels. Its then-current table runs through 2014 W51, 15–21 December, and its preceding-year table contains 2013 W01–W52. Use W02–W52 in the 2013 complete-interval calculation. W01 begins 31 December 2012 and belongs only to the source-year reconciliation. The same-week Hokkaido prefectural totals agree with final NESID on all 52 native weeks. Over W02–W52, the city counts are 33.69% of the final prefectural total using the archived city edition and 35.71% using the prefecture’s current Sapporo line. The 1,887 estimated Sapporo site-weeks are 25.91% of the 7,282 final prefectural site-weeks. These geographic labels locate reporting facilities. Patient residence and clinic participation remain unmeasured. [Native week rule](../notes/audits/weekly-observations-2013-2019.md#check-candidate-calendar-cutoffs) · [Hokkaido site comparison](../notes/audits/japan-regional-sentinel-denominators.md) · [National workbook pins](../scripts/surveillance_sources.sha256)

| Check | Verified result |
| --- | --- |
| Archived 2013 ward sum versus printed city total | 51 of 52 sums match. W51 has a ward sum of 124 and a printed total of 125. The current prefectural Sapporo row gives 129. |
| Archived 2014 ward sum versus printed city total, W01–W51 | 50 of 51 sums match. W48 has a ward sum of 152 and a printed total of 155. |
| Archived 2014 city table versus today’s city CSV, W01–W51 | 537 of 561 numeric cells match, including all eleven reported values in 40 weeks. All 11 changed weeks have a higher city total in the current CSV. In W48 the current ward sum and city total both give 156. |

The 2014 comparison follows one city from an archived release to its current city CSV. The 2013 comparison also changes publishing authority. The archive records the 2013 weekly ward totals and the historical city's aggregate rate release. The available 2014 municipal age page pools 1999 W13–2014 W12, so its printed bins cannot supply weekly 2013 age counts. Will can narrow the source request to dated 2013 municipal ward and age editions, the revision record for the 24 Sapporo-area differences, and the rules and records needed to reconcile printed ward sums with their city totals. Keep the two 2013 count editions and their provenance for any reporting sensitivity. The 2019 W19 issue remains on the separate later crosswalk. [Archived age table](https://web.archive.org/web/20141230204824id_/http://www.city.sapporo.jp:80/eiken/infect/sousaku/pedsum.html) · [Current 2014 ward CSV](https://www.city.sapporo.jp/documents/192245/shoni2014_1.csv) · [Later crosswalk #296](https://github.com/will-s-hart/rsv-seasonality/pull/296)

## Reproduce the comparisons

Query the Internet Archive CDX index for the exact old `trend/table/t620.html` route with status 200, 2012–2021. The returned 2014 capture is the first indexed successful response after 2012 in that query. Download the `id_` response bodies at the exact timestamps. The downloaded bodies matched the SHA-256 values below and the base32 SHA-1 payload digests from CDX. The report records the preserved release dates without assuming the first capture is the first publication. [Exact count-route query](https://web.archive.org/cdx/search/cdx?url=www.city.sapporo.jp%2Feiken%2Finfect%2Ftrend%2Ftable%2Ft620.html&output=json&from=2012&to=2021&filter=statuscode%3A200)

| Input | Capture UTC | SHA-256 | CDX digest |
| --- | --- | --- | --- |
| [City count table](https://web.archive.org/web/20141230083950id_/http://www.city.sapporo.jp:80/eiken/infect/trend/table/t620.html) | 2014-12-30 08:39:50 | `da3d4bc2ad514b049581c0254efaba6239762ffddb39e8205b8978837b09b45a` | `7L3QAMEHHSEBQDQZ4PBUD673FP6JZAVO` |
| [City W51 notice](https://web.archive.org/web/20131227232827id_/http://www.city.sapporo.jp/eiken/infect/index.html) | 2013-12-27 23:28:27 | `465a0cbf46457c0a10bb99e8acf1a66c4b9ceed97126d44943db5710999d93b3` | `Y5XB2PKCMWEGGAFXITFP2CQ2BNCUNRPM` |
| [City trend page](https://web.archive.org/web/20141227010442id_/http://www.city.sapporo.jp:80/eiken/infect/trend/graph/l620.html) | 2014-12-27 01:04:42 | `e0617017152c9729e8cefae81ca564b475c886a2cc40267eaafcd0ac5471fab9` | `WRGUW6R5D265SACTTWT6MTZGEUEUHFDE` |
| [City pooled age page](https://web.archive.org/web/20141230204824id_/http://www.city.sapporo.jp:80/eiken/infect/sousaku/pedsum.html) | 2014-12-30 20:48:24 | `f4bbe51e1a454c5f4d8f4149637ac42a621d217177301440448c003999a94c52` | `NWQAWIADJ2GO64BZK4J3DTMWTMS6TTWG` |

Stage the 2013 Hokkaido RSV CSV `hh-613-2013.csv` from the regional release ledger and the three non-RSV controls `hh-602-2013.csv`, `hh-603-2013.csv` and `hh-605-2013.csv` from the site ledger. Stage the pinned national 2013 Tables 8-1 and 14-1 and the current Sapporo ward-count CSV `shoni2014_1.csv` (SHA-256 `545b36bf8bf429adea8954a3b57b50c162200338258d7c09926fc90b6e4938c2`). Save the archived city count table as `city-counts.html`. The input digests all passed. An independent HTML parser matched every archived cell in both selected year tables. Enumerating plausible site counts using exact fractions independently reproduced all 52 Sapporo denominators. All comparisons use training years. [Hokkaido RSV source pin](../data/hokkaido-sentinel-revision-sources.csv) · [Control source pins](../data/japan-regional-sentinel-sources.csv) · [National retrieval](../notes/audits/surveillance-audit-2013-2019.md#reproduce-the-tabulations)

```sh
PYTHONPATH=scripts python -B - "$SOURCE" <<'PY'
import csv
from pathlib import Path
import sys
from unicodedata import normalize

from lxml import html

import check_surveillance_sources as audit
from check_japan_preliminary_sentinel_sites import site_bounds
from check_japan_regional_sentinel_sites import CONTROLS, hokkaido_pairs

folder = Path(sys.argv[1])
root = html.fromstring((folder / 'city-counts.html').read_bytes())
wards = '中央区 北区 東区 白石区 厚別区 豊平区 清田区 南区 西区 手稲区'.split()
weeks = range(1, 53)
archived = {}
for year, length in [(2013, 52), (2014, 51)]:
    table, = root.xpath('//table[caption=$label]', label=f'{year}年')
    assert [th.text_content() for th in table.xpath('.//tr[th]/th')] == ['週', *wards, '合計']
    rows = [[int(td.text_content()) for td in tr.xpath('./td')] for tr in table.xpath('.//tr[td]')]
    assert all(len(row) == 12 for row in rows)
    assert [row[0] for row in rows] == list(range(1, length + 1))
    archived[year] = {week: numbers for week, *numbers in rows}
    print(year, 'ward differences', [(w, sum(v[:-1]), v[-1]) for w, v in archived[year].items()
                                     if sum(v[:-1]) != v[-1]])

series = {code: hokkaido_pairs((folder / f'hh-{code}-2013.csv').read_bytes(), disease, 2013, weeks)
          for code, disease in {**CONTROLS, '613': 'ＲＳウイルス感染症'}.items()}
region = {w: series['613'][w]['札幌市'][0] for w in weeks}
print('2013 city differences', sum(archived[2013][w][-1] != region[w] for w in weeks))
for w in weeks:
    controls = [pair for code in CONTROLS if (pair := series[code][w]['札幌市']) is not None]
    assert site_bounds(controls, str(w)) == (37, 37)

_, sites = audit.read_nesid_sites(folder, 2013)
with audit.workbook(folder, 2013, '8-1') as (names, read_cases):
    final = {w: (counts[1], denominators[1]) for w, _, counts, denominators in
             audit.nesid_week_counts(2013, 52, sites, names, read_cases)}
assert all(final[w][0] == series['613'][w]['北海道'][0] for w in weeks)
print('2013 complete totals', sum(archived[2013][w][-1] for w in range(2, 53)),
      sum(region[w] for w in range(2, 53)), tuple(map(sum, zip(*(final[w] for w in range(2, 53))))))

with (folder / 'shoni2014_1.csv').open(encoding='cp932', newline='') as source:
    rows = list(csv.reader(source))
start = next(i for i, row in enumerate(rows) if row and normalize('NFKC', row[0]) == 'RSウイルス感染症')
assert rows[start + 1] == ['年', '週', *wards, '札幌市']
current = {int(row[1]): list(map(int, row[2:])) for row in rows[start + 2:start + 54]}
assert set(current) == set(weeks)
print('2014 equal cells', sum(old == new for w, row in archived[2014].items()
                             for old, new in zip(row, current[w], strict=True)))
PY
```
