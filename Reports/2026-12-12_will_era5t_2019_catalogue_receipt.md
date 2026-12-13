# ERA5T’s December 2019 catalogue and local cutoff clocks

12 December 2026 · Starting main `aeacdf939ce6b5cc037a18b44d4f3e34c0f91033` · [Historical cutoff #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

A Climate Data Store single-level catalogue response served on **11 December 2019 at 13:30:36 UTC** describes daily ERA5T updates five days behind real time. The original server’s modification time, 05:51:05 UTC that day, agrees with the update timestamp printed in the record. The archived August edition gives hourly data from 1979 to the present. The five-day ERA5T language and daily update field appear in the December edition. The December table specifies hourly global reanalysis at 0.25° and lists 2 m temperature and dewpoint in kelvin and surface pressure in pascals. It documents the contemporaneous product and publication schedule. Exact availability requires the original hourly delivery records. [August catalogue](https://web.archive.org/web/20190818161411id_/https://cds.climate.copernicus.eu/api/v2/resources/reanalysis-era5-single-levels) · [December catalogue](https://web.archive.org/web/20191211133036id_/https://cds.climate.copernicus.eu/api/v2/resources/reanalysis-era5-single-levels)

ECMWF’s 29 November and 6 December 2019 documentation also gives the five-day schedule for CDS. It describes MARS final updates about two months after the source month and says MARS ERA5T access is planned. The documentation identifies an ERA5T GRIB record by `expver=0005` and a final ERA5 record by `expver=0001`. The 3 January 2020 revision clarifies that a netCDF result containing a single edition cannot distinguish the two, while mixed requests carry edition information. An original GRIB or dated provider receipt with product identity can establish which data were served. [November documentation](https://confluence.ecmwf.int/pages/viewpage.action?pageId=165319740) · [December documentation](https://confluence.ecmwf.int/pages/viewpage.action?pageId=165338559) · [January clarification](https://confluence.ecmwf.int/pages/viewpage.action?pageId=165341651)

## Local-clock consequences of the documented schedule

For a date sensitivity, assume that a complete UTC day is posted at an unknown time on its UTC date plus five days. Count only complete local predictor days by the end of 31 December in each location. Count a release dated before the UTC cutoff date in both bounds and a release dated on that UTC cutoff date in the upper bound. The date assumption reproduces the earlier four-day result at a common end-of-day UTC review. Using local midnights leaves one day of uncertainty on each clock. [Earlier common-UTC illustration](2026-12-11_will_era5_origin_availability.md) · [Native calendar rule](../notes/modelling-methodology.md#retrospective-surveillance-cutoffs)

| Pilot clock | End of local 31 December in UTC | Lag-zero complete days | Lag-seven complete days |
| --- | --- | ---: | ---: |
| Tokyo, Hokkaido and Okinawa | 31 December 15:00 | 3–4 / 7 | 7 / 7 |
| New York, Regions 1 and 5 | 1 January 05:00 | 4–5 / 7 | 7 / 7 |
| Chicago, Region 5 | 1 January 06:00 | 4–5 / 7 | 7 / 7 |

Across all five clocks, the last complete 2019 interval needs fields from **29 December UTC** at lag zero and **22 December UTC** at lag seven. Under the date assumption those field dates correspond to nominal releases on 3 January 2020 and 27 December 2019 respectively. Torkel can seek the original field and serving records for 22 and 29 December and the boundary releases on 31 December and 1 January. Will can align the verified times with same-edition surveillance. The lag and cutoff clock for a historical as-of comparison remain joint decisions. [Weather provenance #22](https://github.com/will-s-hart/rsv-seasonality/issues/22) · [Cutoff issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

## Verification and reproduction

The catalogue JSON bodies match the archive’s base32 SHA-1 entries and the SHA-256 pins below. An independent HTML read confirmed the field units, the December update statement and the record timestamp. The ECMWF documentation revisions independently corroborate the publication schedule. The calendar check used the released weekly SHA-256 `bd99a425b5c5701c1c2f4b3483902e384de0be847c0547f66fd63bad91a2fe1e` and used only the native interval keys. Fixed winter UTC offsets and a time-zone database gave the same 70 day assignments for the final interval across both lags and five clocks. [Archive metadata query](https://web.archive.org/cdx/search/cdx?url=cds.climate.copernicus.eu%2Fapi%2Fv2%2Fresources%2Freanalysis-era5-single-levels&from=2019&to=2020&output=json&filter=statuscode%3A200) · [Pilot panel receipt](../data/README.md#pilot-release-receipt-index)

| Archived response | Bytes | Archive SHA-1 | SHA-256 |
| --- | ---: | --- | --- |
| 18 August 2019, 16:14:11 UTC | 65,258 | `WNSO42YRQAUC3MU24Y7QEJGUDDWIPWRQ` | `5b1575f2ce533d9f96f58d4d7ee323a79d0a6e3707208e878308faf23a96926a` |
| 11 December 2019, 13:30:36 UTC | 278,631 | `R46VI5VMB6X2IR4YKY67KF2VPPVYNZOT` | `31a05a0c010686d7386491be1d186f75aaa5117121d8c2a4b1a712d0e1d2d7a1` |

```sh
python3 -B - "$PILOT_BUNDLE/weekly.csv" <<'PY'
import csv
from datetime import date, datetime, time, timedelta, timezone
from pathlib import Path
import sys
from zoneinfo import ZoneInfo

clocks = {
    "JP-01": ("Asia/Tokyo",),
    "JP-47": ("Asia/Tokyo",),
    "hhs1": ("America/New_York",),
    "hhs5": ("America/New_York", "America/Chicago"),
}
with Path(sys.argv[1]).open(newline="", encoding="utf-8") as source:
    rows = list(csv.DictReader(source))
for location, zones in clocks.items():
    final = max(row["week_end"] for row in rows
                if row["location_id"] == location and row["strict_period"] == "holdout")
    for name in zones:
        zone = ZoneInfo(name)
        cutoff = datetime(2020, 1, 1, tzinfo=zone).astimezone(timezone.utc)
        for lag in (0, 7):
            last = date.fromisoformat(final) - timedelta(days=lag)
            releases = []
            for offset in range(6, -1, -1):
                following_midnight = last - timedelta(days=offset - 1)
                end = datetime.combine(following_midnight, time(), zone).astimezone(timezone.utc)
                last_hour = end - timedelta(hours=1)
                releases.append(last_hour.date() + timedelta(days=5))
            lower = sum(release < cutoff.date() for release in releases)
            upper = sum(release <= cutoff.date() for release in releases)
            print(location, name, lag, lower, upper, max(releases))
PY
```
