#!/usr/bin/env python3
"""Extract Cabinet Office holidays and align them to the NESID pilot weeks."""

import argparse
import csv
from datetime import date, datetime, timedelta
from hashlib import sha256
from io import StringIO
from pathlib import Path
import sys

from check_surveillance_sources import YEARS, japan_week_dates
from check_weekly_cutoffs import RETROSPECTIVE_CUTOFFS, compare_interval, define_periods


SOURCE_SHA256 = "cec37a743c96995cdb9cb52b685c9003634682a9b0e1a640a6b9b96881fe964a"
SOURCE_FIELDS = ("国民の祝日・休日月日", "国民の祝日・休日名称")
SUBSET_FIELDS = ("date", "cabinet_office_name")
FIRST_DATE, _ = japan_week_dates(YEARS.start, 1)
NEXT_START, _ = japan_week_dates(YEARS.stop, 1)
WEEK_FIELDS = (
    "diagnosis_year", "diagnosis_week", "week_start", "week_end", "strict_period",
    "holiday_days", "weekday_holiday_days",
)


def read_calendar(reader, fields, parse_date):
    if tuple(next(reader, ())) != fields:
        raise ValueError("unexpected holiday table header")
    entries = {}
    for raw_date, label in reader:
        day = parse_date(raw_date)
        if day in entries or not label.strip():
            raise ValueError(f"duplicate or unnamed holiday on {day}")
        entries[day] = label
    return entries


def extract(source):
    data = source.read_bytes()
    digest = sha256(data).hexdigest()
    if digest != SOURCE_SHA256:
        raise ValueError(f"Cabinet Office source SHA-256 mismatch: {digest}")
    reader = csv.reader(StringIO(data.decode("cp932"), newline=""), strict=True)
    entries = read_calendar(reader, SOURCE_FIELDS, lambda raw: datetime.strptime(raw, "%Y/%m/%d").date())
    return [(day, entries[day]) for day in sorted(entries) if FIRST_DATE <= day < NEXT_START]


def weekly_rows(subset):
    with subset.open(encoding="utf-8", newline="") as stream:
        entries = read_calendar(csv.reader(stream, strict=True), SUBSET_FIELDS, date.fromisoformat)
    if not entries or any(not FIRST_DATE <= day < NEXT_START for day in entries):
        raise ValueError("holiday subset must cover the 2013–2019 NESID diagnosis years")
    periods, cutoffs = define_periods(*RETROSPECTIVE_CUTOFFS)
    weeks = []
    for year in YEARS:
        for week in range(1, date(year, 12, 28).isocalendar().week + 1):
            start, end = japan_week_dates(year, week)
            period = compare_interval(year, start, end, periods, RETROSPECTIVE_CUTOFFS[0], cutoffs)
            days = [start + timedelta(days=offset) for offset in range(7)]
            holidays = [day for day in days if day in entries]
            weeks.append((year, week, start, end, period["strict_period"],
                          len(holidays), sum(day.weekday() < 5 for day in holidays)))
    return weeks


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=("extract", "weeks"))
    parser.add_argument("csv", type=Path, help="pinned Cabinet Office CSV or extracted subset")
    args = parser.parse_args()
    try:
        if args.mode == "extract":
            fields, rows = SUBSET_FIELDS, extract(args.csv)
        else:
            fields, rows = WEEK_FIELDS, weekly_rows(args.csv)
    except (OSError, ValueError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(fields)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
