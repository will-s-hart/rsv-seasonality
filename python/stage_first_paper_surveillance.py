#!/usr/bin/env python3
"""Stage the 2013–2017 surveillance case and positivity figures."""

import argparse
import csv
from datetime import date, datetime
from io import TextIOWrapper
from pathlib import Path
from urllib.parse import urlencode
from urllib.request import urlopen

from check_surveillance_sources import NESID_AREAS, japan_week_dates, mmwr_week_code, week_dates


FIRST_DAY = date(2013, 1, 1)
LAST_DAY = date(2017, 12, 31)
PARK_COMMIT = "30792e9e2b7d689139b2d4d0bc9b9c8fa9be4d21"
PARK_CSV = f"https://raw.githubusercontent.com/parksw3/perturbation/{PARK_COMMIT}/data/japan_rsv.csv"
CDC_CSV = "https://data.cdc.gov/resource/52kb-ccu2.csv"
CDC_QUERY = {
    "$where": "testtype='PCR' AND repweekcode >= '1301' AND repweekcode <= '1752'",
    "$select": "hhs_region,repweekcode,repweekdate,rsvpos,rsvtest",
    "$order": "hhs_region,repweekcode",
    "$limit": 3000,
}
COLUMNS = ("location_id", "week_start", "week_end", "denominator", "count")


def japan_rows(stream):
    """Read only in-window case values from the Park et al. IDWR extract."""
    prefectures = {
        label.rsplit("(", 1)[1].rstrip(")").lower(): f"JP-{code:02d}"
        for code, label in enumerate(NESID_AREAS[1:], start=1)
    }
    header = next(csv.reader([stream.readline().decode("utf-8-sig")]))
    if header[:5] != ["", "prefecture", "week", "year", "cases"]:
        raise ValueError("Unexpected columns in the Park et al. extract")
    years = {str(year).encode("ascii") for year in range(FIRST_DAY.year, LAST_DAY.year + 1)}
    for line in stream:
        year_field = line.split(b",", 4)[3].strip(b'"')
        if year_field not in years:
            continue
        _, name, week, year, count, *_ = next(csv.reader([line.decode("utf-8")]))
        start, end = japan_week_dates(int(year), int(week))
        if FIRST_DAY <= start and end <= LAST_DAY:
            if int(count) < 0:
                raise ValueError("A Japan weekly case count is negative")
            yield prefectures[name.lower()], start, end, None, int(count)


def us_rows(stream):
    """Read the CDC's case counts and test denominators for complete weeks."""
    for row in csv.DictReader(stream):
        code = row["repweekcode"]
        if not "1301" <= code <= "1752":
            raise ValueError("CDC returned a week outside the request")
        start, end = week_dates(datetime.strptime(row["repweekdate"], "%d%b%Y").date())
        if mmwr_week_code(end) != code:
            raise ValueError(f"CDC week code {code} disagrees with its date")
        if FIRST_DAY <= start and end <= LAST_DAY:
            positives, tests = int(row["rsvpos"]), int(row["rsvtest"])
            if not (tests > 0 and 0 <= positives <= tests):
                raise ValueError(f"Invalid PCR counts for week {code}")
            yield f"hhs{int(row['hhs_region'])}", start, end, tests, positives


def write_rows(path, rows, expected_locations):
    expected_weeks = 260
    locations = {location for location, *_ in rows}
    week_keys = {(location, start) for location, start, *_ in rows}
    if locations != expected_locations or len(week_keys) != len(rows):
        raise ValueError(f"{path.name} does not contain unique weeks in the expected locations")
    if len(rows) != expected_weeks * len(expected_locations):
        raise ValueError(f"{path.name} does not cover every complete week")
    with path.open("w", newline="", encoding="utf-8") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(COLUMNS)
        writer.writerows(sorted(rows))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output_dir", type=Path)
    args = parser.parse_args()
    with urlopen(PARK_CSV, timeout=60) as response:
        japan = list(japan_rows(response))
    with urlopen(f"{CDC_CSV}?{urlencode(CDC_QUERY)}", timeout=60) as response:
        us = list(us_rows(TextIOWrapper(response, encoding="utf-8")))
    args.output_dir.mkdir(parents=True, exist_ok=True)
    write_rows(args.output_dir / "jp-figure-2013-2017.csv", japan, {f"JP-{i:02d}" for i in range(1, 48)})
    write_rows(args.output_dir / "us-figure-2013-2017.csv", us, {f"hhs{i}" for i in range(1, 11)})


if __name__ == "__main__":
    main()
