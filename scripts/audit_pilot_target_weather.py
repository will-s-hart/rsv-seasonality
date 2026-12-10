#!/usr/bin/env python3
"""Measure joint daily weather support in the six geographic pilot folds."""

import argparse
from collections import defaultdict
import csv
from datetime import date
from hashlib import sha256
import json
from pathlib import Path
from tempfile import TemporaryDirectory
import tomllib

import numpy as np

from audit_pilot_observation_eligibility import (
    ROW_FIELDS, SCREEN_NAMES, describe_week, eligible_for_screen,
)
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
SCREENED_DAY_FIELDS = ("screen", *DAY_FIELDS, "nearest_model_date")
REFERENCE_FIELDS = (
    "target", "screen", "lag_days", "location_id", "model_date", "weather_date",
    "reference_year", "temperature_standardised", "humidity_standardised",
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
    if len(np.unique(years)) < 2:
        raise ValueError("leave-year-out reference needs at least two model years")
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


def eligible_predictor_keys(training, retained, screen, lag):
    """Keep complete eligible weeks; shift predictors without changing model-year blocks."""
    keys = []
    for loc in retained:
        days = sorted({parse_date(week["week_start"]) + offset * DAY
                       for week in training[loc] if eligible_for_screen(week, screen)
                       for offset in range(7)})
        if not days:
            raise ValueError(f"{loc}: no eligible training days under {screen}")
        keys.extend((loc, day, day - lag * DAY) for day in days)
    return keys


def compare_screened(writer, reference_writer, target, held, retained, weeks, weather,
                     lags, screens, training, mean, scale):
    report = {}
    for screen in screens:
        by_target = {loc: {} for loc in held}
        for lag in lags:
            keys = eligible_predictor_keys(training, retained, screen, lag)
            reference = (np.array([weather[loc, day] for loc, _, day in keys]) - mean) / scale
            # A lag-seven predictor for 1 January belongs to the 1 January model year,
            # so the whole held model year stays excluded across all locations.
            years = np.array([day.year for _, day, _ in keys])
            countries = np.array([loc.startswith("JP-") for loc, _, _ in keys])
            for (loc, model_day, weather_day), point in zip(keys, reference, strict=True):
                reference_writer.writerow((target, screen, lag, loc, model_day, weather_day,
                                           model_day.year, *point))
            for loc in held:
                days = model_days(weeks[loc])
                weather_days = [day - lag * DAY for day, _ in days]
                values = np.array([weather[loc, day] for day in weather_days])
                points = (values - mean) / scale
                pools = {"all_retained": np.ones(len(keys), dtype=bool)}
                country_pool = countries == loc.startswith("JP-")
                if country_pool.any():
                    pools["same_country"] = country_pool
                for pool, mask in pools.items():
                    pool_keys = [key for key, keep in zip(keys, mask, strict=True) if keep]
                    benchmark = reference_distances(reference[mask], years[mask])
                    threshold = float(np.quantile(benchmark, 0.95))
                    distances, indices = nearest(points, reference[mask])
                    by_target[loc].setdefault(pool, {})[str(lag)] = {
                        "reference_days": len(pool_keys), "reference_p95": threshold,
                        "summaries": summaries(days, distances, threshold),
                    }
                    for (day, period), weather_day, value, point, distance, index in zip(
                        days, weather_days, values, points, distances, indices, strict=True,
                    ):
                        neighbour, neighbour_model_day, neighbour_weather_day = pool_keys[index]
                        writer.writerow((screen, target, loc, lag, period,
                                         SEASONS[(day.month % 12) // 3], day, weather_day,
                                         *value, *point, pool, neighbour, neighbour_weather_day,
                                         distance, threshold, neighbour_model_day))
        report[screen] = by_target
    return report


def compare_target(writer, target, held, retained, weeks, weather, lags, *,
                   screened_writer=None, reference_writer=None, screens=(), training=None):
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
    if screens:
        report["screened_targets"] = compare_screened(
            screened_writer, reference_writer, target, held, retained, weeks, weather,
            lags, screens, training, mean, scale,
        )
    return report


def audit(weekly, weather_file, output, lags, screens=()):
    if not lags or any(lag not in range(LAG_DAYS + 1) for lag in lags):
        raise ValueError("choose fixed lags from zero through seven")
    if any(screen not in SCREEN_NAMES for screen in screens):
        raise ValueError("unknown observation screen")
    if output.exists() or output.is_symlink():
        raise ValueError("choose a new output directory")
    with MANIFEST.open("rb") as stream:
        pins = tomllib.load(stream)["unresolved"]["climate"]
    panel, weekly_sha256 = read_table(weekly, WEEK_FIELDS | (ROW_FIELDS if screens else set()))
    rows, weather_sha256 = read_table(weather_file, WEATHER_FIELDS)
    if (weekly_sha256, weather_sha256) != (pins["weekly_panel_sha256"], pins["sha256"]["weather_daily.csv"]):
        raise ValueError("weekly panel or regional weather digest differs from the pilot pin")
    weeks = panel_weeks(panel)
    training = {loc: [] for loc in NATIVE_START}
    if screens:
        # No target outcomes or evaluation screens enter the reference selection.
        for row in panel:
            if row["strict_period"] == "train":
                training[row["location_id"]].append(describe_week(row))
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
    if screens:
        summary.update({
            "screens": list(screens), "screened_reference_year": "model_date calendar year",
            "screened_reference": "lagged predictors inside eligible complete training weeks",
            "scaling": "fixed retained-location 2013-2016 calendar; population standard deviations",
            "script_sha256": sha256(Path(__file__).read_bytes()).hexdigest(),
        })
    output.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(dir=output.parent) as temp:
        staged = Path(temp) / "support"
        staged.mkdir()
        with (staged / "days.csv").open("w", encoding="utf-8", newline="") as stream, \
             (staged / "screened_days.csv").open("w", encoding="utf-8", newline="") as screened, \
             (staged / "screened_reference.csv").open("w", encoding="utf-8", newline="") as reference:
            writer = csv.writer(stream, lineterminator="\n")
            screened_writer = csv.writer(screened, lineterminator="\n")
            reference_writer = csv.writer(reference, lineterminator="\n")
            writer.writerow(DAY_FIELDS)
            screened_writer.writerow(SCREENED_DAY_FIELDS)
            reference_writer.writerow(REFERENCE_FIELDS)
            for target in FOLDS:
                retained, held = fold_locations(target)
                if held:
                    summary["folds"][target] = compare_target(
                        writer, target, sorted(held), sorted(retained), weeks, weather, lags,
                        screened_writer=screened_writer, reference_writer=reference_writer,
                        screens=screens, training=training,
                    )
        summary["output_sha256"] = {
            name: sha256((staged / name).read_bytes()).hexdigest()
            for name in ("days.csv", "screened_days.csv", "screened_reference.csv")
        }
        (staged / "summary.json").write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")
        staged.rename(output)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("weekly", type=Path)
    parser.add_argument("regional_weather", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--lag", type=int, action="append", choices=range(LAG_DAYS + 1),
                        help="fixed predictor lag in days, repeatable (default: 0 and 7)")
    parser.add_argument("--screen", choices=SCREEN_NAMES, action="append",
                        help="also compare eligible training predictors; repeat for multiple screens")
    args = parser.parse_args()
    try:
        audit(args.weekly, args.regional_weather, args.output,
              sorted(set(args.lag or [0, LAG_DAYS])), sorted(set(args.screen or [])))
    except (OSError, ValueError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")


if __name__ == "__main__":
    main()
