# Connecticut’s historical county population shares by age

11 December 2026 · Starting main `c6304711040b085e4be7f61e3e074da1637cebb3` · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

All 420 legacy Connecticut county-pair comparisons fall outside the ordinary rounding interval for the October 2022 CDC map’s 24% share. The comparison uses the NCHS Vintage 2020 July 2018, 2019 and 2020 estimates for the four common-winter age groups plus ages 65 and older. New Haven and Windham are the closest pair in every tested date and age group. Their closest result is 26.6756% of Connecticut residents aged 0–17 in July 2018. Changing among these age universes leaves the map figure unresolved. [October 2022 map chronology](2026-12-10_will_rsvnet_connecticut_denominator_chronology.md) · [Common-winter age groups](../notes/audits/rsvnet-common-winter-protocol.md)

| Population universe | Connecticut, July 2019 | Middlesex and New Haven, July 2019 | July 2019 share | Share range across the three July dates |
| --- | ---: | ---: | ---: | ---: |
| All ages | 3,566,022 | 1,016,356 | 28.5011% | 28.4960–28.5335% |
| Ages 0–4 | 181,785 | 50,497 | 27.7784% | 27.7784–27.8483% |
| Ages 0–17 | 727,280 | 199,260 | 27.3980% | 27.3980–27.4127% |
| Ages 18 and older | 2,838,742 | 817,096 | 28.7837% | 28.7705–28.8258% |
| Ages 65 and older | 630,705 | 186,411 | 29.5560% | 29.5087–29.5991% |

Middlesex (`09007`) and New Haven (`09009`) are the legacy counties in the local influenza record. The separate 2020 decennial control gives an all-age share of 23.5976% for South Central and Southeastern Connecticut planning regions (`09170` and `09180`). The NCHS estimates use the 2010 census as their base and use legacy counties for Connecticut. The decennial result uses the April 2020 enumeration, mapped to planning regions. Will can ask CDC for the map’s named geographical units, population year and age universe, and ask CDC and Connecticut EIP for the 2018–19 weekly series’ effective residence roster and age-specific denominators. The held 29-week rates remain reserved. [Local influenza footprint](../notes/audits/rsvnet-historical-catchment.md#local-footprints-supported-by-historical-records) · [Decennial planning-region control](2026-12-10_will_rsvnet_connecticut_decennial_control.md) · [CDC catalogue contact](https://data.cdc.gov/api/views/29hc-w46k)

## Verify the population controls

The four source files were retrieved on 11 December 2026. The NCHS text ZIP matches its existing source pin. Its layout gives July values in positions 86–93, 94–101 and 102–109. The Census layout gives July `YEAR` codes 11, 12 and 14. Summing the NCHS records reproduces all three national controls from its documentation. The two separately published population files agree for all 120 Connecticut county, date and age cells. A SQLite implementation using Census only reproduced the local and state totals for all 15 age-and-date combinations and the 420 rounding checks. These two publications share the Census Vintage 2020 population basis. [NCHS data and release page](https://www.cdc.gov/nchs/nvss/bridged_race/data_documentation.htm#Vintage2020)

| Input | SHA-256 |
| --- | --- |
| [NCHS bridged-race text archive](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/nvss/bridged_race/pcen_v2020_y1020_txt.zip) | `ae210ca9fb2ceb61d690381fbc4ad50119144c131fa0b25b802069e7346201e3` |
| [NCHS documentation, pp. 16–17](https://www.cdc.gov/nchs/data/nvss/bridged_race/Documentation-Bridged-PostcenV2020.pdf#page=16) | `06b8ca8e7cc18fc5a1a8b63c257160cc47ba72883b623ea2a154745ab6bbeaf6` |
| [Census Connecticut age and sex CSV](https://www2.census.gov/programs-surveys/popest/datasets/2010-2020/counties/asrh/CC-EST2020-AGESEX-09.csv) | `58b06b427939964926aa4ed8cca6efb0f114b96e1eb990e567982a6bf6af1423` |
| [Census file layout](https://www2.census.gov/programs-surveys/popest/technical-documentation/file-layouts/2010-2020/cc-est2020-agesex.pdf) | `4b7248e78e9943b19c892d893d351e70c66d36b132b99447386c792bc33c1f25` |

Save the two data files in the ignored `data/raw/rsvnet/` directory. From the repository root, run the following Python block. It compares exact rational shares with the half-percent interval `[23.5%, 24.5%)`.

```python
import csv
from collections import Counter
from fractions import Fraction
from hashlib import sha256
from itertools import combinations
from pathlib import Path
from zipfile import ZipFile

raw = Path("data/raw/rsvnet")
pins = {
    "pcen_v2020_y1020_txt.zip": "ae210ca9fb2ceb61d690381fbc4ad50119144c131fa0b25b802069e7346201e3",
    "CC-EST2020-AGESEX-09.csv": "58b06b427939964926aa4ed8cca6efb0f114b96e1eb990e567982a6bf6af1423",
}
for filename, expected in pins.items():
    with (raw / filename).open("rb") as source:
        assert sha256(source.read()).hexdigest() == expected, filename

fields = {2018: slice(85, 93), 2019: slice(93, 101), 2020: slice(101, 109)}
bands = {"all ages": range(86), "ages 0–4": range(5), "ages 0–17": range(18),
         "ages 18+": range(18, 86), "ages 65+": range(65, 86)}
national, by_age = Counter(), Counter()
counties = {f"09{number:03d}" for number in range(1, 16, 2)}
with ZipFile(raw / "pcen_v2020_y1020_txt.zip") as archive, archive.open("pcen_v2020_y1020.txt") as rows:
    for records, line in enumerate(rows, 1):
        values = {year: int(line[field]) for year, field in fields.items()}
        national.update(values)
        if line[4:6] == b"09":
            county, age = line[4:9].decode(), int(line[9:11])
            assert county in counties and age in range(86)
            for year, value in values.items():
                by_age[year, county, age] += value
assert records == 4_324_768
assert national == {2018: 326_838_199, 2019: 328_329_953, 2020: 329_484_123}
assert set(by_age) == {(year, county, age) for year in fields for county in counties for age in range(86)}

nchs = {
    (year, county): {band: sum(by_age[year, county, age] for age in ages) for band, ages in bands.items()}
    for year in fields for county in counties
}
year_codes = {"11": 2018, "12": 2019, "14": 2020}
census = {}
with (raw / "CC-EST2020-AGESEX-09.csv").open(newline="", encoding="latin-1") as source:
    for row in csv.DictReader(source):
        if row["SUMLEV"] != "050" or row["YEAR"] not in year_codes:
            continue
        key = year_codes[row["YEAR"]], row["STATE"] + row["COUNTY"]
        assert key not in census
        census[key] = {
            "all ages": int(row["POPESTIMATE"]),
            "ages 0–4": int(row["UNDER5_TOT"]),
            "ages 0–17": sum(int(row[field]) for field in ("UNDER5_TOT", "AGE513_TOT", "AGE1417_TOT")),
            "ages 18+": int(row["AGE18PLUS_TOT"]),
            "ages 65+": int(row["AGE65PLUS_TOT"]),
        }
assert nchs == census

pairs = tuple(combinations(sorted(counties), 2))
local = ("09007", "09009")
for year in fields:
    for band in bands:
        counts = {county: nchs[year, county][band] for county in counties}
        state = sum(counts.values())
        local_count = sum(counts[county] for county in local)
        shares = {pair: Fraction(100 * sum(counts[county] for county in pair), state) for pair in pairs}
        matching = {pair: float(share) for pair, share in shares.items()
                    if Fraction(47, 2) <= share < Fraction(49, 2)}
        closest = min(shares, key=lambda pair: abs(shares[pair] - 24))
        assert not matching and closest == ("09009", "09015")
        print(year, band, state, local_count, f"{100 * local_count / state:.4f}%", matching,
              closest, f"{float(shares[closest]):.4f}%", sep="\t")
```
