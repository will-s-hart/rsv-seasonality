# ERA5 publication and the pilot’s retrospective cutoff dates

11 December 2026 · [Starting main `50b69589de74d9ca2143550a1480ca4233565767`](https://github.com/will-s-hart/rsv-seasonality/commit/50b69589de74d9ca2143550a1480ca4233565767) · [Cutoff issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

ECMWF’s release history places the first documented public ERA5 segments in 2017, after the 31 December 2016 training cutoff. The late-December 2017 hourly coverage is still unverified at its cutoff. The June 2018 catalogue date denotes the online Climate Data Store launch, and ECMWF dates the complete set of hourly fields from 1979 onward to January 2019. Use the pinned final ERA5 for the agreed retrospective comparison. A separate historical as-of analysis needs predictor releases that were available at each origin. [Public rollout history](https://www.ecmwf.int/en/newsletter/159/meteorology/global-reanalysis-goodbye-era-interim-hello-era5) · [Agreed retrospective split](../notes/modelling-methodology.md#retrospective-surveillance-cutoffs)

## Dated source evidence

| Milestone | What it establishes |
| --- | --- |
| 21 July 2016 ECMWF notice | The production announcement anticipates roughly two years to complete the record and a continuing near-real-time update. [Production notice](https://www.ecmwf.int/en/newsletter/147/news/era5-reanalysis-production) |
| 2017–2018 public rollout | ECMWF describes releases in stages. The available chronology leaves the exact variables, hourly extent and access path at 31 December 2017 unresolved. [Provider history](https://www.ecmwf.int/en/newsletter/159/meteorology/global-reanalysis-goodbye-era-interim-hello-era5) |
| 14 June 2018 | ECMWF’s store launch date equals the current single-level collection’s `published` field. The catalogue’s current time span describes the assembled record. [Launch announcement](https://www.ecmwf.int/en/newsletter/156/news/climate-data-store-open-business) · [Catalogue JSON](https://cds.climate.copernicus.eu/api/catalogue/v1/collections/reanalysis-era5-single-levels) |
| January 2019 | ECMWF reports a further 21 years of data, and its subsequent chronology identifies this release as the complete hourly archive from 1979 onward. [January announcement](https://www.ecmwf.int/en/newsletter/158/news/ecmwfs-era5-reanalysis-extends-back-1979) · [Hourly archive](https://www.ecmwf.int/en/newsletter/159/meteorology/global-reanalysis-goodbye-era-interim-hello-era5) |

ECMWF’s current documentation gives an approximate five-day lag for daily ERA5T updates. Daily updates have variable posting times, and the store generally replaces initial values with final ERA5 about two months after the source month. An exact historical receipt needs the original edition’s serving time, hourly coverage and identity. [ERA5/ERA5T availability and overwrite documentation](https://confluence.ecmwf.int/display/CKB/ERA5%3A+data+documentation)

## What a five-day UTC lag would cover

I selected the last native interval ending at or before each local calendar boundary from the SHA-pinned weekly bundle. The date calculation uses only the location and interval keys. [Panel and weather pins](../data/analysis-inputs.toml) · [Native interval conventions](../notes/modelling-methodology.md#retrospective-surveillance-cutoffs)

| Boundary | Last complete week in Hokkaido and Okinawa | Last complete week in Regions 1 and 5 |
| --- | --- | --- |
| 31 December 2016 | 19–25 December | 25–31 December |
| 31 December 2017 | 25–31 December | 24–30 December |
| 31 December 2019 | 23–29 December | 22–28 December |

For the 2019 boundary, assume that a common 31 December UTC review could retrieve every hourly field through 26 December UTC. Require the full UTC interval for each local day. This gives **four of seven** nominally available contemporaneous predictor days for Hokkaido, Okinawa, Region 1 and each Region 5 clock. Japan’s last complete local day is 26 December and both US clocks end on 25 December. Shifting the seven local predictor days back by a week gives **seven of seven** at all four locations. The calculation illustrates date support under an assumed cutoff. A historical as-of forecast needs separate evidence of the actual fields and clocks at every origin. [Regional clock construction](../notes/data-sources.md#check-the-first-daily-weather-join)

Reproduce the 2019 counts on the staged bundle with this key-only replay.

```sh
python -B - "$PILOT_BUNDLE/weekly.csv" <<'PY'
from collections import defaultdict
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
boundary = date(2019, 12, 31)
available_until = datetime(2019, 12, 27, tzinfo=timezone.utc)
intervals = defaultdict(list)
with Path(sys.argv[1]).open(encoding="utf-8", newline="") as source:
    for row in csv.DictReader(source):
        first = date.fromisoformat(row["week_start"])
        last = date.fromisoformat(row["week_end"])
        if last <= boundary:
            intervals[row["location_id"]].append((first, last))
for location, zones in clocks.items():
    first, last = max(intervals[location])
    for zone in zones:
        counts = []
        for lag in (0, 7):
            local_ends = [first + timedelta(days=offset + 1 - lag) for offset in range(7)]
            utc_ends = [
                datetime.combine(day, time(), ZoneInfo(zone)).astimezone(timezone.utc)
                for day in local_ends
            ]
            counts.append(sum(end <= available_until for end in utc_ends))
        print(location, zone, first, last, counts)
PY
```

The provider pages and catalogue agreed on the June 2018 date. Exact winter UTC offsets independently reproduced all five clock rows from the timezone conversion. Torkel can confirm the original single-level release and correction history and determine whether origin-available fields for temperature, dewpoint and pressure cover the pilot spatial weights. Will can pair any verified predictor windows with contemporaneous surveillance releases and the agreed lag. A seven-day model lag is a separate choice from the archive’s publication lag. [Weather provenance issue #22](https://github.com/will-s-hart/rsv-seasonality/issues/22) · [Surveillance vintage audit](../notes/audits/surveillance-audit-2013-2019.md#japan-release-provenance)
