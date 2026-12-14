# Michigan and Minnesota controls for the October 2022 RSV-NET map

11 December 2026 · Starting main `d3e4b3acbc32b9a65b07ad42539b56b4eed84559` · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

Using the documented five-county Michigan and seven-county Minnesota footprints, both all-resident and adult resident shares round to the October 2022 map’s 13% and 55% in July 2018, 2019 and 2020. The ages 0–4, 0–17 and 65-and-older shares fall outside the map’s respective rounding intervals in every checked year. This identifies age definitions compatible with the map under two candidate catchments. The map labels the field “% of State Population” and gives the county totals. It supplies neither county identifiers nor a population reference date or age definition. [Captured CDC map](https://web.archive.org/web/20221103012416id_/https://www.cdc.gov/rsv/research/rsv-net-surveillance.json) · [Earlier all-age map comparison](2026-12-10_will_rsvnet_archived_catchment_maps.md)

| July 2019 population share | Michigan’s five counties | Rounds to 13% | Minnesota’s seven counties | Rounds to 55% |
| --- | ---: | :---: | ---: | :---: |
| All ages | 12.5702% | Yes | 55.2912% | Yes |
| Ages 0–4 | 12.0045% | No | 56.6617% | No |
| Ages 0–17 | 11.9459% | No | 55.6012% | No |
| Ages 18 and older | 12.7409% | Yes | 55.1981% | Yes |
| Ages 65 and older | 11.4443% | No | 48.9690% | No |

The Michigan counties are Clinton, Eaton, Genesee, Ingham and Washtenaw. The June 2019 state report names them for influenza surveillance. The Minnesota counties are Anoka, Carver, Dakota, Hennepin, Ramsey, Scott and Washington. CDC documents them for pediatric RSV hospitalization surveillance from October 2018 through December 2022. The two sources establish different surveillance populations. Will can ask CDC if the map uses a common age definition across states and which population year and county identifiers underlie each row. The separate October 2018–April 2019 RSV-NET comparison still needs the effective federal rosters and populations by age. This audit uses resident populations and map metadata. The held weekly rates remain reserved. [Historical local footprints](../notes/audits/rsvnet-historical-catchment.md#local-footprints-supported-by-historical-records) · [Michigan week 22 report, p. 4](https://www.michigan.gov/flu/-/media/Project/Websites/mdhhs/Folder3/Folder79/Folder2/Folder179/Folder1/Folder279/MIFF_6719.pdf?hash=AE0B2501737DF6D50C96A65F4FA983A5&rev=a377a68a6dc9403eba8338102816ad17#page=4) · [Minnesota pediatric methods](https://www.cdc.gov/mmwr/volumes/72/wr/mm7210a4.htm)

## Verification and replay

The Census and NCHS publications share the Vintage 2020 Census estimate basis. Summing the single-age NCHS records reproduces all three published national totals and agrees with the Census age-and-sex file in all 2,550 age-band, date and county cells for Michigan and Minnesota. The replay computes all 30 map comparisons using exact ratios and the half-percentage-point intervals. The CDC response was gzip encoded and matched the prior decompressed digest. I retrieved the two population CSVs, the NCHS archive and the map capture on 11 December 2026. [Census model and field layout](https://www2.census.gov/programs-surveys/popest/technical-documentation/file-layouts/2010-2020/cc-est2020-agesex.pdf) · [NCHS release and field layout](https://www.cdc.gov/nchs/nvss/bridged_race/data_documentation.htm#Vintage2020)

| Input | SHA-256 |
| --- | --- |
| [Michigan `CC-EST2020-AGESEX-26.csv`](https://www2.census.gov/programs-surveys/popest/datasets/2010-2020/counties/asrh/CC-EST2020-AGESEX-26.csv) | `ace7272affb48f3bbe6e2c974a9c27d77f32cc8eafacddb9d71973d97cf93472` |
| [Minnesota `CC-EST2020-AGESEX-27.csv`](https://www2.census.gov/programs-surveys/popest/datasets/2010-2020/counties/asrh/CC-EST2020-AGESEX-27.csv) | `69ac2db8260f9b4e4a98322b2c0d2755207f1aba53bb8d5b7d8aba1517efedfa` |
| [NCHS `pcen_v2020_y1020_txt.zip`](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/nvss/bridged_race/pcen_v2020_y1020_txt.zip) | `ae210ca9fb2ceb61d690381fbc4ad50119144c131fa0b25b802069e7346201e3` |
| [CDC `map-20221103.json`, decompressed](https://web.archive.org/web/20221103012416id_/https://www.cdc.gov/rsv/research/rsv-net-surveillance.json) | `3a91b45eff0c73e79dbfd13bb98428a96982b5619d81ac0e75977d7c941c9d49` |

Save the files under the shown names in `data/raw/rsvnet/`. The replay accepts either the gzip response or the decoded JSON for the map.

```sh
python3 -B - data/raw/rsvnet <<'PY'
from collections import Counter
from csv import DictReader
from fractions import Fraction
from gzip import decompress
from hashlib import sha256
from json import loads
from pathlib import Path
from sys import argv
from zipfile import ZipFile

raw = Path(argv[1])
pins = {
    "CC-EST2020-AGESEX-26.csv": "ace7272affb48f3bbe6e2c974a9c27d77f32cc8eafacddb9d71973d97cf93472",
    "CC-EST2020-AGESEX-27.csv": "69ac2db8260f9b4e4a98322b2c0d2755207f1aba53bb8d5b7d8aba1517efedfa",
    "pcen_v2020_y1020_txt.zip": "ae210ca9fb2ceb61d690381fbc4ad50119144c131fa0b25b802069e7346201e3",
}
for name, expected in pins.items():
    assert sha256((raw / name).read_bytes()).hexdigest() == expected, name
map_bytes = (raw / "map-20221103.json").read_bytes()
if map_bytes.startswith(b"\x1f\x8b"):
    map_bytes = decompress(map_bytes)
assert sha256(map_bytes).hexdigest() == "3a91b45eff0c73e79dbfd13bb98428a96982b5619d81ac0e75977d7c941c9d49"
payload = loads(map_bytes)
map_rows = {row["State"]: row for row in payload["data"]}
assert payload["columns"]["additionalColumn1"]["label"] == "% of State Population"

rosters = {
    "26": {"26037", "26045", "26049", "26065", "26161"},
    "27": {"27003", "27019", "27037", "27053", "27123", "27139", "27163"},
}
map_codes = {"26": "MI", "27": "MN"}
census_years = {"11": 2018, "12": 2019, "14": 2020}
fields = {2018: slice(85, 93), 2019: slice(93, 101), 2020: slice(101, 109)}
bands = {"all": range(86), "0–4": range(5), "0–17": range(18),
         "18+": range(18, 86), "65+": range(65, 86)}

nchs_by_age = Counter()
national = Counter()
with ZipFile(raw / "pcen_v2020_y1020_txt.zip") as archive:
    with archive.open("pcen_v2020_y1020.txt") as source:
        for line in source:
            county = line[4:9].decode()
            for year, positions in fields.items():
                value = int(line[positions])
                national[year] += value
                if county[:2] in rosters:
                    nchs_by_age[year, county, int(line[9:11])] += value
assert national == {2018: 326_838_199, 2019: 328_329_953, 2020: 329_484_123}

verified = 0
for state, roster in rosters.items():
    source_name = f"CC-EST2020-AGESEX-{state}.csv"
    with (raw / source_name).open(encoding="latin-1", newline="") as source:
        census = {}
        for row in DictReader(source):
            if row["SUMLEV"] != "050" or row["YEAR"] not in census_years:
                continue
            key = census_years[row["YEAR"]], row["STATE"] + row["COUNTY"]
            assert key not in census
            census[key] = {
                "all": int(row["POPESTIMATE"]),
                "0–4": int(row["UNDER5_TOT"]),
                "0–17": sum(int(row[field]) for field in ("UNDER5_TOT", "AGE513_TOT", "AGE1417_TOT")),
                "18+": int(row["AGE18PLUS_TOT"]),
                "65+": int(row["AGE65PLUS_TOT"]),
            }
    nchs_keys = {(year, county) for year, county, _ in nchs_by_age if county.startswith(state)}
    assert set(census) == nchs_keys
    for (year, county), expected in census.items():
        for band, ages in bands.items():
            assert sum(nchs_by_age[year, county, age] for age in ages) == expected[band]
            verified += 1

    archived = map_rows[map_codes[state]]
    assert int(archived["Number of Counties Reporting "]) == len(roster)
    target = int(archived["Participation Rates"])
    for year in fields:
        county_counts = {county: counts for (date, county), counts in census.items() if year == date}
        assert len(county_counts) == {"26": 83, "27": 87}[state]
        for band in bands:
            statewide = sum(row[band] for row in county_counts.values())
            local = sum(county_counts[county][band] for county in roster)
            share = Fraction(100 * local, statewide)
            matches = Fraction(2 * target - 1, 2) <= share < Fraction(2 * target + 1, 2)
            assert matches == (band in {"all", "18+"})
            print(map_codes[state], year, band, local, statewide, f"{float(share):.4f}%", matches)
assert verified == 2550
print(f"Verified {verified} county-date-age cells, 30 map compatibility checks")
PY
```
