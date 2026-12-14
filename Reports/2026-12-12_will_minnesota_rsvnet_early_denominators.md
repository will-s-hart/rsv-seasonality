# Resident denominators for Minnesota’s first two RSV-NET winters

12 December 2026 · [Starting main](https://github.com/will-s-hart/rsv-seasonality/commit/4d2ffbd2fdb42f5e0afb9dadc4c55dbebe63ddfa) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

Minnesota’s adult hospitalization series supplies the early training and tuning weeks of the RSV-NET timing reference. The most recent publicly released NCHS bridged-race county estimates for both complete October–April windows were one July older than each winter’s opening year. On the documented seven-county Minnesota footprint, these give 2,298,251 adults for the 2016–17 window and 2,317,076 for the 2017–18 window. Three download labels on the current Vintage 2017 catalogue point to older files. The correctly named official files match their national controls. The exact denominator and resident roster applied to the public Minnesota adult rate series remain open. [Prespecified winter calendar](../notes/audits/rsvnet-common-winter-protocol.md#comparison-calendar) · [Minnesota local footprint](../notes/audits/rsvnet-minnesota-catchment.md) · [NCHS historical catalogue](https://www.cdc.gov/nchs/nvss/bridged_race/data_documentation.htm#Vintage2017)

## Population available during the winter

| Complete winter Saturdays | Count | Latest July NCHS file available throughout | Same-opening-year July file released |
| --- | ---: | --- | --- |
| 8 October 2016–29 April 2017 | 30 | July 2015, Vintage 2015, released 28 June 2016 | July 2016, Vintage 2016, 26 June 2017 |
| 7 October 2017–28 April 2018 | 30 | July 2016, Vintage 2016, released 26 June 2017 | July 2017, Vintage 2017, 27 June 2018 |

The earliest Minnesota series in the public export measures adults aged 18 and older. MDH’s 2018 conference abstract identifies active CDC EIP surveillance in the Minneapolis–St. Paul metro in both seasons and describes 23 catchment hospitals serving adults. Eight of those hospitals offered respiratory virus panels in 2016–17 and 2017–18. The separate federal congestive heart failure (CHF) study uses pooled RSV-NET records from 2015–16 and 2016–17 and specifies projected county populations for 2016 and 2017, citing the 2010 Census. Its named seven sites span 35 counties across the two seasons. These historical methods and the public release chronology establish different scopes for the same period. Will can ask RESP-NET to identify the denominator source used for the Minnesota dashboard retrospectively, including its exact file, age count, county roster and first and last effective weeks. [MDH adult surveillance abstract, Methods and Results](https://pmc.ncbi.nlm.nih.gov/articles/PMC6254302/) · [Federal CHF study, Methods](https://journals.plos.org/plosone/article?id=10.1371/journal.pone.0264890#sec006) · [Public RSV-NET catalogue](https://data.cdc.gov/api/views/29hc-w46k)

## Recovered Vintage 2017 files

The NCHS page labels three downloadable text files as Vintage 2017 and reports the 27 June 2018 release. The URLs currently serve the following records. The two Vintage 2017 single-year files on the CDC FTP archive both contain 4,323,392 rows. Their county, age, race-sex, origin and count projections match the corresponding columns of the correctly named multi-year Vintage 2017 archive. The same check matched the two Vintage 2016 projections to the years actually encoded by the linked files. [NCHS Vintage 2017 download section](https://www.cdc.gov/nchs/nvss/bridged_race/data_documentation.htm#Vintage2017) · [Vintage 2017 documentation, pp. 12–15](https://www.cdc.gov/nchs/data/nvss/bridged_race/Documentation_bridge_postcenv2017.pdf)

| Text label | Actually linked | Recorded reference date or coverage | US count in linked file | US count for intended final or single date |
| --- | --- | --- | ---: | ---: |
| `pcen_v2017_y1017.txt.zip` | `pcen_v2016_y1016.txt.zip` | April 2010 through July 2016 | 323,127,513 | 325,719,178 |
| `pcen_v2017_y17.txt.zip` | `pcen_v2016_y16.txt.zip` | July 2016 | 323,127,513 | 325,719,178 |
| `pcen_v2017_y16.txt.zip` | `pcen_v2016_y14.txt.zip` | July 2014 | 318,563,456 | 323,405,935 |

On the seven-county footprint, the July 2017 label would understate the corresponding adult population by 37,681 (1.60%). The July 2016 label would understate it by 52,514 (2.26%). The intended Vintage 2017 county estimates are separately identifiable through their internal year and vintage fields and their official controls. NCHS can correct the catalogue links. [Official Vintage 2017 documentation](https://www.cdc.gov/nchs/data/nvss/bridged_race/Documentation_bridge_postcenv2017.pdf) · [Official Vintage 2016 documentation](https://www.cdc.gov/nchs/nvss/bridged_race/documentation_bridge_postcenv2016.pdf)

## Resident counts on the documented seven counties

The fixed footprint is Anoka, Carver, Dakota, Hennepin, Ramsey, Scott and Washington. For July 2016 the candidate adult counts span 6,728 across the checked vintages. For July 2017 they span 8,127. The counts characterize the candidate residence geography. Use the season and site labels for the early adult context while RESP-NET confirms its geography and applied denominator. Keep the separate 2018–19 timing comparison at the prespecified 29 complete held weeks. This audit used public geography, publication and population evidence. [Minnesota catchment audit](../notes/audits/rsvnet-minnesota-catchment.md) · [Common-winter protocol](../notes/audits/rsvnet-common-winter-protocol.md)

| Vintage | July date | Residents | 18+ | 18–49 | 50–64 | 65–74 | 75+ |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 2015 | 2015 | 3,012,117 | 2,298,251 | 1,312,450 | 604,466 | 221,655 | 159,680 |
| 2016 | 2016 | 3,033,634 | 2,317,076 | 1,315,722 | 604,326 | 233,093 | 163,935 |
| 2017 | 2016 | 3,041,096 | 2,323,804 | 1,319,500 | 605,539 | 235,544 | 163,221 |
| 2017 | 2017 | 3,077,416 | 2,354,757 | 1,333,087 | 604,927 | 247,729 | 169,014 |
| 2018 | 2017 | 3,069,548 | 2,347,409 | 1,327,883 | 603,617 | 247,282 | 168,627 |
| 2020 | 2015 | 3,008,659 | 2,295,146 | 1,310,238 | 602,929 | 223,127 | 158,852 |
| 2020 | 2016 | 3,038,851 | 2,320,477 | 1,317,248 | 604,691 | 235,328 | 163,210 |
| 2020 | 2017 | 3,069,482 | 2,346,630 | 1,327,348 | 603,684 | 247,345 | 168,253 |

## Verification and replay

Two NCHS catalogue downloads matched. The text and multi-year layouts, year, vintage and national counts were verified against the official documentation. Census county tables matched 9,918 all-age and age-group cells for the six early input files and 783 all-age, 18+ and 65+ cells for the three Vintage 2020 years. Census’s early five-year age bands overlap the 18-year boundary. The early 18+ figures use the NCHS single-year ages and their independent `unzip` and AWK replay. The AWK calculation also reproduced all other footprint totals, including the linked July 2014 adult control of 2,271,290. Julia 1.11.2 setup and 265 Python fixtures passed. The source files were accessed on 12 December 2026. [Census early file layout](https://www2.census.gov/programs-surveys/popest/technical-documentation/file-layouts/2010-2017/cc-est2017-alldata.pdf) · [Census Vintage 2020 file layout](https://www2.census.gov/programs-surveys/popest/technical-documentation/file-layouts/2010-2020/cc-est2020-agesex.pdf)

Download the inputs under the local names shown into an ignored directory. Verify each file’s SHA-256 before running the replay. The five official NCHS layouts give the fixed-width field positions, US population controls and each population release date. [Vintage 2015](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Datasets/NVSS/bridgepop/2015/documentation_bridge_postcenv2015.pdf) · [Vintage 2016](https://www.cdc.gov/nchs/nvss/bridged_race/documentation_bridge_postcenv2016.pdf) · [Vintage 2017](https://www.cdc.gov/nchs/data/nvss/bridged_race/Documentation_bridge_postcenv2017.pdf) · [Vintage 2018](https://www.cdc.gov/nchs/nvss/bridged_race/Documentation-Bridged-PostcenV2018.pdf) · [Vintage 2020](https://www.cdc.gov/nchs/data/nvss/bridged_race/Documentation-Bridged-PostcenV2020.pdf)

| Input | SHA-256 |
| --- | --- |
| [`v15-15.zip`](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Datasets/NVSS/bridgepop/2015/pcen_v2015_y15_txt.zip) | `b5d4e88fae0353501dd25d1eb29e1153ae6549f696018257c6a7eec259214b82` |
| [`v16-14.zip`](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Datasets/NVSS/bridgepop/2016/pcen_v2016_y14.txt.zip) | `9e1324b8f6e8f3566861ad9b8cf9e4f73a70f8b9cbd323a8ea1cf20a3363b3fc` |
| [`v16-16.zip`](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Datasets/NVSS/bridgepop/2016/pcen_v2016_y16.txt.zip) | `a92469b849bdecf1bb37f5e98026d0d75177e95929a56ff04c150972dd185091` |
| [`v16-all.zip`](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Datasets/NVSS/bridgepop/2016/pcen_v2016_y1016.txt.zip) | `40e93b9c6677c131ad2aea4da17babbc09e1339a75ef3f251d48c5ef70801884` |
| [`v17-16.zip`](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Datasets/NVSS/bridgepop/2017/pcen_v2017_y16.txt.zip) | `320e1a4b6e4945163f43a013eebbb60a089486be50f6a007255e0258767e48e2` |
| [`v17-17.zip`](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Datasets/NVSS/bridgepop/2017/pcen_v2017_y17.txt.zip) | `ff7282b0ada19dd2ad1db3fdadfbff18b6223411620abd74e28bc9ee8c79f825` |
| [`v17-all.zip`](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Datasets/NVSS/bridgepop/2017/pcen_v2017_y1017.txt.zip) | `58b92bfe6fc6c548075e76336028a4aebb8f0830a289b70e0530fde7abb76101` |
| [`v18-17.zip`](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/nvss/bridged_race/pcen_v2018_y17.txt.zip) | `d54109f9e1449ef9773510eb47a250ecd855fc471cc752eb468057edd5bcad04` |
| [`v20-all.zip`](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/nvss/bridged_race/pcen_v2020_y1020_txt.zip) | `ae210ca9fb2ceb61d690381fbc4ad50119144c131fa0b25b802069e7346201e3` |
| [`cc-est2015-alldata-27.csv`](https://www2.census.gov/programs-surveys/popest/datasets/2010-2015/counties/asrh/cc-est2015-alldata-27.csv) | `27074f66f62daee686bbea32d5c330d88dd6c69fd0dd6b067b829ac0d5a3328e` |
| [`cc-est2016-alldata-27.csv`](https://www2.census.gov/programs-surveys/popest/datasets/2010-2016/counties/asrh/cc-est2016-alldata-27.csv) | `e9122c29838c94840880a64bfd097983e2a3d5ec35880d1fb16727b5cd02d4a1` |
| [`cc-est2017-alldata-27.csv`](https://www2.census.gov/programs-surveys/popest/datasets/2010-2017/counties/asrh/cc-est2017-alldata-27.csv) | `d3a53a618fbcbf60c82b6fd9cc09361f6fddca7244183a90954000b0f2628b50` |
| [`cc-est2018-alldata-27.csv`](https://www2.census.gov/programs-surveys/popest/datasets/2010-2018/counties/asrh/cc-est2018-alldata-27.csv) | `0173fbdd514c1ed844e43bbe7b1d3cb84be7efe9eb5ebb8c9f59cf6650c26326` |
| [`c2020.csv`](https://www2.census.gov/programs-surveys/popest/datasets/2010-2020/counties/asrh/CC-EST2020-AGESEX-27.csv) | `69ac2db8260f9b4e4a98322b2c0d2755207f1aba53bb8d5b7d8aba1517efedfa` |
| [NCHS catalogue](https://www.cdc.gov/nchs/nvss/bridged_race/data_documentation.htm) | `1ca572c977745bbe7a155d4628469ca45d806c6b126c026a7412dc1ee51e574e` |
| [MDH 2018 adult abstract](https://pmc.ncbi.nlm.nih.gov/articles/PMC6254302/) | `bd0ff76020ae7bda5b39d62b07f8d209e7262b457b33b7a9ff8206e7590d63f0` |
| [Federal CHF study](https://journals.plos.org/plosone/article?id=10.1371/journal.pone.0264890) | `7c323b6761e20ed153389990c23f732245f1363becc3f0bdb9afac01af811c24` |

The Python replay takes the directory containing the source files. The output lists vintage, July year, all residents and the five adult age totals in the table order. It also prints the exact projection digests and verifies the availability dates.

```sh
python3 -B - data/raw/rsvnet <<'PY'
from collections import Counter
from csv import DictReader
from datetime import date, timedelta
from hashlib import sha256
from pathlib import Path
from sys import argv
from zipfile import ZipFile

root = Path(argv[1])
counties = {"003", "019", "037", "053", "123", "139", "163"}
bands = {"all": range(86), "18+": range(18, 86), "18–49": range(18, 50),
         "50–64": range(50, 65), "65–74": range(65, 75), "75+": range(75, 86)}
expected = {
    (2015, 2015): 321_418_820, (2016, 2014): 318_563_456,
    (2016, 2016): 323_127_513, (2017, 2016): 323_405_935,
    (2017, 2017): 325_719_178, (2018, 2017): 325_147_121,
    (2020, 2015): 320_738_994, (2020, 2016): 323_071_755, (2020, 2017): 325_122_128,
}


def read_population(name, vintage, years, single=False):
    totals, pop = Counter(), Counter()
    projections = {year: sha256() for year in years}
    with ZipFile(root / name) as archive:
        member, = archive.namelist()
        with archive.open(member) as source:
            for rows, line in enumerate(source, 1):
                assert line[:4] == str(vintage).encode()
                key = line[9:18] if single else line[4:13]
                if single:
                    year, = years
                    assert line[4:9] == f"{year}7".encode()
                minnesota = key[:2] == b"27"
                if minnesota:
                    county, age = key[2:5].decode(), int(key[5:7])
                for year in years:
                    start = 18 if single else 21 + 8 * (year - 2010)
                    field = line[start:start + 8]
                    population = int(field)
                    totals[year] += population
                    projections[year].update(key + field + b"\n")
                    if minnesota:
                        pop[year, county, age] += population
    assert rows == (4_324_768 if vintage == 2020 else 4_323_392)
    assert totals == {year: expected[vintage, year] for year in years}, (name, totals)
    return pop, {year: digest.hexdigest() for year, digest in projections.items()}


def total(pop, year, county, ages):
    return sum(pop[year, county, age] for age in ages)


projections = {}
early_checks = 0
for vintage, year in ((2015, 2015), (2016, 2014), (2016, 2016), (2017, 2016),
                      (2017, 2017), (2018, 2017)):
    pop, digest = read_population(f"v{vintage % 100}-{year % 100}.zip", vintage, (year,), True)
    projections[vintage, year] = digest[year]
    census = Counter()
    with (root / f"cc-est{vintage}-alldata-27.csv").open(newline="", encoding="latin-1") as source:
        for row in DictReader(source):
            if row["SUMLEV"] != "050" or int(row["YEAR"]) != year - 2007:
                continue
            county, group = row["COUNTY"], int(row["AGEGRP"])
            assert (county, group) not in census
            census[county, group] = int(row["TOT_POP"])
    assert len(census) == 87 * 19
    assert {county for county, _ in census} == {county for _, county, _ in pop}
    for (county, group), value in census.items():
        if group == 0:
            ages = range(86)
        else:
            begin = 5 * (group - 1)
            ages = range(begin, min(86, begin + 5))
        assert total(pop, year, county, ages) == value, (vintage, year, county, group)
        early_checks += 1
    print(vintage, year, *(sum(total(pop, year, c, ages) for c in counties)
                            for ages in bands.values()))

_, digest16 = read_population("v16-all.zip", 2016, (2014, 2016))
_, digest17 = read_population("v17-all.zip", 2017, (2016, 2017))
for vintage, digests in ((2016, digest16), (2017, digest17)):
    for year, digest in digests.items():
        assert digest == projections[vintage, year]
        print("Matched one-year and multi-year projection", vintage, year, digest)

years = (2015, 2016, 2017)
pop, _ = read_population("v20-all.zip", 2020, years)
late_checks = 0
with (root / "c2020.csv").open(newline="", encoding="latin-1") as source:
    for row in DictReader(source):
        year = int(row["YEAR"]) + 2007
        if row["SUMLEV"] != "050" or year not in years:
            continue
        for field, ages in (("POPESTIMATE", range(86)), ("AGE18PLUS_TOT", range(18, 86)),
                            ("AGE65PLUS_TOT", range(65, 86))):
            assert total(pop, year, row["COUNTY"], ages) == int(row[field])
            late_checks += 1
for year in years:
    print(2020, year, *(sum(total(pop, year, c, ages) for c in counties)
                        for ages in bands.values()))
assert early_checks == 9918 and late_checks == 783
print(f"Verified {early_checks + late_checks} Census county-date-age cells.")

releases = {2015: date(2016, 6, 28), 2016: date(2017, 6, 26), 2017: date(2018, 6, 27)}
for season, first, last in ((2016, date(2016, 10, 8), date(2017, 4, 29)),
                            (2017, date(2017, 10, 7), date(2018, 4, 28))):
    weeks = [first + timedelta(weeks=i) for i in range(30)]
    assert weeks[-1] == last
    assert all(max(year for year, release in releases.items() if release <= week) == season - 1
               for week in weeks)
    print(season, first, last, len(weeks), season - 1)
PY
```
