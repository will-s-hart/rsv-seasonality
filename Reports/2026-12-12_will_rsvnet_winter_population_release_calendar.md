# County population releases during the 2018–19 RSV-NET winter

12 December 2026 · Starting main [`8add2130cda8834997253a3f27f70b8c2839ba5b`](https://github.com/will-s-hart/rsv-seasonality/commit/8add2130cda8834997253a3f27f70b8c2839ba5b) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The public NCHS estimate for July 2017 was available throughout the 29-week comparison window. Census published its July 2018 county totals before the last two Saturdays and published the corresponding county age estimates in June. The July 2018 NCHS age estimates followed the Census age release by five days. In all three states, the county totals and standard age bands agree between Census and NCHS for each tested vintage and July date. These dates establish public availability of the checked releases. The population files and effective county rosters used for the federal weekly RSV-NET series still require confirmation. [Common-winter timing protocol](../notes/audits/rsvnet-common-winter-protocol.md) · [NCHS release catalogue](https://www.cdc.gov/nchs/nvss/bridged_race/data_documentation.htm#Vintage2017)

## Availability at the week-ending dates

A release counts as available for a Saturday if its public release date is on or before that day. This documents availability at the week end. A forecast issued at an earlier time needs the corresponding forecast origin.

| Public release | Release date | Comparison Saturdays on or after the release |
| --- | --- | ---: |
| Census Vintage 2017 county characteristics, July 2017 | [21 June 2018](https://www.census.gov/newsroom/press-releases/2018/popest-characteristics.html) | 29 |
| NCHS Vintage 2017 bridged-race county estimates, July 2017 | [27 June 2018](https://www.cdc.gov/nchs/nvss/bridged_race/data_documentation.htm#Vintage2017) | 29 |
| Census Vintage 2018 county totals, including July 2018 | [18 April 2019](https://www.census.gov/newsroom/press-releases/2019/estimates-county-metro.html) | 2 |
| Census Vintage 2018 county characteristics, including July 2018 | [20 June 2019](https://www.census.gov/newsroom/press-releases/2019/estimates-characteristics.html) | 0 |
| NCHS Vintage 2018 bridged-race county estimates, including July 2018 | [25 June 2019](https://www.cdc.gov/nchs/nvss/bridged_race/data_documentation.htm#Vintage2018) | 0 |

The two Saturdays with the April totals available are 20 and 27 April 2019. The April notice says county age tables would follow. The June NCHS release includes both the first checked July 2018 estimate and a revision to the July 2017 estimate. In retrospective CDC studies, the 2018–19 pediatric denominators come from NCHS Vintage 2020, released in September 2021. Public availability of an earlier estimate provides a control for an as-of comparison. The retrospective data release can use a later vintage. [Census April notice](https://www.census.gov/newsroom/press-releases/2019/estimates-county-metro.html) · [NCHS Vintage 2018](https://www.cdc.gov/nchs/nvss/bridged_race/data_documentation.htm#Vintage2018) · [CDC pediatric methods](https://www.cdc.gov/mmwr/volumes/74/wr/mm7416a1.htm) · [NCHS Vintage 2020](https://www.cdc.gov/nchs/nvss/bridged_race/data_documentation.htm#Vintage2020)

## Population controls on the documented local footprints

The rows use the two-county Connecticut, five-county Michigan and seven-county Minnesota candidate footprints in the historical audit. The three vintage and reference-date combinations show the effect of a same-date revision separately from the July 2017 to July 2018 change. [Footprint evidence and GEOIDs](../notes/audits/rsvnet-historical-catchment.md#local-footprints-supported-by-historical-records)

| NCHS vintage and July estimate | Footprint | All ages | 18 and older | 0–17 | 0–4 |
| --- | --- | ---: | ---: | ---: | ---: |
| 2017, July 2017 | Connecticut | 1,023,845 | 819,239 | 204,606 | 51,446 |
| | Michigan | 1,252,668 | 992,949 | 259,719 | 68,965 |
| | Minnesota | 3,077,416 | 2,354,757 | 722,659 | 202,038 |
| 2018, revised July 2017 | Connecticut | 1,020,649 | 816,296 | 204,353 | 51,311 |
| | Michigan | 1,257,234 | 996,252 | 260,982 | 69,142 |
| | Minnesota | 3,069,548 | 2,347,409 | 722,139 | 201,750 |
| 2018, July 2018 | Connecticut | 1,020,302 | 818,479 | 201,823 | 50,889 |
| | Michigan | 1,259,748 | 1,000,392 | 259,356 | 69,000 |
| | Minnesota | 3,099,007 | 2,374,332 | 724,675 | 201,824 |

Minnesota’s same-date revision reduces the adult count by 7,348 and the count aged 0–4 by 288. Updating the revised July 2017 estimate to July 2018 in the same vintage raises those counts by 26,923 and 74, respectively. Michigan’s age 0–4 count rises by 177 at the same date and falls by 142 when advancing the reference date within Vintage 2018. Date and vintage can affect the direction of a comparison. On a fixed roster, a constant positive denominator for all weeks preserves the ordering of the weekly rates. A change inside the winter would require its effective date to interpret the timing comparison. [Prespecified timing comparison](../notes/audits/rsvnet-common-winter-protocol.md)

Will can request the population reference date, file vintage, effective dates and count with each site and age roster, together with any retrospective restatement of a denominator used in the original winter. The prespecified evaluation still uses the published site labels and reserves the held 29 weeks. This audit used population files and release notices. [RESP-NET catalogue and contact](https://data.cdc.gov/api/views/29hc-w46k)

## Source pins and replay

The three NCHS single-year archives each contain 4,323,392 records. The US totals reproduce the official 2017 and 2018 layouts. Across 178 counties and the three checked vintage and reference-date combinations, all 534 all-age control records and all 10,146 county age cells agree between the NCHS fixed-width data, the Census county totals and characteristics as applicable. The Census age cross-check uses the all-age row and 18 age bands, so the 0–17 and adult split comes from the NCHS single-year ages. A separate `unzip` and AWK read reproduced all 36 footprint totals. [NCHS Vintage 2017 layout, pp. 11–12](https://www.cdc.gov/nchs/data/nvss/bridged_race/Documentation_bridge_postcenv2017.pdf) · [NCHS Vintage 2018 layout, pp. 11–13](https://www.cdc.gov/nchs/nvss/bridged_race/Documentation-Bridged-PostcenV2018.pdf) · [Census characteristics layout](https://www2.census.gov/programs-surveys/popest/technical-documentation/file-layouts/2010-2018/cc-est2018-alldata.pdf)

Download the public files below into a local ignored directory. The release notices in the availability table and the NCHS catalogue give the published dates. The current FTP modification dates for the two Vintage 2018 ZIPs are 8 May 2024. Use the catalogue’s release dates for historical availability. The three NCHS archives and eight Census files were retrieved on 12 December 2026. Their SHA-256 digests identify the checked bytes.

| Filename and source | SHA-256 |
| --- | --- |
| [`nchs2017.zip`](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Datasets/NVSS/bridgepop/2017/pcen_v2017_y17.txt.zip) | `ff7282b0ada19dd2ad1db3fdadfbff18b6223411620abd74e28bc9ee8c79f825` |
| [`nchs2018-y17.zip`](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/nvss/bridged_race/pcen_v2018_y17.txt.zip) | `d54109f9e1449ef9773510eb47a250ecd855fc471cc752eb468057edd5bcad04` |
| [`nchs2018.zip`](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/nvss/bridged_race/pcen_v2018_y18.txt.zip) | `f76b4614a91a59cc6cf919bab4e8f21d619a477458af621f8b045a9301392a03` |
| [`county-all-2017.csv`](https://www2.census.gov/programs-surveys/popest/datasets/2010-2017/counties/totals/co-est2017-alldata.csv) | `2fe7b96731d62def805de3616fcdbf30be008c17aefa12de751e0f04136f818b` |
| [`county-all-2018.csv`](https://www2.census.gov/programs-surveys/popest/datasets/2010-2018/counties/totals/co-est2018-alldata.csv) | `53735dd399c4b2bf667e82e5f5605146286bf0e486d43e897a83fe1b05eb802d` |
| [`county-age-2017-09.csv`](https://www2.census.gov/programs-surveys/popest/datasets/2010-2017/counties/asrh/cc-est2017-alldata-09.csv) | `8c49e12cc2e7b37e51aae35db76cbbed0e7668b802ba0f2eb9e8904470a69ae5` |
| [`county-age-2017-26.csv`](https://www2.census.gov/programs-surveys/popest/datasets/2010-2017/counties/asrh/cc-est2017-alldata-26.csv) | `b54be30cc6988787f461741fa73a07e816e4caaf7ddedfd9650b5c1369210928` |
| [`county-age-2017-27.csv`](https://www2.census.gov/programs-surveys/popest/datasets/2010-2017/counties/asrh/cc-est2017-alldata-27.csv) | `d3a53a618fbcbf60c82b6fd9cc09361f6fddca7244183a90954000b0f2628b50` |
| [`county-age-2018-09.csv`](https://www2.census.gov/programs-surveys/popest/datasets/2010-2018/counties/asrh/cc-est2018-alldata-09.csv) | `205cf53b34b16829bdb72598a76ee3fe6ac9a156289b7360029710718672397f` |
| [`county-age-2018-26.csv`](https://www2.census.gov/programs-surveys/popest/datasets/2010-2018/counties/asrh/cc-est2018-alldata-26.csv) | `d8ea641ddc92c634189c4fd4a084d0b5ef36bf322b79c64a57d6f7e81beb1e69` |
| [`county-age-2018-27.csv`](https://www2.census.gov/programs-surveys/popest/datasets/2010-2018/counties/asrh/cc-est2018-alldata-27.csv) | `0173fbdd514c1ed844e43bbe7b1d3cb84be7efe9eb5ebb8c9f59cf6650c26326` |

After verifying the hashes, save the following Python replay and pass the directory with the original files as its first argument. The Census layout maps year code 10 to July 2017 and code 11 to July 2018.

```python
from collections import defaultdict
import csv
from datetime import date, timedelta
from pathlib import Path
import sys
from zipfile import ZipFile

raw = Path(sys.argv[1])
footprints = {
    "Connecticut": ("09007", "09009"),
    "Michigan": ("26037", "26045", "26049", "26065", "26161"),
    "Minnesota": ("27003", "27019", "27037", "27053", "27123", "27139", "27163"),
}
states = {"09": 8, "26": 83, "27": 87}
releases = (
    (2017, 2017, "nchs2017.zip", 325_719_178),
    (2018, 2017, "nchs2018-y17.zip", 325_147_121),
    (2018, 2018, "nchs2018.zip", 327_167_434),
)
for vintage, year, name, expected_us in releases:
    ages = defaultdict(lambda: [0] * 86)
    population_us = 0
    with ZipFile(raw / name) as archive:
        with archive.open(archive.namelist()[0]) as records:
            for rows, line in enumerate(records, 1):
                assert line[:9] == f"{vintage}{year}7".encode()
                population = int(line[18:26])
                population_us += population
                county = line[9:14].decode()
                if county[:2] in states:
                    ages[county][int(line[14:16])] += population
    assert (rows, population_us) == (4_323_392, expected_us)

    checks = 0
    with (raw / f"county-all-{vintage}.csv").open(encoding="latin-1", newline="") as source:
        all_residents = {
            row["STATE"] + row["COUNTY"]: int(row[f"POPESTIMATE{year}"])
            for row in csv.DictReader(source)
            if row["SUMLEV"] == "050" and row["STATE"] in states
        }
    assert all_residents == {county: sum(pop) for county, pop in ages.items()}
    for state, expected_counties in states.items():
        with (raw / f"county-age-{vintage}-{state}.csv").open(
            encoding="latin-1", newline=""
        ) as source:
            rows = [
                (row["STATE"] + row["COUNTY"], int(row["AGEGRP"]), int(row["TOT_POP"]))
                for row in csv.DictReader(source)
                if int(row["YEAR"]) == year - 2007
            ]
        keys = {(county, group) for county, group, _ in rows}
        assert len(keys) == len(rows) == expected_counties * 19
        assert keys == {
            (county, group)
            for county in ages if county.startswith(state)
            for group in range(19)
        }
        for county, group, count in rows:
            lower_age = (group - 1) * 5
            from_nchs = (
                sum(ages[county][lower_age:lower_age + 5]) if group else sum(ages[county])
            )
            assert count == from_nchs, (vintage, year, county, group, count, from_nchs)
            checks += 1
    print(vintage, year, "Census age cells", checks, "Census totals", len(all_residents))
    for site, counties in footprints.items():
        totals = [sum(ages[county][age] for county in counties) for age in range(86)]
        print(vintage, year, site, sum(totals), sum(totals[18:]), sum(totals[:18]), sum(totals[:5]))

last_week = date(2019, 4, 27)
first_week = date(2018, 10, 13)
weeks = [first_week + timedelta(weeks=i) for i in range((last_week - first_week).days // 7 + 1)]
assert len(weeks) == 29 and weeks[-1] == last_week
for released in date(2018, 6, 27), date(2019, 4, 18), date(2019, 6, 20), date(2019, 6, 25):
    print(released, sum(day >= released for day in weeks))
```
