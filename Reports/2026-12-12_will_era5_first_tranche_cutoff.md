# The first public ERA5 tranche and the December 2017 cutoff

12 December 2026 · Starting main `26bb25159785e6d8fdd9c0d040df94a5a3fbc1f5` · [Historical cutoff #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

The ECMWF documentation revision in force at 31 December 2017 dates the first ERA5 tranche to mid-2017 and gives its coverage as **2010–2016**. The 20 February 2018 revision still gives that range. The 28 March 2018 revision says the released record extends from 2008 to the present. That brackets the change in the provider's published description. The exact serving time and last available UTC hour of the expanded release remain open. [ECMWF page history](https://confluence.ecmwf.int/pages/viewpreviousversions.action?pageId=76414402) · [November 2017 revision](https://confluence.ecmwf.int/pages/viewpage.action?pageId=92339503) · [February 2018 revision](https://confluence.ecmwf.int/pages/viewpage.action?pageId=100046160) · [March 2018 revision](https://confluence.ecmwf.int/pages/viewpage.action?pageId=100052476)

| Documentation revision | Reported release coverage |
| --- | --- |
| [55, 29 June 2017](https://confluence.ecmwf.int/pages/viewpage.action?pageId=78301610) | The first planned tranche spans 2010–2016. |
| [80, 3 October 2017](https://confluence.ecmwf.int/pages/viewpage.action?pageId=88247690) and [81, 24 November 2017](https://confluence.ecmwf.int/pages/viewpage.action?pageId=92339503) | The first tranche was released in mid-2017 and covers 2010–2016. |
| [82, 29 January 2018](https://confluence.ecmwf.int/pages/viewpage.action?pageId=97356438), [83, 15 February 2018](https://confluence.ecmwf.int/pages/viewpage.action?pageId=97359706) and [84, 20 February 2018](https://confluence.ecmwf.int/pages/viewpage.action?pageId=100046160) | The same first-tranche description is retained. |
| [85, 28 March 2018](https://confluence.ecmwf.int/pages/viewpage.action?pageId=100052476) | The provider describes the released data as covering 2008 to the present. |

The November 2017 revision lists hourly high-resolution analyses and includes surface pressure, 2 m temperature and 2 m dewpoint in its single-level table. Their GRIB parameter identifiers are 134, 167 and 168. The provider used the older short names `sp`, `2t` and `2d` and documented the public WebAPI dataset `era5`, corresponding to MARS `expver=0001`. The May 2017 documentation also listed a two-month `era5_test` product for January–February 2016. The source check covers documentation and access descriptions. The original gridded bytes and correction history are unverified. [November 2017 field inventory](https://confluence.ecmwf.int/pages/viewpage.action?pageId=92339503) · [May 2017 test documentation](https://confluence.ecmwf.int/pages/viewpage.action?pageId=76414403) · [Pinned retrospective weather inventory](2026-12-12_torkel_codex.md)

## Calendar support under the documented first tranche

Treat the documented years as a full UTC range from 1 January 2010 up to 1 January 2017, and require all hours to fall inside that range on every clock used by an interval. This is a calendar check on the documented extent. It uses the pinned panel's dates and leaves byte availability, actual serving timestamps and the retrospective input freeze to their existing checks.

| Pilot location | Training weeks covered, lag zero | Training weeks covered, lag seven | Tuning weeks covered at either lag |
| --- | ---: | ---: | ---: |
| Hokkaido | 207 / 207 | 207 / 207 | 0 / 52 |
| Okinawa | 207 / 207 | 207 / 207 | 0 / 52 |
| HHS Region 1 | 207 / 208 | 208 / 208 | 0 / 52 |
| HHS Region 5 | 207 / 208 | 208 / 208 | 0 / 52 |
| Total | **828 / 830** | **830 / 830** | **0 / 208** |

The native US week ending 31 December 2016 needs 1 January 2017 UTC hours to complete New York and Chicago local days at lag zero. All 830 training weeks fall within the documented first tranche at lag seven. This is their calendar coverage under a tranche released in 2017. At the December 2017 origin, the final complete Japanese tuning interval uses 25–31 December at lag zero and 18–24 December at lag seven. The corresponding US dates are 24–30 December and 17–23 December. All five clock windows are beyond the documented tranche at each lag. [Native interval rule](../notes/modelling-methodology.md#retrospective-surveillance-cutoffs) · [Earlier release chronology and 2019 illustration](2026-12-11_will_era5_origin_availability.md)

Torkel can look for a dated ECMWF release receipt spanning the required 2017 UTC hours or an operational archive that reports the three fields at a documented resolution and release time. Will can then align the verified windows with matching surveillance releases. The complete-local-interval retrospective comparison uses the existing final-ERA5 receipt. [ERA5 provenance #22](https://github.com/will-s-hart/rsv-seasonality/issues/22) · [Cutoff decision #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

## Reproduction

Fetch the seven revisions by their linked page IDs and again with `pageId=76414402&pageVersion=VERSION` at the same endpoint. Compare the revision dates against the history table, collapse whitespace in the release-scope text, and hash it as UTF-8 without a final newline. The two routes and two HTML parsers agreed. The release statements have SHA-256 `9df1770d82a326e8f8393036fbae57cef8d1ebcccdfa1374eb7d05718ed1b0ad` for version 55, `30c93a828b8b5cff75768f62cb2acb92fbdc491dd286b1f7a8180b4593f38582` for versions 80–84, and `399be829c71efa4a784272c7a7d2419f9daabec3754be4b3da214f599877839e` for version 85. For version 85 the two sentences in the opening scope paragraph are included. Both routes list the same three parameter identifiers and hourly analyses in each checked revision.

The panel calendar check used the committed weekly digest `bd99a425b5c5701c1c2f4b3483902e384de0be847c0547f66fd63bad91a2fe1e`. A day-by-day time-zone check and a separate December-boundary UTC-offset calculation agreed on all 2,076 interval and lag assignments. The following key-only replay prints the counts in the table.

```sh
python3 -B - "$PILOT_BUNDLE/weekly.csv" <<'PY'
import csv
from collections import Counter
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
end = datetime(2017, 1, 1, tzinfo=timezone.utc)
totals = Counter()
covered = Counter()
with Path(sys.argv[1]).open(newline="", encoding="utf-8") as source:
    for row in csv.DictReader(source):
        period, location = row["strict_period"], row["location_id"]
        if period not in {"train", "tune"}:
            continue
        for lag in (0, 7):
            last = date.fromisoformat(row["week_end"]) - timedelta(days=lag)
            local_end = last + timedelta(days=1)
            key = period, location, lag
            totals[key] += 1
            covered[key] += all(
                datetime.combine(local_end, time(), ZoneInfo(clock)) <= end
                for clock in clocks[location]
            )
for key in sorted(totals):
    print(*key, covered[key], totals[key])
PY
```
