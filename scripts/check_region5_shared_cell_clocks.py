#!/usr/bin/env python3
"""Check distinct local-day means for ERA5 cells shared by both Region 5 clocks."""

import argparse
from collections import Counter
import csv
from datetime import datetime, time, timedelta, timezone
import gzip
import json
from math import exp, fsum, isfinite
from pathlib import Path
from statistics import median
from zoneinfo import ZoneInfo

from check_analysis_inputs import load_manifest, verify_sha256
from check_pilot_cell_weather import read_weights, require
from check_pilot_weather_join import DAY, LAG_DAYS, NATIVE_START, SOURCE_WEEKS, WEATHER_VALUES


REGION = "hhs5"
CENTRAL, EASTERN = "America/Chicago", "America/New_York"
HOUR = timedelta(hours=1)
# A raw clock mean and the boundary hour difference are both computed before CSV rounding.
SOURCE_MEAN_ATOL = 5.01e-10
PAIR_DIFFERENCE_ATOL = 1.01e-9


def read_shared_days(path, weights, dates):
    """Recover exact clock/date keys for cells with residents in both time zones."""
    date_labels = {day.isoformat(): day for day in dates}
    cells = weights[CENTRAL].keys() & weights[EASTERN].keys()
    require(cells, "No ERA5 cells shared by both Region 5 clocks")
    shared = {clock: {} for clock in weights}
    with gzip.open(path, "rt", newline="") as stream:
        for row in csv.DictReader(stream, strict=True):
            if row["location_id"] != REGION:
                continue
            cell = float(row["latitude"]), float(row["longitude"])
            if cell not in cells:
                continue
            clock = row["time_zone"]
            require(clock in shared, f"Unexpected Region 5 clock: {clock}")
            day = date_labels[row["date"]]
            key = cell, day
            require(key not in shared[clock], f"Duplicate shared cell-day for {clock}: {key}")
            require(float(row["allocated_residents"]) == weights[clock][cell],
                    f"Changed shared cell weight for {clock}: {cell}")
            values = tuple(float(row[field]) for field in WEATHER_VALUES)
            require(all(map(isfinite, values)) and values[1] >= 0, f"Invalid weather: {clock} {key}")
            shared[clock][key] = values
    require(all(len(series) == len(cells) * len(dates) for series in shared.values()),
            "Missing shared Region 5 cell-days")
    return cells, shared


def utc_edges(date, clock):
    zone = ZoneInfo(clock)
    return tuple(datetime.combine(day, time.min, zone).astimezone(timezone.utc)
                 for day in (date, date + DAY))


def summaries(values):
    return {"median_abs": median(map(abs, values)), "max_abs": max(map(abs, values))}


def audit_daily_pairs(cells, shared, weights, population, dates):
    cells = sorted(cells)
    fields = {field: [] for field in WEATHER_VALUES}
    substituted = {field: [] for field in WEATHER_VALUES}
    hours = Counter()
    transition_dates = []
    for day in dates:
        east = utc_edges(day, EASTERN)
        central = utc_edges(day, CENTRAL)
        require(all(b - a == HOUR for a, b in zip(east, central, strict=True)),
                f"The two UTC window edges do not differ by one hour on {day}")
        length = (east[1] - east[0]) // HOUR
        require(length in (23, 24, 25), f"Unexpected local day length on {day}: {length}")
        hours[length] += 1
        if length != 24:
            transition_dates.append(day)
        for index, field in enumerate(WEATHER_VALUES):
            differences = [(cell, shared[CENTRAL][cell, day][index] - shared[EASTERN][cell, day][index])
                           for cell in cells]
            fields[field].extend(delta for _, delta in differences)
            # Replace Central means only in shared cells, keeping every resident weight fixed.
            substituted[field].append(-fsum(weights[CENTRAL][cell] * delta for cell, delta in differences)
                                      / population)
    return {
        "cell_date_pairs": len(cells) * len(dates),
        "clock_day_lengths_hours": dict(sorted(hours.items())),
        "interval_first_date": dates[0].isoformat(),
        "interval_last_date": dates[-1].isoformat(),
        "shared_cells": len(cells),
        "shared_residents_by_clock": {clock: int(fsum(weights[clock][cell] for cell in cells))
                                     for clock in (CENTRAL, EASTERN)},
        "central_minus_eastern_at_same_cell": {f: summaries(d) for f, d in fields.items()},
        "region5_change_if_shared_central_uses_eastern": {f: summaries(d) for f, d in substituted.items()},
    }, transition_dates


def read_source_values(source, cell, east_start, central_stop):
    """Read and check the exact UTC hours in the union of the two day windows."""
    start = east_start.replace(tzinfo=None)
    stop = central_stop.replace(tzinfo=None)
    length = (stop - start) // HOUR
    labels = [(start + n * HOUR).isoformat() for n in range(length)]
    native = source[["t2m", "d2m", "sp"]].sel(latitude=cell[0], longitude=cell[1] % 360,
                                            valid_time=slice(labels[0], labels[-1])).load()
    require([t.isoformat() for t in native.valid_time.to_index()] == labels,
            f"Unexpected ERA5 UTC times at {cell} on {east_start.date()}")
    adjusted = []
    for temperature, dewpoint, pressure in zip(*(native[field].values for field in ("t2m", "d2m", "sp")),
                                               strict=True):
        t, d, p = float(temperature), float(dewpoint), float(pressure)
        require(all(map(isfinite, (t, d, p))), f"Nonfinite ERA5 source field at {cell}")
        vapour = 611.21 * exp(17.502 * (d - 273.16) / (d - 32.19))
        require(0 < vapour < p, f"Invalid ERA5 vapour or surface pressure at {cell}")
        adjusted.append((t - 273.15, 622 * vapour / (p - 0.378 * vapour)))
    return adjusted


def audit_hourly_source(source, cells, dates, shared):
    for field, units in (("t2m", "K"), ("d2m", "K"), ("sp", "Pa")):
        require(source[field].attrs.get("units") == units and source[field].dtype.name == "float32",
                f"Unexpected ERA5 units or data type for {field}")
    mean_error = [0.0] * len(WEATHER_VALUES)
    delta_error = [0.0] * len(WEATHER_VALUES)
    utc_cell_hours = 0
    for cell in cells:
        for day in dates:
            hours = read_source_values(source, cell, utc_edges(day, EASTERN)[0], utc_edges(day, CENTRAL)[1])
            utc_cell_hours += len(hours)
            count = len(hours) - 1
            for index, column in enumerate(zip(*hours, strict=True)):
                mean_east, mean_central = fsum(column[:-1]) / count, fsum(column[1:]) / count
                actual_east = shared[EASTERN][cell, day][index]
                actual_central = shared[CENTRAL][cell, day][index]
                mean_error[index] = max(mean_error[index], abs(mean_east - actual_east),
                                        abs(mean_central - actual_central))
                delta = (column[-1] - column[0]) / count
                delta_error[index] = max(delta_error[index], abs((actual_central - actual_east) - delta))
    require(max(mean_error) <= SOURCE_MEAN_ATOL, "Sampled ERA5 local-day means did not match the delivery")
    require(max(delta_error) <= PAIR_DIFFERENCE_ATOL, "Sampled ERA5 clock differences did not match the delivery")
    return {"cells": cells, "dates": [d.isoformat() for d in dates], "cell_clock_days": 2 * len(cells) * len(dates),
            "unique_utc_cell_hours_per_field": utc_cell_hours,
            "max_abs_daily_mean_error": dict(zip(WEATHER_VALUES, mean_error, strict=True)),
            "max_abs_clock_difference_error": dict(zip(WEATHER_VALUES, delta_error, strict=True))}


def replay(path, hourly):
    climate = load_manifest()["unresolved"]["climate"]
    pin = climate["sha256"]["cell_daily.csv.gz"]
    verify_sha256(path, pin)
    weights, totals, pins = read_weights()
    region_weights = {clock: weights[REGION, clock] for clock in (CENTRAL, EASTERN)}
    dates = [NATIVE_START[REGION] + offset * DAY for offset in range(-LAG_DAYS, 7 * SOURCE_WEEKS)]
    cells, shared = read_shared_days(path, region_weights, dates)
    population = sum(totals[REGION, clock] for clock in region_weights)
    report, transition_dates = audit_daily_pairs(cells, shared, region_weights, population, dates)
    report.update({"cell_daily_sha256": pin, "us_weights_sha256": pins["retained-cells.csv"],
                   "hourly_snapshot": climate["snapshot"], "hourly_group": climate["group"]})
    if hourly:
        import icechunk
        import xarray as xr

        sample_cells = sorted({max(sorted(cells), key=weights[REGION, clock].get) for clock in region_weights})
        sample_dates = [dates[0], *transition_dates, dates[-1]]
        storage = icechunk.s3_storage(bucket="earthmover-icechunk-era5", prefix="icechunkV2",
                                      region="us-east-1", anonymous=True)
        repo = icechunk.Repository.open(storage).readonly_session(snapshot_id=climate["snapshot"])
        with xr.open_zarr(repo.store, group=climate["group"], consolidated=False, chunks=None) as source:
            report["sampled_hourly_comparison"] = audit_hourly_source(source, sample_cells, sample_dates, shared)
    return report


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("cell_daily", type=Path, help="pinned cell_daily.csv.gz from the measured ERA5 delivery")
    parser.add_argument("--check-hourly", action="store_true", help="verify selected cells and dates from Earthmover")
    args = parser.parse_args()
    try:
        result = replay(args.cell_daily, args.check_hourly)
    except (OSError, ValueError, KeyError, csv.Error, EOFError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(result, indent=2, sort_keys=True, allow_nan=False))


if __name__ == "__main__":
    main()
