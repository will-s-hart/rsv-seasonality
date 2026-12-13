# Sapporo’s 2012 municipal reporting editions before the pilot opening

12 December 2026 · [Starting main](https://github.com/will-s-hart/rsv-seasonality/commit/8add2130cda8834997253a3f27f70b8c2839ba5b) · [Reporting issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

Two captures verify that Sapporo’s RSV counts for weeks 1–25 and 1–46 were public before the 31 December 2012 pilot opening. All 781 overlapping ward and city cells match the 2012 table preserved in December 2014. Weeks 47–52 are present in the later capture. The exact pre-opening municipal availability of those six weeks remains open. The national rapid notices for W51 and W52 are dated 8 and 11 January 2013. [July 2012 city table](https://web.archive.org/web/20120702222146id_/http://www.city.sapporo.jp:80/eiken/infect/trend/table/t620.html) · [November 2012 city table](https://web.archive.org/web/20121124011616id_/http://www.city.sapporo.jp:80/eiken/infect/trend/table/t620.html) · [December 2014 city table](https://web.archive.org/web/20141230083950id_/http://www.city.sapporo.jp:80/eiken/infect/trend/table/t620.html) · [National bulletin replay](2026-12-10_will_japan_boundary_bulletins.md)

## City and prefecture comparisons

The full municipal edition totals **1,887** reports across 52 weeks. Hokkaido’s current Sapporo row totals **2,004**. The municipal total is lower in 29 weeks, higher in W04 and equal in 22 weeks. In W40 both the November 2012 and December 2014 city tables print 62, while their ten ward counts sum to 72 and the prefectural Sapporo row gives 65. Each other city week reconciles to its ward sum. The city’s contemporary published rates of 1.30, 2.19 and 2.59 in W41, W45 and W46 agree with the city’s 48, 81 and 96 reports on 37 sites. Archive captures date the evidence and leave earlier revisions and differences in collection scope unresolved. [Hokkaido area table](https://www.iph.pref.hokkaido.jp/kansen/613/2012.csv) · [W41 notice](https://web.archive.org/web/20121024134626id_/http://www.city.sapporo.jp/eiken/infect/index.html) · [W45 notice](https://web.archive.org/web/20121122232520id_/http://www.city.sapporo.jp:80/eiken/infect/index.html) · [W46 notice](https://web.archive.org/web/20121124011427id_/http://www.city.sapporo.jp:80/eiken/infect/trend/graph/l620.html)

The municipal programme and both 2012 tables state 37 paediatric sentinels. Three Hokkaido control streams independently imply a denominator of 37 for its Sapporo reporting area in every week. The same controls imply a Hokkaido-wide denominator of 143 in all 52 weeks. Final national Table 14-1 gives 144 sites in W01–W03, 141 in W23 and 142 in W32 and W46. The prefectural and final national Hokkaido RSV counts agree exactly in all 52 weeks. Use the final national site series with the final national counts in any agreed retrospective opening extension. Actual submissions, testing volumes and patient residence require separate evidence. [Archived city programme](https://web.archive.org/web/20121124011454id_/http://www.city.sapporo.jp:80/eiken/infect/trend/table/doukou.html) · [Final national workbooks](https://id-info.jihs.go.jp/niid/ja/allarticles/surveillance/4307-syulist2012.html)

| Diagnosis week | City reports | Prefectural Sapporo row | Final Hokkaido reports / sites |
| --- | ---: | ---: | ---: |
| W46 · 12–18 November | 96 | 103 | 281 / 142 |
| W47 · 19–25 November | 105 | 109 | 278 / 143 |
| W48 · 26 November–2 December | 103 | 116 | 356 / 143 |
| W49 · 3–9 December | 125 | 126 | 410 / 143 |
| W50 · 10–16 December | 87 | 88 | 428 / 143 |
| W51 · 17–23 December | 76 | 76 | 391 / 143 |
| W52 · 24–30 December | 51 | 51 | 320 / 143 |

Will can request the city’s first-served W47–W52 tables and release dates, the W40 ward-to-city reconciliation and the prefecture’s dated Sapporo aggregation rules. Keep the captured city counts and current prefectural counts tied to their own source editions. Until the release record is complete, the later city table supports a retrospective comparison only. Earlier joint history still needs the corresponding inputs and an agreed opening. The distinct 2013 tracking item remains in the existing review. [Opening rules](../notes/modelling-methodology.md#first-pilot-inputs) · [2013 municipal replay #302](https://github.com/will-s-hart/rsv-seasonality/pull/302)

## Reproduce the checks

Query Internet Archive CDX for the exact legacy city table route and download raw `id_` captures. The bodies match the SHA-256 and base32 SHA-1 CDX payload digests below. The page update dates are 29 June 2012, 23 November 2012 and 26 December 2014. CDX times use UTC. The July capture occurred on 3 July in Japan. The exact-route and wider municipal surveillance CDX queries did not return a table or notice for W47–W52 captured before the opening. [Exact legacy route](https://web.archive.org/cdx/search/cdx?url=www.city.sapporo.jp%2Feiken%2Finfect%2Ftrend%2Ftable%2Ft620.html&output=json&from=2012&to=2014&filter=statuscode%3A200) · [Municipal surveillance route query](https://web.archive.org/cdx/search/cdx?url=www.city.sapporo.jp%2Feiken%2Finfect%2F%2A&output=json&from=2012&to=2012&filter=statuscode%3A200)

| Filename | Capture UTC | SHA-256 | CDX digest |
| --- | --- | --- | --- |
| `city-july-2012.html` | 2012-07-02 22:21:46 | `d32528ae865883c3163b6049614d0bae31c3d55aa55309969cc1eec29c1f4862` | `UZNARX53HMVUS4IK2TPG4JMMPZXDJPEC` |
| `city-november-2012.html` | 2012-11-24 01:16:16 | `13e569b8f306248ef7b6be475ef9a42c818008e251c7a5d483535461bd3b45e0` | `NFFI7XH2ALLY4N5GYLXG53HOB2JQRMQK` |
| `city-december-2014.html` | 2014-12-30 08:39:50 | `da3d4bc2ad514b049581c0254efaba6239762ffddb39e8205b8978837b09b45a` | `7L3QAMEHHSEBQDQZ4PBUD673FP6JZAVO` |

The Hokkaido regional files were read on 12 December 2026. Use the three national annual workbooks with their existing pins and filenames. All ten table and workbook digests matched. The independent check used Python’s standard HTML parser, CSV reader, decimal arithmetic and a separate workbook read to verify the same week labels, ward and city totals, rate checks and denominators. [National workbook pins](../data/japan-idwr-boundary-bulletin-sources.csv)

| Filename | Official source | SHA-256 |
| --- | --- | --- |
| `hh-613-2012.csv` | [RSV](https://www.iph.pref.hokkaido.jp/kansen/613/2012.csv) | `6fef43f2039073a75b90947c504568fff17246365b783b8144d7e979d8526067` |
| `hh-602-2012.csv` | [Group A streptococcal pharyngitis](https://www.iph.pref.hokkaido.jp/kansen/602/2012.csv) | `4ee3f6a32c687facc72b50d5a4301a0db388c9ee39c6f25ee77afc6c7bdb1ab4` |
| `hh-603-2012.csv` | [Infectious gastroenteritis](https://www.iph.pref.hokkaido.jp/kansen/603/2012.csv) | `baf0eceb9ff82cd1c4efff2892313a105b0dae0ed77e3fe81170f2c9b62f9b95` |
| `hh-605-2012.csv` | [Hand, foot and mouth disease](https://www.iph.pref.hokkaido.jp/kansen/605/2012.csv) | `ea560f943c23c8b62c684f3997b5df4bd104daa9a5f8a1fbfb2b190758dd8938` |

Save the ten pinned inputs in `$SOURCE`. Run from the repository root with Python, lxml and xlrd.

```sh
PYTHONPATH=scripts python -B - "$SOURCE" <<'PY'
from pathlib import Path
import sys

from lxml import html

from check_japan_boundary_bulletins import compare_yearbook
from check_japan_preliminary_sentinel_sites import site_bounds
from check_japan_regional_sentinel_sites import CONTROLS, hokkaido_pairs

source = Path(sys.argv[1])
wards = '中央区 北区 東区 白石区 厚別区 豊平区 清田区 南区 西区 手稲区'.split()
editions = {'july-2012': 25, 'november-2012': 46, 'december-2014': 52}
city = {}
for edition, length in editions.items():
    page = html.fromstring((source / f'city-{edition}.html').read_bytes())
    table, = page.xpath('//table[caption="2012年"]')
    assert table.xpath('.//tr[th]/th/text()') == ['週', *wards, '合計']
    rows = [list(map(int, row.xpath('./td/text()'))) for row in table.xpath('.//tr[td]')]
    assert all(len(row) == 12 for row in rows)
    assert [row[0] for row in rows] == list(range(1, length + 1))
    city[edition] = {week: values for week, *values in rows}

latest = city['december-2014']
for edition in ('july-2012', 'november-2012'):
    rows = city[edition]
    assert all(values == latest[week] for week, values in rows.items())
    print(edition, 'matching cells', len(rows) * 11)
for edition, rows in city.items():
    print(edition, 'ward discrepancies', [
        (week, sum(values[:-1]), values[-1]) for week, values in rows.items()
        if sum(values[:-1]) != values[-1]
    ])

weeks = range(1, 53)
diseases = {**CONTROLS, '613': 'ＲＳウイルス感染症'}
series = {
    code: hokkaido_pairs((source / f'hh-{code}-2012.csv').read_bytes(), disease, 2012, weeks)
    for code, disease in diseases.items()
}
books = {
    ('annual_workbook', key): (source / f'annual-2012-{label}.xls').read_bytes()
    for key, label in [('08_1', 'cases'), ('14_1', 'sites'), ('12_1', 'age')]
}
final = compare_yearbook(2012, books, source)
city_totals = [latest[week][-1] for week in weeks]
pref_totals = [series['613'][week]['札幌市'][0] for week in weeks]
print('annual totals and differing weeks', sum(city_totals), sum(pref_totals),
      sum(old != new for old, new in zip(city_totals, pref_totals, strict=True)))
pref_site_changes = []
for week in weeks:
    counts, sites = final[week]
    assert series['613'][week]['北海道'][0] == counts[1]
    for area, denominator in [('札幌市', 37), ('北海道', 143)]:
        pairs = [series[code][week][area] for code in CONTROLS]
        assert site_bounds(pairs, f'{area} W{week:02d}') == (denominator, denominator)
    if sites[1] != 143:
        pref_site_changes.append((week, sites[1]))
    if week >= 46:
        print('week', week, 'city, prefectural city, final Hokkaido cases and sites',
              city_totals[week - 1], pref_totals[week - 1], counts[1], sites[1])
print('final site differences from prefecture rate denominator', pref_site_changes)
PY
```
