# Reference year and vintage in the RSV-NET winter denominators

11 December 2026 · [Starting main `a29aefd39d52a9c265b29d4e2c62985791ca7fe6`](https://github.com/will-s-hart/rsv-seasonality/commit/a29aefd39d52a9c265b29d4e2c62985791ca7fe6) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

CDC's archived July and December 2024 methods assign National Center for Health Statistics (NCHS) bridged-race population estimates to seasons before 2020–21. They specify the unbridged Census Vintage 2020–2022 Special Tabulation from 2020–21. The current methods retain the season boundary and describe the later source as unbridged Census estimates. The pediatric retrospective study explicitly names NCHS Vintage 2020 for its historical analysis. The public dashboard methods give the source family for 2018–19 and leave the exact reference year and file vintage for each state and age series to confirm. [July 2024 methods](https://web.archive.org/web/20240712214507id_/https://www.cdc.gov/rsv/php/surveillance/rsv-net.html) · [December 2024 methods](https://web.archive.org/web/20241214015712id_/https://www.cdc.gov/rsv/php/surveillance/rsv-net.html) · [Current methods](https://www.cdc.gov/rsv/php/surveillance/rsv-net.html) · [Pediatric methods](https://www.cdc.gov/mmwr/volumes/74/wr/mm7416a1.htm#methods)

## Verify the July 2018 source before using it

The NCHS catalogue entry labeled `pcen_v2018_y18.txt.zip` links to the Vintage 2017 July 2017 archive. Its 4,323,392 records carry vintage and year `2017` and month `7`, with 325,719,178 residents. The correctly named July 2018 archive at the official CDC FTP location carries vintage and year `2018` and month `7`, with 327,167,434 residents. All 4,323,392 keys and counts agree with the July 2018 column of the Vintage 2018 multi-year archive in file order. Each national sum matches its NCHS documentation. The linked and correct ZIPs contain the same number of records, so a row-count check alone misses the mislabeled download. [Catalogue label and link](https://www.cdc.gov/nchs/nvss/bridged_race/data_documentation.htm#Vintage2018) · [Linked 2017 archive](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Datasets/NVSS/bridgepop/2017/pcen_v2017_y17.txt.zip) · [Verified 2018 archive](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/nvss/bridged_race/pcen_v2018_y18.txt.zip) · [2017 documentation](https://www.cdc.gov/nchs/data/nvss/bridged_race/Documentation_bridge_postcenv2017.pdf) · [2018 documentation](https://www.cdc.gov/nchs/nvss/bridged_race/Documentation-Bridged-PostcenV2018.pdf)

## Resident counts on the candidate local footprints

The table holds the candidate counties fixed while changing the population estimate date or vintage. Existing audits document the local Connecticut and Michigan influenza rosters and the Minnesota pediatric RSV footprint. The federal 2018–19 RSV-NET state labels still need their effective residence rosters by age. Previous Census checks compared the candidate footprints with map shares. These NCHS counts give same-source population controls for the three sites and four age groups of the winter comparison. [Candidate county identifiers and audit](../notes/audits/rsvnet-historical-catchment.md#local-footprints-supported-by-historical-records) · [Existing Midwest map controls](2026-12-11_will_rsvnet_midwest_map_age_universes.md) · [Existing Connecticut map controls](2026-12-11_will_rsvnet_connecticut_age_denominator_controls.md) · [Common-winter protocol](../notes/audits/rsvnet-common-winter-protocol.md)

| NCHS vintage | July estimate | Local footprint | All ages | Ages 18+ | Ages 0–17 | Ages 0–4 |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| 2018 | 2018 | Connecticut | 1,020,302 | 818,479 | 201,823 | 50,889 |
| 2018 | 2018 | Michigan | 1,259,748 | 1,000,392 | 259,356 | 69,000 |
| 2018 | 2018 | Minnesota | 3,099,007 | 2,374,332 | 724,675 | 201,824 |
| 2019 | 2018 | Connecticut | 1,019,841 | 818,167 | 201,674 | 50,932 |
| 2019 | 2018 | Michigan | 1,256,712 | 998,382 | 258,330 | 68,581 |
| 2019 | 2018 | Minnesota | 3,094,901 | 2,370,618 | 724,283 | 201,293 |
| 2020 | 2018 | Connecticut | 1,019,948 | 818,221 | 201,727 | 51,002 |
| 2020 | 2018 | Michigan | 1,257,354 | 998,846 | 258,508 | 68,736 |
| 2020 | 2018 | Minnesota | 3,096,310 | 2,371,568 | 724,742 | 201,307 |
| 2019 | 2019 | Connecticut | 1,017,193 | 817,917 | 199,276 | 50,413 |
| 2019 | 2019 | Michigan | 1,255,683 | 999,614 | 256,069 | 67,846 |
| 2019 | 2019 | Minnesota | 3,118,648 | 2,394,012 | 724,636 | 199,191 |
| 2020 | 2019 | Connecticut | 1,016,356 | 817,096 | 199,260 | 50,497 |
| 2020 | 2019 | Michigan | 1,255,104 | 998,947 | 256,157 | 68,010 |
| 2020 | 2019 | Minnesota | 3,118,455 | 2,393,853 | 724,602 | 198,730 |

For ages 0–4, changing the July estimate from 2018 to 2019 within Vintage 2020 lowers the candidate counts by 505 in Connecticut, 726 in Michigan and 2,577 in Minnesota. Those changes are larger than the spread across the tested vintages at either fixed date, whose maxima are 113, 419 and 531, respectively. In the Minnesota footprint, the Vintage 2020 date change raises the adult count by 22,285 (0.94%) as the count for ages 0–4 falls by 1.28%. Published release dates were 25 June 2019, 9 July 2020 and 22 September 2021 for Vintages 2018, 2019 and 2020, respectively. Use the year of the resident estimate and its publication vintage as separate fields when requesting denominators. [NCHS archive and release dates](https://www.cdc.gov/nchs/nvss/bridged_race/data_documentation.htm#Vintage2020)

Will can ask RESP-NET which population year, vintage release and exact denominator applied to each of the four age groups for the three sites, including whether a denominator or residence roster changed during the 29 complete weeks. A constant rescaling within a series preserves its peak ordering. Any midseason change requires the effective week. NCHS can correct the catalogue links labeled for the July 2018 single-year files. These checks used public methods, archive metadata and resident estimates. [CDC public release and contact](https://data.cdc.gov/api/views/29hc-w46k) · [NCHS catalogue](https://www.cdc.gov/nchs/nvss/bridged_race/data_documentation.htm#Vintage2018)

## Source verification and replay

Retrieved 11 December 2026. The multi-year archives reproduced the five July national totals in the official file layouts. Python and a separate `unzip` and AWK calculation agreed on all 60 local age totals. The single-year comparisons checked the fixed-width vintage, year, month, national totals, and projected key and count bytes. The correct July 2018 file and the multi-year July 2018 projection both gave SHA-256 `18b416f470cc3557d21cfd5b6e4b96f434c1df8bd81b7f43f0e7da38e4ad72c4` after writing the county, age, race-sex, origin and count fields in their original order with LF line endings. [Prior Vintage 2020 population cross-check](../notes/audits/rsvnet-historical-catchment.md#reproduce-the-age-specific-controls)

| Input | SHA-256 |
| --- | --- |
| [Vintage 2018 multi-year archive](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/nvss/bridged_race/pcen_v2018_y1018.txt.zip) | `b55f8dab018544bfa73b8d756dcd511f0b9ec4953c3e82cd8b9918573b80ef09` |
| [Vintage 2019 multi-year archive](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/nvss/bridged_race/pcen_v2019_y1019_txt.zip) | `acc04beb5da509f916c8d4391ac2d0f5887e66c8cd107627f7ecb0a407ea4184` |
| [Vintage 2020 multi-year archive](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/nvss/bridged_race/pcen_v2020_y1020_txt.zip) | `ae210ca9fb2ceb61d690381fbc4ad50119144c131fa0b25b802069e7346201e3` |
| [July 2018 single-year archive](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/nvss/bridged_race/pcen_v2018_y18.txt.zip) | `f76b4614a91a59cc6cf919bab4e8f21d619a477458af621f8b045a9301392a03` |
| [July 2017 single-year archive linked from the July 2018 label](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Datasets/NVSS/bridgepop/2017/pcen_v2017_y17.txt.zip) | `ff7282b0ada19dd2ad1db3fdadfbff18b6223411620abd74e28bc9ee8c79f825` |
| [NCHS catalogue HTML](https://www.cdc.gov/nchs/nvss/bridged_race/data_documentation.htm#Vintage2018) | `1ca572c977745bbe7a155d4628469ca45d806c6b126c026a7412dc1ee51e574e` |
| [2018 layout PDF](https://www.cdc.gov/nchs/nvss/bridged_race/Documentation-Bridged-PostcenV2018.pdf) | `0e57c31b647f78fdd49db9d43062b5f53851483d606deeff24d0270cd9330d11` |
| [2019 layout PDF](https://www.cdc.gov/nchs/nvss/bridged_race/Documentation-BridgedPostcenV2019.pdf) | `68aa24bd86c8ceae715a6986d81bb64409b79cbdff9ec64cfeeffa3bc96f7df6` |
| [2020 layout PDF](https://www.cdc.gov/nchs/data/nvss/bridged_race/Documentation-Bridged-PostcenV2020.pdf) | `06b8ca8e7cc18fc5a1a8b63c257160cc47ba72883b623ea2a154745ab6bbeaf6` |
| [2017 layout PDF](https://www.cdc.gov/nchs/data/nvss/bridged_race/Documentation_bridge_postcenv2017.pdf) | `cf565e9f79a55d8b87f8dd9581ade739495d91edd3bdf3f86bc41e514cd2829e` |
| [July 2024 CDC methods capture](https://web.archive.org/web/20240712214507id_/https://www.cdc.gov/rsv/php/surveillance/rsv-net.html) | `31bfe67a28a59522bb0acad59acabad72586b776a81f18b836bf4f4d4f40db2a` |
| [December 2024 CDC methods capture](https://web.archive.org/web/20241214015712id_/https://www.cdc.gov/rsv/php/surveillance/rsv-net.html) | `b9162b9152c7518a93de7b762a3f0d5a020f5b53e42c5ee97d331d1a92898b96` |
| [Current CDC methods](https://www.cdc.gov/rsv/php/surveillance/rsv-net.html) | `d32f384f54dcb060c78fc7f261840d3003b6ebeb26ac3f1a8d2a3a337051e035` |

After verifying the five archive hashes, save the three multi-year ZIPs as `nchs-2018.zip`, `nchs-2019.zip` and `nchs-2020.zip`. Save the linked July 2017 archive as `linked-july-2018.zip` and the direct July 2018 archive as `direct-july-2018.zip`. Run the following Python code with that directory as its only argument.

```python
from collections import Counter
from hashlib import sha256
from pathlib import Path
import sys
from zipfile import ZipFile

source = Path(sys.argv[1])
footprints = {
    "Connecticut": {"09007", "09009"},
    "Michigan": {"26037", "26045", "26049", "26065", "26161"},
    "Minnesota": {"27003", "27019", "27037", "27053", "27123", "27139", "27163"},
}
candidate_counties = set().union(*footprints.values())
controls = {
    2018: (4_323_392, {2018: 327_167_434}),
    2019: (4_323_392, {2018: 326_687_501, 2019: 328_239_523}),
    2020: (4_324_768, {2018: 326_838_199, 2019: 328_329_953}),
}

projection = sha256()
for vintage, (expected_count, expected_national) in controls.items():
    fields = {2018: slice(85, 93), 2019: slice(93, 101)}
    national = Counter()
    local = Counter()
    with ZipFile(source / f"nchs-{vintage}.zip") as archive, archive.open(archive.namelist()[0]) as rows:
        for record_count, line in enumerate(rows, 1):
            assert int(line[:4]) == vintage
            county = line[4:9].decode()
            for year in expected_national:
                population = int(line[fields[year]])
                national[year] += population
                if county in candidate_counties:
                    local[county, year, int(line[9:11])] += population
            if vintage == 2018:
                projection.update(line[4:13] + line[fields[2018]] + b"\n")
    assert record_count == expected_count and national == expected_national
    for year in expected_national:
        for site, counties in footprints.items():
            age = [sum(local[county, year, a] for county in counties) for a in range(86)]
            print("population", vintage, year, site, sum(age), sum(age[18:]), sum(age[:18]), sum(age[:5]))

for label, year, expected_national in (("direct", 2018, 327_167_434), ("linked", 2017, 325_719_178)):
    national = 0
    single_year = sha256()
    with ZipFile(source / f"{label}-july-2018.zip") as archive, archive.open(archive.namelist()[0]) as rows:
        for record_count, line in enumerate(rows, 1):
            assert line[:9] == f"{year}{year}7".encode()
            national += int(line[18:26])
            single_year.update(line[9:26] + b"\n")
    assert record_count == 4_323_392 and national == expected_national
    assert (single_year.digest() == projection.digest()) == (label == "direct")
    print(label, year, national, single_year.hexdigest())
```
