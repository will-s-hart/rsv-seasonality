# Archived RSV-NET catchment maps and the Connecticut population check

10 December 2026 · Starting main `5743bf316bf059cd4c6d15468e8bd1ce9595aad1` · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

CDC’s October 2022 RSV-NET map lists two Connecticut counties and 24% of the state population. New Haven and Middlesex, the two counties documented by Connecticut’s 2018–19 influenza program, account for 28.50% of Connecticut residents in the July 2019 Census Vintage 2020 estimates. None of the 28 pairs of legacy Connecticut counties round to 24% in any of the seven checked Census vintage and year combinations. The discrepancy makes the source definition of Connecticut’s catchment a specific question for the 2018–19 timing reference. [October 2022 methods capture](https://web.archive.org/web/20221026190452id_/https://www.cdc.gov/rsv/research/rsv-net/overview-methods.html) · [November 2022 map data](https://web.archive.org/web/20221103012416id_/https://www.cdc.gov/rsv/research/rsv-net-surveillance.json) · [Local historical footprints and population controls](../notes/audits/rsvnet-historical-catchment.md)

## What each map edition records

The map payload labels its two fields “Number of Participating Counties” and “% of State Population.” The November 2022 and March 2023 captures are byte-identical and both carry the original modification time of 25 October 2022 21:13:28 UTC. Their 58 reported counties in 12 states agree with the linked October 2022 methods text. The November 2024 map, modified 10 October 2024 18:17:32 UTC, sums to 155 across 13 states. The accompanying prose describes 161 counties and equivalents, so it provides a distinct count for the network. These captures give dated state summaries. The exact geography, age group, population vintage and effective surveillance dates of each state figure remain open. [March 2023 map capture](https://web.archive.org/web/20230313164300id_/https://www.cdc.gov/rsv/research/rsv-net-surveillance.json) · [November 2024 map capture](https://web.archive.org/web/20241116161901id_/https://www.cdc.gov/rsv/research/rsv-net-surveillance.json) · [November 2024 methods capture](https://web.archive.org/web/20241113205215id_/https://www.cdc.gov/rsv/php/surveillance/rsv-net.html)

| Site label | 2022 map counties / state share | July 2019 share from documented local footprint | 2024 map counties / state share |
| --- | ---: | ---: | ---: |
| Connecticut | 2 / 24% | 28.50% | 3 / 33% |
| Michigan | 5 / 13% | 12.57% | 5 / 12% |
| Minnesota | 7 / 55% | 55.29% | 87 / 100% |

Michigan and Minnesota’s local footprints round to the 2022 map’s population shares under the July 2018 and July 2019 estimates in both vintages checked. Those population controls support the scope of the separate local records. The map omits county names and effective dates for the federal site. [Documented local footprints](../notes/audits/rsvnet-historical-catchment.md#local-footprints-supported-by-historical-records)

## Connecticut’s two geographic definitions

In June 2022, the Census Bureau announced the replacement of eight legacy Connecticut counties with nine planning regions for Census products, beginning in late 2022. Under the Census Vintage 2022 July estimate, South Central `09170` and Southeastern Connecticut `09180` are the only pair of planning regions with a share that rounds to 24%. Their share is 23.5411%. The Vintage 2023 July 2022 revision moves the same pair to 23.4893%, and no pair rounds to 24% in that revision. The apparent match depends on the Census vintage. [Census Bureau transition notice and GEOIDs](https://www.federalregister.gov/documents/2022/06/06/2022-12063/change-to-county-equivalents-in-the-state-of-connecticut)

Connecticut DPH names South Central `09170`, Lower Connecticut River Valley `09130` and Naugatuck Valley `09140` for enhanced respiratory hospitalization surveillance. They account for 1,200,501 of 3,617,176 residents, or 33.1889%, in Census Vintage 2023 for July 2023. The 2024 map’s three-area, 33% label is consistent with this description. Four of the 84 possible three-region combinations round to 33% under that control. The percentages alone leave the map’s roster and denominator definition unresolved. [Connecticut DPH enhanced surveillance](https://portal.ct.gov/dph/epidemiology-and-emerging-infections/ridrm-rvd)

Will can ask RESP-NET and the Connecticut Emerging Infections Program which legacy county, town or planning-region identifiers were used for each age series in 2018–19, when any geography changed, and which population year and counts went with each effective roster. The 2022 map’s two-area, 24% figure and the 2024 map’s three-area, 33% figure give two concrete controls for that request. Apply the site labels and 29 complete weeks in the prespecified comparison after the joint freeze. The replay used geography and resident population inputs. The held weekly rates remain reserved. [Common-winter timing protocol](../notes/audits/rsvnet-common-winter-protocol.md) · [RSV-NET catalogue contact](https://data.cdc.gov/api/views/29hc-w46k)

## Reproduce the map and population checks

Two downloads of each map edition matched byte for byte. The 2022 and 2023 captures share archive index digest `DRQDAGUQ5AACHPBPPWDP2RT6ET3MJBJT`. The 2024 capture matches `DTGCFGOUFRAMGP7UJLSJWHX3UJ35GQ6K`. Both downloaded methods pages point to the map JSON, and the archive response timestamps match their requested captures. The former live map URL returned HTTP 404. The preserved public captures supplied its metadata. A separate SQLite reconstruction reproduced all 196 legacy pair checks and all three planning-region pair and triplet comparisons. A `jq` pass independently reproduced the two state and county totals.

Retrieve the five archive files using the linked captures above. Store them under the names below in the ignored `data/raw/rsvnet/` directory. Use an archive identity URL with `curl -fSL` so the original compressed 2022 and 2023 payloads are saved. The file names preserve the year of each methods or map capture. Retrieve the five original Census CSVs into the same directory. The code checks the file hashes and the Census state totals against the sum of their local units. It assumes ordinary rounding to the nearest whole percent solely for checking compatibility with the displayed shares. All files were retrieved on 10 December 2026. [Vintage 2019 county estimates](https://www2.census.gov/programs-surveys/popest/datasets/2010-2019/counties/totals/co-est2019-alldata.csv) · [Vintage 2020 county estimates](https://www2.census.gov/programs-surveys/popest/datasets/2010-2020/counties/totals/co-est2020-alldata.csv) · [Vintage 2021 county estimates](https://www2.census.gov/programs-surveys/popest/datasets/2020-2021/counties/totals/co-est2021-alldata.csv) · [Vintage 2022 county estimates](https://www2.census.gov/programs-surveys/popest/datasets/2020-2022/counties/totals/co-est2022-alldata.csv) · [Vintage 2023 county estimates](https://www2.census.gov/programs-surveys/popest/datasets/2020-2023/counties/totals/co-est2023-alldata.csv)

| Archive file | Capture date (UTC) |
| --- | --- |
| `methods-2022.body` | 26 October 2022 |
| `map-2022.body` | 3 November 2022 |
| `map-2023.body` | 13 March 2023 |
| `methods-2024.body` | 13 November 2024 |
| `map-2024.body` | 16 November 2024 |

```python
import base64
import csv
import gzip
import hashlib
import json
from fractions import Fraction
from itertools import combinations
from pathlib import Path

root = Path('data/raw/rsvnet')
map_path = '/rsv/research/rsv-net-surveillance.json'


def captured(name, sha256, cdx=None):
    raw = (root / name).read_bytes()
    assert hashlib.sha256(raw).hexdigest() == sha256
    if cdx:
        assert base64.b32encode(hashlib.sha1(raw).digest()).decode() == cdx
    return gzip.decompress(raw) if raw.startswith(b'\x1f\x8b') else raw


original = captured('map-2022.body', 'cbe1c9154dc85b2ce4be5983ff6205f225ed16be61bb5092b6ef97d78b1f2bd3',
                    'DRQDAGUQ5AACHPBPPWDP2RT6ET3MJBJT')
assert original == captured('map-2023.body', 'cbe1c9154dc85b2ce4be5983ff6205f225ed16be61bb5092b6ef97d78b1f2bd3',
                            'DRQDAGUQ5AACHPBPPWDP2RT6ET3MJBJT')
later = captured('map-2024.body', 'cc7eb88a8c598fa60553521a3c4e6064dffac66ce2200d56f84eabdf3f76ffb1',
                 'DTGCFGOUFRAMGP7UJLSJWHX3UJ35GQ6K')
for year, body, digest, prose_count in [(2022, original, '573fdfb9c9afbecf462ea20414d5d87e9ed84d5f17dee61f845bb5c37a37405b', 58),
                                        (2024, later, 'f5109ec491b3b4fd95b6040f7dad884250c0d43b5fe64ae3a1c69707f1cb0e09', 161)]:
    html = captured(f'methods-{year}.body', digest).decode()
    assert f'data-config-url="{map_path}"' in html and f'{prose_count} counties' in html
    map_data = json.loads(body)
    assert map_data['columns']['additionalColumn1']['label'] == '% of State Population'
    assert map_data['columns']['additionalColumn2']['label'] == 'Number of Participating Counties'
    rows = {r['State']: (int(r['Number of Counties Reporting ']), int(r['Participation Rates']))
            for r in map_data['data']}
    assert len(rows) == len(map_data['data']) and all(0 < pct <= 100 for _, pct in rows.values())
    print(year, len(rows), sum(count for count, _ in rows.values()), *(rows[s] for s in ('CT', 'MI', 'MN')))

census = {
    2019: ('654032fbb805bc9a7c124ba04ad47e170f5d9dc9d4974a73edfc20598fde77d8', (2018, 2019)),
    2020: ('983708e1b68c8e7c4ecbef4d45137bea34ee286abe07662ccc0d6dfc6411fe83', (2018, 2019, 2020)),
    2021: ('684883133405a88edbd43156382ccd7771fe1d6608b7ea1b992cb28bb6d31c83', (2020, 2021)),
    2022: ('dc531340e127d323319100fd4eeb36ba5a25a3d067d3e6c63de1c0e187016cfa', (2022,)),
    2023: ('38dd59c70ef8067a3d476b6f5039e60f288e2d492015525ba9711faffd12c418', (2022, 2023)),
}
legacy = {'09': ('007', '009'), '26': ('037', '045', '049', '065', '161'),
          '27': ('003', '019', '037', '053', '123', '139', '163')}


def residents(rows, state, year):
    field = f'POPESTIMATE{year}'
    total, = (int(row[field]) for row in rows if row['STATE'] == state and row['SUMLEV'] == '040')
    areas = {row['COUNTY']: int(row[field]) for row in rows if row['STATE'] == state and row['SUMLEV'] == '050'}
    assert total == sum(areas.values())
    return total, areas


def share(total, areas, keys):
    return 100 * Fraction(sum(areas[key] for key in keys), total)


def matching(total, areas, count, percent):
    low, high = Fraction(2 * percent - 1, 2), Fraction(2 * percent + 1, 2)
    return tuple(keys for keys in combinations(sorted(areas), count) if low <= share(total, areas, keys) < high)


for vintage, (digest, years) in census.items():
    rows = list(csv.DictReader(captured(f'co-est{vintage}-alldata.csv', digest).decode('latin-1').splitlines()))
    for year in years:
        total, areas = residents(rows, '09', year)
        if vintage <= 2021:
            assert len(areas) == 8 and not matching(total, areas, 2, 24)
            print(vintage, year, *(f'{float(share(*residents(rows, state, year), keys)):.4f}'
                                   for state, keys in legacy.items()))
        else:
            assert len(areas) == 9
            pairs, triples = matching(total, areas, 2, 24), matching(total, areas, 3, 33)
            assert ('130', '140', '170') in triples
            print(vintage, year, pairs, len(triples), f'{float(share(total, areas, ("130", "140", "170"))):.4f}')
```

The replay ran with Python 3.12.14. The local population figures derive from the cited Census controls. The original map and population files remain outside Git.
