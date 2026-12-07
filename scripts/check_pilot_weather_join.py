#!/usr/bin/env python3
"""Check daily weather coverage and local week joins for the first RSV panel."""

import argparse
from collections import Counter
import csv
from datetime import date, timedelta
from decimal import Decimal, InvalidOperation
from hashlib import sha256
from io import StringIO
import json
from math import isfinite
from pathlib import Path

from check_weekly_cutoffs import RETROSPECTIVE_CUTOFFS, compare_interval, define_periods, parse_date


NATIVE_START = {
    "JP-01": date(2012, 12, 31), "JP-47": date(2012, 12, 31),
    "hhs1": date(2012, 12, 30), "hhs5": date(2012, 12, 30),
}
SOURCE_WEEKS = 365
LAG_DAYS = 7
DAY = timedelta(days=1)
WEEK_FIELDS = {
    "location_id", "week_start", "week_end", "first_model_day", "last_model_day",
    "source_week_year", "strict_period",
}
WEATHER_VALUES = ("temperature_c", "specific_humidity_g_kg")
WEATHER_FIELDS = {"location_id", "date", *WEATHER_VALUES}
CLOCK_WEIGHTS = {
    "JP-01": {"Asia/Tokyo": 1},
    "JP-47": {"Asia/Tokyo": 1},
    "hhs1": {"America/New_York": 14_444_865},
    "hhs5": {"America/Chicago": 25_081_979, "America/New_York": 26_643_510},
}
# A regional mean and its input clock means are each printed to nine decimal places.
CLOCK_TOLERANCE = Decimal("0.000000001")


def read_table(path, required):
    data = path.read_bytes()
    stream = StringIO(data.decode("utf-8"), newline="")
    reader = csv.DictReader(stream, strict=True)
    fields = reader.fieldnames or []
    missing = sorted(required - set(fields))
    if missing:
        raise ValueError(f"{path.name} is missing columns {', '.join(missing)}")
    if len(set(fields)) != len(fields):
        raise ValueError(f"{path.name} has duplicate column names")
    rows = list(reader)
    if any(None in row or None in row.values() for row in rows):
        raise ValueError(f"{path.name} has a row with the wrong number of fields")
    return rows, sha256(data).hexdigest()


def panel_weeks(rows):
    periods, ends = define_periods(*RETROSPECTIVE_CUTOFFS)
    weeks = {loc: {} for loc in NATIVE_START}
    for row in rows:
        loc = row["location_id"]
        if loc not in NATIVE_START:
            raise ValueError(f"unknown pilot location {loc!r}")
        start, end = parse_date(row["week_start"]), parse_date(row["week_end"])
        if start in weeks[loc]:
            raise ValueError(f"duplicate panel week for {loc} on {start}")
        first_model_day = (start - NATIVE_START[loc]).days + 1
        if (end != start + 6 * DAY or int(row["first_model_day"]) != first_model_day
                or int(row["last_model_day"]) != first_model_day + 6):
            raise ValueError(f"week or model-day indices disagree for {loc} on {start}")
        assignment = compare_interval(int(row["source_week_year"]), start, end, periods,
                                      RETROSPECTIVE_CUTOFFS[0], ends)
        expected_split = assignment["strict_period"] or ""
        if row["strict_period"] != expected_split:
            raise ValueError(f"complete-interval split disagrees for {loc} on {start}")
        weeks[loc][start] = expected_split or "unassigned"
    for loc, start in NATIVE_START.items():
        expected = {start + 7 * i * DAY for i in range(SOURCE_WEEKS)}
        if set(weeks[loc]) != expected:
            raise ValueError(f"{loc} lacks the exact {SOURCE_WEEKS} native source weeks")
    return weeks


def weather_dates(rows, support):
    seen = {loc: set() for loc in support}
    unused = 0
    for row in rows:
        loc = row["location_id"]
        if loc not in support:
            unused += 1
            continue
        day = parse_date(row["date"])
        if day not in support[loc]:
            unused += 1
            continue
        if day in seen[loc]:
            raise ValueError(f"duplicate daily weather for {loc} on {day}")
        temperature = float(row["temperature_c"])
        humidity = float(row["specific_humidity_g_kg"])
        if not isfinite(temperature) or not isfinite(humidity) or humidity < 0:
            raise ValueError(f"invalid temperature or specific humidity for {loc} on {day}")
        seen[loc].add(day)
    for loc, days in support.items():
        missing = days - seen[loc]
        if missing:
            raise ValueError(f"missing {len(missing)} daily weather rows for {loc}, first is {min(missing)}")
    return unused


def decimal_weather(row):
    try:
        values = tuple(Decimal(row[field]) for field in WEATHER_VALUES)
    except InvalidOperation as error:
        raise ValueError("invalid decimal weather value") from error
    if any(not value.is_finite() or not isfinite(value) for value in values) or values[1] < 0:
        raise ValueError("invalid temperature or specific humidity in clock reconciliation")
    return values


def verify_clock_aggregation(regional_rows, clock_rows, support):
    clock_values = {}
    for row in clock_rows:
        loc, day, zone = row["location_id"], parse_date(row["date"]), row["time_zone"]
        if loc not in support or day not in support[loc] or zone not in CLOCK_WEIGHTS[loc]:
            raise ValueError(f"unexpected weather clock {loc} {zone} on {day}")
        key = loc, day, zone
        if key in clock_values:
            raise ValueError(f"duplicate weather clock {loc} {zone} on {day}")
        clock_values[key] = decimal_weather(row)

    errors = dict.fromkeys(WEATHER_VALUES, Decimal(0))
    strata = Counter()
    for row in regional_rows:
        loc, day = row["location_id"], parse_date(row["date"])
        weights = CLOCK_WEIGHTS[loc]
        columns = []
        for zone in weights:
            if (loc, day, zone) not in clock_values:
                raise ValueError(f"missing weather clock {loc} {zone} on {day}")
            columns.append(clock_values[loc, day, zone])
            strata[f"{loc} {zone}"] += 1
        population = sum(weights.values())
        expected = (
            sum(value * weight for value, weight in zip(values, weights.values(), strict=True)) / population
            for values in zip(*columns, strict=True)
        )
        for field, reported, mean in zip(WEATHER_VALUES, decimal_weather(row), expected, strict=True):
            difference = abs(mean - reported)
            if difference > CLOCK_TOLERANCE:
                raise ValueError(f"{loc} on {day}: {field} disagrees with the resident-weighted clocks")
            errors[field] = max(errors[field], difference)
    return {"dates_by_location_and_clock": dict(strata),
            "max_abs_reconciliation_error": {field: float(value) for field, value in errors.items()},
            "absolute_tolerance": float(CLOCK_TOLERANCE)}


def verify_weather_join(weekly_file, weather_file, clock_file=None):
    panel, panel_digest = read_table(weekly_file, WEEK_FIELDS)
    weather, weather_digest = read_table(weather_file, WEATHER_FIELDS)
    by_location = panel_weeks(panel)
    model_days = 7 * SOURCE_WEEKS
    support = {loc: {start + i * DAY for i in range(-LAG_DAYS, model_days)}
               for loc, start in NATIVE_START.items()}
    unused = weather_dates(weather, support)
    receipt = {
        "weekly_sha256": panel_digest, "daily_weather_sha256": weather_digest,
        "maximum_lag_days": LAG_DAYS, "unused_weather_rows": unused,
        "locations": {
            loc: {"first_weather_date": min(support[loc]).isoformat(),
                  "first_model_date": start.isoformat(),
                  "last_model_date": max(support[loc]).isoformat(),
                  "weather_dates": len(support[loc]), "model_dates": model_days,
                  "weeks_by_split": dict(Counter(by_location[loc].values()))}
            for loc, start in NATIVE_START.items()
        },
    }
    if clock_file is not None:
        if unused:
            raise ValueError("clock reconciliation requires exact regional weather dates")
        clocks, clock_digest = read_table(clock_file, WEATHER_FIELDS | {"time_zone"})
        receipt["clock_daily_sha256"] = clock_digest
        receipt["clock_reconciliation"] = verify_clock_aggregation(weather, clocks, support)
    return receipt


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("weekly_file", type=Path, help="weekly.csv from the four-location panel")
    parser.add_argument("weather_file", type=Path, help="resident-weighted daily CSV with local dates")
    parser.add_argument("--clock-daily", type=Path, help="verify all five location–clock series and regional means")
    args = parser.parse_args()
    try:
        result = verify_weather_join(args.weekly_file, args.weather_file, args.clock_daily)
    except (ValueError, OSError, csv.Error) as error:
        parser.exit(1, f"{error}\n")
    print(json.dumps(result, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
