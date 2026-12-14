# Population controls for Michigan and Connecticut in the 2024 RSV-NET map

11 December 2026 · Starting main `50b69589de74d9ca2143550a1480ca4233565767` · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

CDC’s maps list five Michigan counties in both editions, with 13% of state residents in October 2022 and 12% in October 2024. A change in Census estimate vintage alone produces that display change for the five counties named by Michigan’s 2018–19 influenza program. In a separate 2024 check, all residents are the only one of five tested age groups that matches both the Michigan and Connecticut map shares in each of four July population estimates. That joint result assumes the two documented local footprints and a common reference date and age group across the map rows. The federal 2018–19 RSV-NET roster and its age-specific denominators still need direct confirmation. [2022 CDC map](https://web.archive.org/web/20221103012416id_/https://www.cdc.gov/rsv/research/rsv-net-surveillance.json) · [2024 CDC map](https://web.archive.org/web/20241116161901id_/https://www.cdc.gov/rsv/research/rsv-net-surveillance.json) · [Historical catchment audit](../notes/audits/rsvnet-historical-catchment.md)

## The 13% to 12% change with a fixed Michigan footprint

The Michigan June 2019 influenza report names Clinton, Eaton, Genesee, Ingham and Washtenaw. Holding those five counties and their July 1, 2020 reference date fixed, their all-age share rounds to 13% in the 2010-based Vintage 2020 Census county estimates and 12% in the 2020-based Vintage 2021 estimates. The within-vintage July 2021 comparison yields the same rounded 12%. The adult shares round to 13% in all three comparisons. Both publications are evidence for the reference checking exercise. The October 2022 map omits its calculation inputs, so these estimates show how a later all-age display could change with a fixed roster. [Michigan 2018–19 influenza report, p. 4](https://www.michigan.gov/flu/-/media/Project/Websites/mdhhs/Folder3/Folder79/Folder2/Folder179/Folder1/Folder279/MIFF_6719.pdf?hash=AE0B2501737DF6D50C96A65F4FA983A5&rev=a377a68a6dc9403eba8338102816ad17#page=4) · [Census Vintage 2021 release, June 30, 2022](https://www.census.gov/newsroom/press-releases/2022/population-estimates-characteristics.html)

| Census estimates and reference date | All residents in the five counties and statewide | All-resident share | Share among adults |
| --- | ---: | ---: | ---: |
| Vintage 2020, July 2020 | 1,251,777 / 9,966,555 | 12.5598% | 12.7277% |
| Vintage 2021, July 2020 | 1,250,058 / 10,067,664 | 12.4166% | 12.5867% |
| Vintage 2021, July 2021 | 1,246,002 / 10,050,811 | 12.3970% | 12.5630% |

With the July date fixed, the new basis reduces the five-county all-age estimate by 1,719 and increases the state estimate by 101,109. The 0.1432 percentage-point change crosses the 12.5% boundary under ordinary rounding to a whole percent. The five-county counts are a comparison from the state influenza program. The map shares do not identify the membership of the five RSV-NET counties in either edition. [Census 2020 county estimates](https://www2.census.gov/programs-surveys/popest/datasets/2010-2020/counties/totals/co-est2020-alldata.csv) · [Census 2021 county estimates](https://www2.census.gov/programs-surveys/popest/datasets/2020-2021/counties/totals/co-est2021-alldata.csv)

## Joint age check using a Census vintage available before the 2024 map

The Census Bureau released the Vintage 2023 age estimates on June 27, 2024. The November archive preserved the CDC map modified in October 2024. The October map shows 12% for the five Michigan counties and 33% for three Connecticut areas. The Connecticut DPH guidance updated in May 2025 names Lower Connecticut River Valley `09130`, Naugatuck Valley `09140` and South Central `09170` for Yale’s enhanced surveillance of RSV, influenza and COVID-19 hospitalizations. The Connecticut calculation here uses those three named regions as a candidate footprint for the map. [Census Vintage 2023 release, June 27, 2024](https://www.census.gov/newsroom/press-releases/2024/population-estimates-characteristics.html) · [2024 CDC map](https://web.archive.org/web/20241116161901id_/https://www.cdc.gov/rsv/research/rsv-net-surveillance.json) · [Connecticut DPH enhanced surveillance guidance](https://portal.ct.gov/dph/epidemiology-and-emerging-infections/ridrm-rvd) · [Census planning-region names and identifiers](https://www.federalregister.gov/documents/2022/06/06/2022-12063/change-to-county-equivalents-in-the-state-of-connecticut)

| Age group in July 2023 | Michigan’s five counties | Rounds to 12% | Connecticut’s three planning regions | Rounds to 33% |
| --- | ---: | :---: | ---: | :---: |
| All residents | 12.3563% | Yes | 33.1889% | Yes |
| 0–4 | 11.6942% | Yes | 32.3546% | No |
| 0–17 | 11.7287% | Yes | 31.9630% | No |
| 18 and older | 12.5235% | No | 33.4951% | Yes |
| 65 and older | 11.3789% | No | 34.6485% | No |

The adult share changes which row passes in the four checked July estimates. In July 2021, the Michigan adult share is 12.3811% and meets its bound, while Connecticut’s 33.5184% falls outside its bound. In July 2023, the Michigan share is 12.5235% and falls outside its bound, while Connecticut’s 33.4951% meets it. All residents pass in both states for each of July 2020, 2021, 2022 and 2023. The replay uses exact fractions at the 12.5% and 33.5% boundaries. [Michigan Census age file](https://www2.census.gov/programs-surveys/popest/datasets/2020-2023/counties/asrh/cc-est2023-agesex-26.csv) · [Connecticut Census age file](https://www2.census.gov/programs-surveys/popest/datasets/2020-2023/counties/asrh/cc-est2023-agesex-09.csv)

Michigan’s influenza guidance updated in September 2025 includes Livingston County `26093`. Adding it to the five-county candidate gives a six-county geography and raises the July 2023 all-resident share from 12.3563% to 14.3166%. Each of the five tested age bands for that larger footprint exceeds the 12% upper rounding bound on all four July dates. This rules out the literal six-county influenza roster as a reconstruction of the five-county map row under these population controls. [Michigan FluSurv-NET guidance](https://www.michigan.gov/flu/surveillance/michigan-influenza-hospitalization-surveillance-project-ihsp)

Will can ask CDC whether the 2024 shares use all residents, which population vintage and date they use, and which county or planning-region identifiers its Michigan and Connecticut numerators include. For the 2018–19 series, Will can separately request from CDC and the state partners the effective residence roster, contributing hospitals and published denominator definition and count for each age group. The 2024 result concerns a later map and the 29 held rate weeks remain reserved. [CDC dataset and provider contact](https://data.cdc.gov/api/views/29hc-w46k) · [Common-winter protocol](../notes/audits/rsvnet-common-winter-protocol.md)

## Source pins and replay

Retrieved December 11, 2026. Both map downloads match the earlier archived checks. The replay compares 75 shares using exact rational arithmetic and checks the age file’s all-resident figures against the corresponding county totals in 617 county-date cells. It also checks that the county totals sum to each published all-resident state total. An independent SQLite aggregation agrees with all 75 age-group numerator and denominator pairs and their rounding decisions. The comparison addresses population geography and does not read hospitalization rates. [Earlier map audit](2026-12-10_will_rsvnet_archived_catchment_maps.md) · [Earlier Midwest age checks](2026-12-11_will_rsvnet_midwest_map_age_universes.md)

| File for the replay | Source | SHA-256 |
| --- | --- | --- |
| `map-2022.body` | [CDC map, 3 November 2022 archive](https://web.archive.org/web/20221103012416id_/https://www.cdc.gov/rsv/research/rsv-net-surveillance.json) | `cbe1c9154dc85b2ce4be5983ff6205f225ed16be61bb5092b6ef97d78b1f2bd3` |
| `map-2024.body` | [CDC map, 16 November 2024 archive](https://web.archive.org/web/20241116161901id_/https://www.cdc.gov/rsv/research/rsv-net-surveillance.json) | `cc7eb88a8c598fa60553521a3c4e6064dffac66ce2200d56f84eabdf3f76ffb1` |
| `mi-age-2020.csv` | [Census Vintage 2020 Michigan age estimates](https://www2.census.gov/programs-surveys/popest/datasets/2010-2020/counties/asrh/CC-EST2020-AGESEX-26.csv) | `ace7272affb48f3bbe6e2c974a9c27d77f32cc8eafacddb9d71973d97cf93472` |
| `mi-age-2021.csv` | [Census Vintage 2021 Michigan age estimates](https://www2.census.gov/programs-surveys/popest/datasets/2020-2021/counties/asrh/cc-est2021-agesex-26.csv) | `77132e20145c02336d4c2a80c278fd3f6cd0e8713751aed8963ef1c9c1975257` |
| `mi-age-2023.csv` | [Census Vintage 2023 Michigan age estimates](https://www2.census.gov/programs-surveys/popest/datasets/2020-2023/counties/asrh/cc-est2023-agesex-26.csv) | `5615387ddeae639b93639eee6a240d6f599588af04daffb472660ee507bf4888` |
| `ct-age-2023.csv` | [Census Vintage 2023 Connecticut age estimates](https://www2.census.gov/programs-surveys/popest/datasets/2020-2023/counties/asrh/cc-est2023-agesex-09.csv) | `c3642e97dc16b88421c353e29904b10d5417331a9cce1e96f8de677a6917ab21` |
| `totals-2020.csv` | [Census Vintage 2020 county and state totals](https://www2.census.gov/programs-surveys/popest/datasets/2010-2020/counties/totals/co-est2020-alldata.csv) | `983708e1b68c8e7c4ecbef4d45137bea34ee286abe07662ccc0d6dfc6411fe83` |
| `totals-2021.csv` | [Census Vintage 2021 county and state totals](https://www2.census.gov/programs-surveys/popest/datasets/2020-2021/counties/totals/co-est2021-alldata.csv) | `684883133405a88edbd43156382ccd7771fe1d6608b7ea1b992cb28bb6d31c83` |
| `totals-2023.csv` | [Census Vintage 2023 county and state totals](https://www2.census.gov/programs-surveys/popest/datasets/2020-2023/counties/totals/co-est2023-alldata.csv) | `38dd59c70ef8067a3d476b6f5039e60f288e2d492015525ba9711faffd12c418` |

Save the nine files under the indicated names in ignored `data/raw/rsvnet/`. For the archived map files, `curl -fSL` saves the original payload. Run this replay from the repository root.

```sh
python3 -B - data/raw/rsvnet <<'PY'
import csv
from fractions import Fraction
from gzip import decompress
from hashlib import sha256
import json
from pathlib import Path
import sys

raw = Path(sys.argv[1])
pins = {
    "map-2022.body": "cbe1c9154dc85b2ce4be5983ff6205f225ed16be61bb5092b6ef97d78b1f2bd3",
    "map-2024.body": "cc7eb88a8c598fa60553521a3c4e6064dffac66ce2200d56f84eabdf3f76ffb1",
    "mi-age-2020.csv": "ace7272affb48f3bbe6e2c974a9c27d77f32cc8eafacddb9d71973d97cf93472",
    "mi-age-2021.csv": "77132e20145c02336d4c2a80c278fd3f6cd0e8713751aed8963ef1c9c1975257",
    "mi-age-2023.csv": "5615387ddeae639b93639eee6a240d6f599588af04daffb472660ee507bf4888",
    "ct-age-2023.csv": "c3642e97dc16b88421c353e29904b10d5417331a9cce1e96f8de677a6917ab21",
    "totals-2020.csv": "983708e1b68c8e7c4ecbef4d45137bea34ee286abe07662ccc0d6dfc6411fe83",
    "totals-2021.csv": "684883133405a88edbd43156382ccd7771fe1d6608b7ea1b992cb28bb6d31c83",
    "totals-2023.csv": "38dd59c70ef8067a3d476b6f5039e60f288e2d492015525ba9711faffd12c418",
}
for filename, digest in pins.items():
    assert sha256((raw / filename).read_bytes()).hexdigest() == digest, filename


def map_rows(filename):
    payload = (raw / filename).read_bytes()
    if payload.startswith(b"\x1f\x8b"):
        payload = decompress(payload)
    parsed = json.loads(payload)
    assert parsed["columns"]["additionalColumn1"]["label"] == "% of State Population"
    return {
        row["State"]: (int(row["Number of Counties Reporting "]), int(row["Participation Rates"]))
        for row in parsed["data"]
    }


def csv_rows(filename):
    with (raw / filename).open(encoding="latin-1", newline="") as handle:
        yield from csv.DictReader(handle)


def county_counts(state, vintage, year, source_year):
    prefix = {"MI": "mi", "CT": "ct"}[state]
    state_code = {"MI": "26", "CT": "09"}[state]
    counts = {}
    for row in csv_rows(f"{prefix}-age-{vintage}.csv"):
        if row["SUMLEV"] != "050" or row["YEAR"] != source_year:
            continue
        total, young, adult, older = (
            int(row[field]) for field in ("POPESTIMATE", "AGE04_TOT", "AGE18PLUS_TOT", "AGE65PLUS_TOT")
        )
        children = sum(int(row[field]) for field in ("UNDER5_TOT", "AGE513_TOT", "AGE1417_TOT"))
        assert young == int(row["UNDER5_TOT"]) and total == adult + children
        assert row["STATE"] == state_code and row["COUNTY"] not in counts
        counts[row["COUNTY"]] = (total, young, children, adult, older)

    all_ages = f"POPESTIMATE{year}"
    total_rows = [row for row in csv_rows(f"totals-{vintage}.csv") if row["STATE"] == state_code]
    county_totals = {row["COUNTY"]: int(row[all_ages]) for row in total_rows if row["SUMLEV"] == "050"}
    state_total, = (int(row[all_ages]) for row in total_rows if row["SUMLEV"] == "040")
    assert len(counts) == {"MI": 83, "CT": 9}[state]
    assert {code: row[0] for code, row in counts.items()} == county_totals
    assert sum(county_totals.values()) == state_total
    return counts


def compare(counts, footprint, displayed):
    county_sum = tuple(map(sum, zip(*(counts[code] for code in footprint))))
    state_sum = tuple(map(sum, zip(*counts.values())))
    shares = tuple(Fraction(100 * n, d) for n, d in zip(county_sum, state_sum))
    matches = {
        age for age, share in zip(ages, shares)
        if Fraction(2 * displayed - 1, 2) <= share < Fraction(2 * displayed + 1, 2)
    }
    print(county_sum, state_sum, [f"{float(share):.6f}" for share in shares], sorted(matches))
    return matches


early, late = map_rows("map-2022.body"), map_rows("map-2024.body")
assert early["MI"] == (5, 13) and late["MI"] == (5, 12) and late["CT"] == (3, 33)
ages = ("all", "0–4", "0–17", "18+", "65+")
michigan = ("037", "045", "049", "065", "161")
connecticut = ("130", "140", "170")

for vintage, year, source_year in ((2020, 2020, "14"), (2021, 2020, "2"), (2021, 2021, "3")):
    print("MI", vintage, year, end=" ")
    matches = compare(county_counts("MI", vintage, year, source_year), michigan, early["MI"][1])
    assert matches == ({"all", "18+"} if vintage == 2020 else {"18+"})

for year in range(2020, 2024):
    mi_counts = county_counts("MI", 2023, year, str(year - 2018))
    ct_counts = county_counts("CT", 2023, year, str(year - 2018))
    print("MI", 2023, year, end=" ")
    mi_matches = compare(mi_counts, michigan, late["MI"][1])
    print("CT", 2023, year, end=" ")
    ct_matches = compare(ct_counts, connecticut, late["CT"][1])
    assert mi_matches & ct_matches == {"all"}
    print("MI with Livingston", 2023, year, end=" ")
    assert not compare(mi_counts, (*michigan, "093"), late["MI"][1])
PY
```
