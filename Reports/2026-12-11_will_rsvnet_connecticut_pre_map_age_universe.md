# Connecticut’s April 2020 planning-region age shares and the October 2022 map

11 December 2026 · Starting main `d3e4b3acbc32b9a65b07ad42539b56b4eed84559` · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

South Central and Southeastern Connecticut together account for 23.5976% of April 2020 residents and 23.9406% of residents aged 18 or older. They are the only two-area planning-region pair that rounds to the CDC map’s 24% in either universe. Their age 0–17 share is 22.2619%, and no planning-region pair rounds to 24% among children. All 84 legacy county comparisons across the three age universes fall outside the 24% interval. The age test extends the [pre-map all-age control](2026-12-10_will_rsvnet_connecticut_decennial_control.md) and the [July legacy-county audit](2026-12-11_will_rsvnet_connecticut_age_denominator_controls.md). [CDC map capture](https://web.archive.org/web/20221103012416id_/https://www.cdc.gov/rsv/research/rsv-net-surveillance.json)

| April 1, 2020 population | Connecticut | South Central and Southeastern Connecticut | State share | Middlesex and New Haven | State share |
| --- | ---: | ---: | ---: | ---: | ---: |
| All ages | 3,605,944 | 850,917 | 23.5976% | 1,029,080 | 28.5384% |
| Ages 0–17 | 736,717 | 164,007 | 22.2619% | 202,103 | 27.4329% |
| Ages 18 and older | 2,869,227 | 686,910 | 23.9406% | 826,977 | 28.8223% |

The Census Bureau released Connecticut’s 2020 redistricting counts in August 2021 and published the nine planning regions and their all-age resident totals in June 2022. The town crosswalk used here is the currently posted copy with an 11 September 2023 server modification date. Table P3 counts all residents aged 18 and older. Subtracting P3 from the all-age P1 count yields ages 0–17 on the same reference date and geography. The closest planning-region pair among children is Greater Bridgeport and South Central Connecticut (`09120` and `09170`), at 24.9791%. It rounds to 25%. [Census release](https://www.census.gov/newsroom/press-releases/2021/population-changes-nations-diversity.html) · [June 2022 planning-region notice](https://www.federalregister.gov/documents/2022/06/06/2022-12063/change-to-county-equivalents-in-the-state-of-connecticut)

Will can ask CDC whether the October 2022 map used GEOIDs `09170` and `09180`, April 2020 counts and either of the two compatible universes. This arithmetic cannot identify the map’s actual source or population universe. CDC and Connecticut EIP can separately specify the 2018–19 hospital and residence roster, effective weeks and population vintage and counts in each age series. The comparison uses census counts and map metadata and leaves the 29 held hospitalization weeks reserved. [Denominator chronology](2026-12-10_will_rsvnet_connecticut_denominator_chronology.md) · [Historical catchment](../notes/audits/rsvnet-historical-catchment.md) · [Prespecified comparison](../notes/audits/rsvnet-common-winter-protocol.md)

## Verify the age and geography controls

I downloaded the three Census files on 11 December 2026. P1 agrees with the geographic header for the state, eight counties and all 173 county subdivisions. The 174 crosswalk rows count one zero-population subdivision twice and assign each other subdivision once. Each geography sums to the published state count in every age universe. A separate SQLite replay matched P3 against P4, rebuilt the 173 subdivision totals from 49,926 census blocks, and reproduced all 192 county and planning-region pair checks with integer bounds equivalent to `[23.5%, 24.5%)`.

| Source | SHA-256 |
| --- | --- |
| [Connecticut redistricting data `ct2020.pl.zip`](https://www2.census.gov/programs-surveys/decennial/2020/data/01-Redistricting_File--PL_94-171/Connecticut/ct2020.pl.zip) | `c4a2d42a79c52de10ea9397cca43db59c2df38e6d6e66b4396a0de8bd3f66780` |
| [Census county subdivision crosswalk `crosswalk.txt`](https://www2.census.gov/geo/docs/reference/ct_change/ct_cou_to_cousub_crosswalk.txt) | `13ad002564e30e6dcd1df112fdaa985f2cd0cdb908f7f3017cd2723db294cff8` |
| [Census technical documentation `ct-pl-tech.pdf`](https://www2.census.gov/programs-surveys/decennial/2020/technical-documentation/complete-tech-docs/summary-file/2020Census_PL94_171Redistricting_StatesTechDoc_English.pdf) | `5ceb388b1cb99375136773c0e0bf10f885619e1a01828f9251d0d7e041975c51` |

Save these files in the ignored `data/raw/rsvnet/` directory under the names shown. Run the following replay from the repository root.

```sh
python3 -B - data/raw/rsvnet <<'PY'
import csv
from collections import Counter
from fractions import Fraction
from hashlib import sha256
from itertools import combinations
from pathlib import Path
from sys import argv
from zipfile import ZipFile
from io import TextIOWrapper

raw = Path(argv[1])
pins = {
    "ct2020.pl.zip": "c4a2d42a79c52de10ea9397cca43db59c2df38e6d6e66b4396a0de8bd3f66780",
    "crosswalk.txt": "13ad002564e30e6dcd1df112fdaa985f2cd0cdb908f7f3017cd2723db294cff8",
    "ct-pl-tech.pdf": "5ceb388b1cb99375136773c0e0bf10f885619e1a01828f9251d0d7e041975c51",
}
for name, expected in pins.items():
    assert sha256((raw / name).read_bytes()).hexdigest() == expected, name

def read_totals(archive, member, geography):
    totals = {}
    with archive.open(member) as source:
        for line in source:
            fields = line.split(b"|", 6)
            record = fields[4].decode()
            if record in geography:
                assert record not in totals
                totals[record] = int(fields[5])
    return totals


with ZipFile(raw / "ct2020.pl.zip") as archive:
    with archive.open("ctgeo2020.pl") as source:
        geo = {
            row[7]: (row[2], row[9], int(row[90] or 0))
            for row in csv.reader(TextIOWrapper(source, encoding="latin-1"), delimiter="|")
            if row[2] in {"040", "050", "060"} and row[3] == "00"
        }
    all_ages = read_totals(archive, "ct000012020.pl", geo)
    adults = read_totals(archive, "ct000022020.pl", geo)

assert all_ages == {record: pop for record, (_, _, pop) in geo.items()}
assert adults.keys() == geo.keys()
by_level = {}
for record, (level, geoid, population) in geo.items():
    assert 0 <= adults[record] <= population
    by_level.setdefault(level, {})[geoid] = (population, population - adults[record], adults[record])

state = by_level["040"]["09"]
counties = by_level["050"]
towns = by_level["060"]
assert len(counties) == 8 and len(towns) == 173
assert state == (3_605_944, 736_717, 2_869_227)

with (raw / "crosswalk.txt").open(encoding="utf-8-sig", newline="") as source:
    crosswalk = [row for row in csv.reader(source, delimiter="|") if row and row[0] == "09"]
multiplicity = Counter(row[6] for row in crosswalk)
assert len(crosswalk) == 174 and set(multiplicity) == set(towns)
assert {town: n for town, n in multiplicity.items() if n != 1} == {"0900100000": 2}
assert towns["0900100000"] == (0, 0, 0)
regions = {}
for row in crosswalk:
    region, town = row[0] + row[3], row[6]
    prior = regions.get(region, (0, 0, 0))
    regions[region] = tuple(a + b for a, b in zip(prior, towns[town]))
assert len(regions) == 9
for geography in (counties, towns, regions):
    assert tuple(map(sum, zip(*geography.values()))) == state

shown = ("09170", "09180")
expected = {("planning_region", "all"): [shown], ("planning_region", "18+"): [shown]}
for label, geography in (("legacy_county", counties), ("planning_region", regions)):
    for index, age in enumerate(("all", "0–17", "18+")):
        pairs = {
            pair: Fraction(100 * sum(geography[key][index] for key in pair), state[index])
            for pair in combinations(sorted(geography), 2)
        }
        matching = [pair for pair, share in pairs.items()
                    if Fraction(47, 2) <= share < Fraction(49, 2)]
        assert matching == expected.get((label, age), [])
        closest = min(pairs, key=lambda pair: (abs(pairs[pair] - 24), pair))
        print(label, age, len(pairs), matching, closest, f"{float(pairs[closest]):.4f}%", sep="\t")

for keys, geography in [(shown, regions), (("09007", "09009"), counties)]:
    numerators = tuple(sum(geography[key][index] for key in keys) for index in range(3))
    print(keys, numerators, [f"{100 * a / b:.4f}%" for a, b in zip(numerators, state)])
PY
```
