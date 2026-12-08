#!/usr/bin/env python3
"""Measure joint daily weather support in the six geographic pilot folds."""

import argparse
from collections import defaultdict
import csv
from datetime import date
import json
from pathlib import Path
from tempfile import TemporaryDirectory
import tomllib

import numpy as np

from check_pilot_weather_join import (
    DAY, LAG_DAYS, NATIVE_START, WEATHER_FIELDS, WEATHER_VALUES, WEEK_FIELDS,
    panel_weeks, parse_date, read_table,
)
from check_weekly_cutoffs import RETROSPECTIVE_CUTOFFS
from export_pilot_fit_observations import FOLDS, fold_locations


MANIFEST = Path(__file__).resolve().parents[1] / "data" / "analysis-inputs.toml"
REFERENCE_START, REFERENCE_END = RETROSPECTIVE_CUTOFFS[:2]
REFERENCE_DAYS = tuple(
    REFERENCE_START + i * DAY for i in range((REFERENCE_END - REFERENCE_START).days + 1)
)
SEASONS = ("DJF", "MAM", "JJA", "SON")
DAY_FIELDS = (
    "target", "location_id", "lag_days", "period", "season", "model_date", "weather_date",
    *WEATHER_VALUES, "temperature_standardised", "humidity_standardised", "pool",
    "nearest_location_id", "nearest_date", "distance", "reference_p95",
)


def nearest(points, reference):
    distances = np.empty(len(points))
    indices = np.empty(len(points), dtype=int)
    for start in range(0, len(points), 128):
        batch = slice(start, start + 128)
        squared = ((points[batch, None, :] - reference[None, :, :]) ** 2).sum(axis=2)
        indices[batch] = squared.argmin(axis=1)
        distances[batch] = np.sqrt(squared.min(axis=1))
    return distances, indices


def reference_distances(values, years):
    """Compare each reference day with only days outside its calendar year."""
    distances = np.empty(len(values))
    for year in np.unique(years):
        held = years == year
        distances[held], _ = nearest(values[held], values[~held])
    return distances


def model_days(weeks):
    opening = min(weeks)
    return [
        (start + offset * DAY, "opening" if start == opening and period == "unassigned" else period)
        for start, period in sorted(weeks.items()) for offset in range(7)
    ]


def summaries(days, distances, threshold):
    groups = defaultdict(list)
    for (day, period), distance in zip(days, distances, strict=True):
        groups[period, "all"].append(distance)
        groups[period, SEASONS[(day.month % 12) // 3]].append(distance)
    records = []
    for (period, season), values in sorted(groups.items()):
        above = int(np.count_nonzero(np.asarray(values) > threshold))
        records.append({
            "period": period, "season": season, "days": len(values),
            "median": float(np.median(values)), "p95": float(np.quantile(values, 0.95)),
            "above_reference_p95": above, "fraction_above_reference_p95": above / len(values),
        })
    return records


def compare_target(writer, target, held, retained, weeks, weather, lags):
    keys = [(loc, day) for loc in retained for day in REFERENCE_DAYS]
    raw = np.array([weather[key] for key in keys])
    mean, scale = raw.mean(axis=0), raw.std(axis=0)
    if np.any(scale <= 0):
        raise ValueError(f"{target}: constant retained weather")
    standardised = (raw - mean) / scale
    reference_years = np.array([day.year for _, day in keys])
    countries = np.array([loc.startswith("JP-") for loc, _ in keys])
    report = {"retained_locations": retained, "weather_mean": mean.tolist(),
              "weather_sd": scale.tolist(), "targets": {}}
    for loc in held:
        days = model_days(weeks[loc])
        country_pool = countries == loc.startswith("JP-")
        pools = {"all_retained": np.ones(len(keys), dtype=bool)}
        if country_pool.any():
            pools["same_country"] = country_pool
        pool_reports = {}
        for pool, mask in pools.items():
            reference = standardised[mask]
            pool_keys = [key for key, included in zip(keys, mask, strict=True) if included]
            threshold = float(np.quantile(reference_distances(reference, reference_years[mask]), 0.95))
            by_lag = {}
            for lag in lags:
                weather_days = [day - lag * DAY for day, _ in days]
                values = np.array([weather[loc, day] for day in weather_days])
                points = (values - mean) / scale
                distances, indices = nearest(points, reference)
                by_lag[str(lag)] = summaries(days, distances, threshold)
                for (day, period), weather_day, value, point, distance, index in zip(
                    days, weather_days, values, points, distances, indices, strict=True,
                ):
                    writer.writerow((
                        target, loc, lag, period, SEASONS[(day.month % 12) // 3], day, weather_day,
                        *value, *point, pool, *pool_keys[index], distance, threshold,
                    ))
            pool_reports[pool] = {
                "reference_days": len(pool_keys), "reference_p95": threshold, "lags": by_lag,
            }
        report["targets"][loc] = pool_reports
    return report


def audit(weekly, weather_file, output, lags):
    if output.exists() or output.is_symlink():
        raise ValueError("choose a new output directory")
    with MANIFEST.open("rb") as stream:
        pins = tomllib.load(stream)["unresolved"]["climate"]
    panel, weekly_sha256 = read_table(weekly, WEEK_FIELDS)
    rows, weather_sha256 = read_table(weather_file, WEATHER_FIELDS)
    if (weekly_sha256, weather_sha256) != (pins["weekly_panel_sha256"], pins["sha256"]["weather_daily.csv"]):
        raise ValueError("weekly panel or regional weather digest differs from the pilot pin")
    weeks = panel_weeks(panel)
    weather = {
        (row["location_id"], parse_date(row["date"])): tuple(float(row[field]) for field in WEATHER_VALUES)
        for row in rows
    }
    if set(weather) != {
        (loc, start + offset * DAY) for loc, start in NATIVE_START.items()
        for offset in range(-LAG_DAYS, 7 * len(weeks[loc]))
    } or len(weather) != len(rows) or not np.isfinite(list(weather.values())).all():
        raise ValueError("regional weather needs one finite row per native or lag date")

    summary = {
        "weekly_sha256": weekly_sha256, "weather_sha256": weather_sha256,
        "weather_columns": WEATHER_VALUES, "numpy": np.__version__,
        "reference_start": REFERENCE_START.isoformat(), "reference_end": REFERENCE_END.isoformat(),
        "lag_days": lags, "folds": {},
    }
    output.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(dir=output.parent) as temp:
        staged = Path(temp) / "support"
        staged.mkdir()
        with (staged / "days.csv").open("w", encoding="utf-8", newline="") as stream:
            writer = csv.writer(stream, lineterminator="\n")
            writer.writerow(DAY_FIELDS)
            for target in FOLDS:
                retained, held = fold_locations(target)
                if held:
                    summary["folds"][target] = compare_target(
                        writer, target, sorted(held), sorted(retained), weeks, weather, lags,
                    )
        (staged / "summary.json").write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")
        staged.rename(output)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("weekly", type=Path)
    parser.add_argument("regional_weather", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--lag", type=int, action="append", choices=range(LAG_DAYS + 1),
                        help="fixed predictor lag in days, repeatable (default: 0 and 7)")
    args = parser.parse_args()
    try:
        audit(args.weekly, args.regional_weather, args.output, sorted(set(args.lag or [0, LAG_DAYS])))
    except (OSError, ValueError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")


if __name__ == "__main__":
    main()
