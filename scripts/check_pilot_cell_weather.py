#!/usr/bin/env python3
"""Independently reconcile the pilot's published cell-days to clock and region means."""

import argparse
from collections import defaultdict
import csv
from datetime import timedelta
import gzip
from hashlib import file_digest
import json
from math import fsum, isfinite
from pathlib import Path

from check_pilot_weather_join import (
    CLOCK_WEIGHTS, LAG_DAYS, NATIVE_START, SOURCE_WEEKS, WEATHER_VALUES, verify_weather_join,
)

PILOTS = Path(__file__).resolve().parents[1] / "data/pilots"
# Each cell and aggregate is rounded to nine decimals, with small arithmetic error.
ROUNDING_ATOL = 1.01e-9


def require(condition, message):
    if not condition:
        raise ValueError(message)


def digest(path):
    with path.open("rb") as stream:
        return file_digest(stream, "sha256").hexdigest()


def read_weights():
    weights = defaultdict(dict)
    pins = {}
    for directory, name in (("japan-era5-reference-cells", "positive_cells.csv"),
                            ("us-era5-cells", "retained-cells.csv")):
        path = PILOTS / directory / name
        expected, filename = path.with_name("SHA256SUMS").read_text().split()
        pins[name] = digest(path)
        require(expected == pins[name] and filename == name, f"{name}: weight pin mismatch")
        with path.open(newline="") as stream:
            for row in csv.DictReader(stream, strict=True):
                key = (("JP-" + row["prefecture_code"], row["clock"]) if directory.startswith("japan")
                       else ("hhs" + row["hhs_region"], row["time_zone"]))
                point = float(row["latitude"]), float(row["longitude"])
                require(point not in weights[key], f"Duplicate weight: {key} {point}")
                weights[key][point] = float(row["allocated_residents"])
    totals = {(location, clock): residents for location, clocks in CLOCK_WEIGHTS.items()
              for clock, residents in clocks.items()}
    # The Japanese join uses unit weights for its single clock.
    totals.update({("JP-01", "Asia/Tokyo"): 5_506_419, ("JP-47", "Asia/Tokyo"): 1_392_818})
    require(weights.keys() == totals.keys(), "Unexpected weight strata")
    for key, values in weights.items():
        require(abs(fsum(values.values()) - totals[key]) <= 5e-7, f"{key}: resident control mismatch")
    return weights, totals, pins


def reconcile_cells(rows, weights, days, totals):
    """Read canonical cell/date order, checking every key and using compensated sums."""
    means, count = {}, 0
    for key in sorted(weights):
        sums = [[0.0, 0.0] for _ in days[key]]
        corrections = [[0.0, 0.0] for _ in days[key]]
        for point, residents in sorted(weights[key].items()):
            for index, day in enumerate(days[key]):
                row = next(rows, None)
                require(row is not None, f"Missing cell-day: {key} {point} {day}")
                require(None not in row and None not in row.values(), "Malformed cell-day row")
                actual = (row["location_id"], row["time_zone"], float(row["latitude"]),
                          float(row["longitude"]), row["date"])
                require(actual == (*key, *point, day), f"Unexpected cell-day key: {actual}")
                require(float(row["allocated_residents"]) == residents, f"Changed resident allocation: {actual}")
                values = [float(row[field]) for field in WEATHER_VALUES]
                require(all(map(isfinite, values)) and values[1] >= 0, f"Invalid weather: {actual}")
                for field, value in enumerate(values):
                    term = value * (residents / totals[key]) - corrections[index][field]
                    updated = sums[index][field] + term
                    corrections[index][field] = (updated - sums[index][field]) - term
                    sums[index][field] = updated
                count += 1
        means.update({(*key, day): values for day, values in zip(days[key], sums, strict=True)})
    require(next(rows, None) is None, "Extra cell-day row")
    return means, count


def compare_means(path, expected, key_fields):
    errors = {field: 0.0 for field in WEATHER_VALUES}
    seen = set()
    with path.open(newline="") as stream:
        for row in csv.DictReader(stream, strict=True):
            key = tuple(row[field] for field in key_fields)
            require(key in expected and key not in seen, f"Unexpected or duplicate aggregate: {key}")
            seen.add(key)
            for field, value in zip(WEATHER_VALUES, expected[key], strict=True):
                reported = float(row[field])
                require(isfinite(reported), f"Nonfinite aggregate: {key}")
                difference = abs(reported - value)
                require(difference <= ROUNDING_ATOL, f"{key}: {field} cell rollup differs by {difference}")
                errors[field] = max(errors[field], difference)
    require(seen == expected.keys(), "Missing aggregate rows")
    return errors


def check_cells(weekly, directory):
    weights, totals, pins = read_weights()
    native_join = verify_weather_join(weekly, directory / "weather_daily.csv", directory / "clock_daily.csv")
    days = {key: [(NATIVE_START[key[0]] + timedelta(days=offset)).isoformat()
                  for offset in range(-LAG_DAYS, 7 * SOURCE_WEEKS)] for key in weights}
    cell_file = directory / "cell_daily.csv.gz"
    with gzip.open(cell_file, "rt", newline="") as stream:
        means, count = reconcile_cells(iter(csv.DictReader(stream, strict=True)), weights, days, totals)
    clock_errors = compare_means(directory / "clock_daily.csv", means, ("location_id", "time_zone", "date"))
    regional = {}
    for location in NATIVE_START:
        keys = [key for key in weights if key[0] == location]
        population = sum(totals[key] for key in keys)
        for day in days[keys[0]]:
            regional[location, day] = [fsum(means[*key, day][field] * totals[key] / population for key in keys)
                                        for field in range(len(WEATHER_VALUES))]
    region_errors = compare_means(directory / "weather_daily.csv", regional, ("location_id", "date"))
    return {"cell_daily_sha256": digest(cell_file), "cell_day_rows": count,
            "clock_day_rows": len(means), "regional_day_rows": len(regional), "weight_sha256": pins,
            "maximum_clock_rollup_error": clock_errors, "maximum_regional_rollup_error": region_errors,
            "rounding_atol": ROUNDING_ATOL, "native_join": native_join}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("weekly", type=Path)
    parser.add_argument("weather_directory", type=Path)
    args = parser.parse_args()
    try:
        receipt = check_cells(args.weekly, args.weather_directory)
    except (OSError, ValueError, KeyError, csv.Error, EOFError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(receipt, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
