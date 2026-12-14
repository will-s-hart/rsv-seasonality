# A pre-map population control for the Connecticut RSV-NET catchment

10 December 2026 · Starting GitHub main `dbbfaec5bcad0674848e51a7b34867bc1444405f` · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

In June 2022 the Census Bureau published April 2020 resident counts for Connecticut’s nine planning regions. South Central Connecticut and Southeastern Connecticut had **850,917 of 3,605,944 residents (23.5976%)**, the only planning-region pair that rounds to 24%. None of the 28 legacy county pairs rounds to 24%. Middlesex and New Haven, the local influenza surveillance counties, total 1,029,080 residents (28.5384%). The two-area, 24% Connecticut entry in CDC’s October 2022 map is consistent with the planning-region pair under a population table already public when the map was modified. The map’s actual geography, age universe and population input remain open. [Federal Register, June 6, 2022, Tables 1 and 2](https://www.federalregister.gov/documents/2022/06/06/2022-12063/change-to-county-equivalents-in-the-state-of-connecticut) · [October 2022 denominator chronology](2026-12-10_will_rsvnet_connecticut_denominator_chronology.md)

| April 1, 2020 resident universe | Area identifiers | Residents | Share of Connecticut |
| --- | --- | ---: | ---: |
| South Central and Southeastern Connecticut planning regions | `09170`, `09180` | 850,917 | 23.5976% |
| Middlesex and New Haven legacy counties | `09007`, `09009` | 1,029,080 | 28.5384% |
| Lower Connecticut River Valley, Naugatuck Valley and South Central Connecticut planning regions | `09130`, `09140`, `09170` | 1,195,088 | 33.1422% |

The last row is the geography named by Connecticut DPH’s later enhanced surveillance guidance. Its April 2020 share is compatible with the 2024 map’s three-area, 33% entry. The June 2022 tables also establish an earlier comparison than the July 2022 estimates released in March 2023. The Census date, map date and 2018–19 surveillance season refer to different populations in time. [State enhanced surveillance](https://portal.ct.gov/dph/epidemiology-and-emerging-infections/ridrm-rvd) · [Archived maps and July estimates](2026-12-10_will_rsvnet_archived_catchment_maps.md)

Will can ask CDC and Connecticut EIP whether the October 2022 map used the April 2020 counts for `09170` and `09180`, and request the area identifiers, population reference date and universe behind its 24% field. The 2018–19 weekly series needs its own age-specific residence identifiers, contributing hospitals, effective weeks and NCHS population vintage and counts. The 29 complete weeks and their held rates remain reserved. [Historical catchment audit](../notes/audits/rsvnet-historical-catchment.md) · [Timing protocol](../notes/audits/rsvnet-common-winter-protocol.md)

## Verification and replay

The Connecticut 2020 P.L. 94-171 file supplies 169 populated towns and four zero-population subdivision entries. The Census crosswalk has 174 rows because one zero-population subdivision is assigned to two planning regions. The town, county and planning-region totals all reconcile to the state count. The population on each geography record agrees with P1 in the separate redistricting data segment. The nine region totals also agree with the independent published Table 1, including its separate housing-unit column. A second implementation checks the spreadsheet crosswalk and enumerates the 28 legacy county and 36 planning-region pairs in SQLite. The direct CDC archive request returned HTTP 503. Two retained captures match the previously pinned payload, which identifies Connecticut as two counties and 24%. No hospitalization outcome values were retrieved.

Download the four linked files to the ignored `data/raw/rsvnet/` directory under the filenames shown. The Census Bureau published the redistricting data on August 12, 2021. Downloaded on December 10, 2026. [Census release notice](https://www.census.gov/newsroom/press-releases/2021/population-changes-nations-diversity.html) · [CDC map capture](https://web.archive.org/web/20221103012416id_/https://www.cdc.gov/rsv/research/rsv-net-surveillance.json)

| File | SHA-256 |
| --- | --- |
| [`ct2020.pl.zip`](https://www2.census.gov/programs-surveys/decennial/2020/data/01-Redistricting_File--PL_94-171/Connecticut/ct2020.pl.zip) | `c4a2d42a79c52de10ea9397cca43db59c2df38e6d6e66b4396a0de8bd3f66780` |
| [`crosswalk.txt`](https://www2.census.gov/geo/docs/reference/ct_change/ct_cou_to_cousub_crosswalk.txt) | `13ad002564e30e6dcd1df112fdaa985f2cd0cdb908f7f3017cd2723db294cff8` |
| [`crosswalk.xlsx`](https://www2.census.gov/geo/docs/reference/ct_change/ct_cou_to_cousub_crosswalk.xlsx) | `f70c3ce6bac6e1e667ee29c150735224a9fb19d66edbdef17822ddc8006c238a` |
| [`fr-notice.xml`](https://www.federalregister.gov/documents/full_text/xml/2022/06/06/2022-12063.xml) | `4a8c2e9762408a47c11ade7e5f3107d441bb613d5d08eabd379e7fb282723d58` |

```python
import csv
from collections import Counter
from fractions import Fraction
from io import TextIOWrapper
from itertools import combinations
from pathlib import Path
from xml.etree import ElementTree
from zipfile import ZipFile

raw = Path("data/raw/rsvnet")
with ZipFile(raw / "ct2020.pl.zip") as census:
    with census.open("ctgeo2020.pl") as source:
        geography = [
            row for row in csv.reader(TextIOWrapper(source, encoding="latin-1"), delimiter="|")
            if row[2] in {"040", "050", "060"} and row[3] == "00"
        ]
    residents_by_record = {row[7]: int(row[90]) for row in geography}
    with census.open("ct000012020.pl") as source:
        census_p1 = {}
        for line in TextIOWrapper(source, encoding="ascii"):
            _, _, _, _, record, population, _ = line.split("|", 6)
            if record in residents_by_record:
                census_p1[record] = int(population)
    assert census_p1 == residents_by_record

state, = (int(row[90]) for row in geography if row[2] == "040")
counties = {row[9]: int(row[90]) for row in geography if row[2] == "050"}
towns = {row[9]: (int(row[90]), int(row[91])) for row in geography if row[2] == "060"}
with (raw / "crosswalk.txt").open(encoding="utf-8-sig", newline="") as source:
    crosswalk = [row for row in csv.reader(source, delimiter="|") if row and row[0] == "09"]
multiplicity = Counter(row[6] for row in crosswalk)
assert set(multiplicity) == set(towns) and len(crosswalk) == 174
assert len(towns) == 173 and sum(population > 0 for population, _ in towns.values()) == 169
assert {key: count for key, count in multiplicity.items() if count > 1} == {"0900100000": 2}
assert towns["0900100000"] == (0, 0)

regions, housing, region_names = Counter(), Counter(), {}
for row in crosswalk:
    region, name, town = row[0] + row[3], row[4], row[6]
    population, housing_units = towns[town]
    regions[region] += population
    housing[region] += housing_units
    region_names[region] = name.removesuffix(" Planning Region")
assert len(counties) == 8 and len(regions) == 9
assert state == sum(counties.values()) == sum(regions.values()) == 3_605_944

notice = ElementTree.parse(raw / "fr-notice.xml")
published, = (table for table in notice.iter("GPOTABLE")
              if table.findtext("TTITLE", "").startswith("Table 1"))
assert {region_names[key]: (regions[key], housing[key]) for key in regions} == {
    cells[0].text: tuple(int(cell.text.replace(",", "")) for cell in cells[1:])
    for row in published.findall("ROW") if (cells := row.findall("ENT"))
}


def share(areas, keys):
    return 100 * Fraction(sum(areas[key] for key in keys), state)


def pairs_at_24_percent(areas):
    return [pair for pair in combinations(sorted(areas), 2)
            if Fraction(47, 2) <= share(areas, pair) < Fraction(49, 2)]


assert pairs_at_24_percent(counties) == []
assert pairs_at_24_percent(regions) == [("09170", "09180")]
for areas, keys, expected in [(regions, ("09170", "09180"), 850_917),
                              (counties, ("09007", "09009"), 1_029_080),
                              (regions, ("09130", "09140", "09170"), 1_195_088)]:
    total = sum(areas[key] for key in keys)
    assert total == expected
    print(keys, total, f"{float(share(areas, keys)):.4f}%")
```
