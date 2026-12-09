#!/usr/bin/env python3
"""Compare propagated and screen-eligible predictor dates in pilot weather designs."""

import argparse
from collections import defaultdict
import csv
import json
from pathlib import Path

import numpy as np

from audit_pilot_observation_eligibility import SCREEN_NAMES, describe_week, eligible_for_screen
from check_analysis_inputs import load_manifest
from check_pilot_weather_join import DAY, LAG_DAYS, NATIVE_START, WEATHER_FIELDS, WEATHER_VALUES, read_table
from check_weekly_cutoffs import RETROSPECTIVE_CUTOFFS, parse_date
from export_pilot_fit_observations import FOLDS, fit_support
from export_pilot_target_exposure import read_staged_weeks


DESIGNS = ("shared", "mixed", "separate")
FEATURES = np.array(((1.0, 0.0), (0.5, 0.5)))


def days_between(start, end):
    return tuple(start + i * DAY for i in range((end - start).days + 1))


def read_inputs(bundle, weather_path):
    pins = load_manifest()["unresolved"]["climate"]
    weekly_pin = pins["weekly_panel_sha256"]
    weather_pin = pins["sha256"]["weather_daily.csv"]
    weeks = read_staged_weeks(bundle, ("count", "coverage", "source_outlier"), weekly_pin=weekly_pin)
    rows, digest = read_table(weather_path, WEATHER_FIELDS)
    if digest != weather_pin:
        raise ValueError("regional weather SHA-256 does not match the pinned pilot")
    weather = {
        (row["location_id"], parse_date(row["date"])): tuple(float(row[field]) for field in WEATHER_VALUES)
        for row in rows
    }
    training = defaultdict(list)
    for row in weeks:
        if row["strict_period"] == "train":
            training[row["location_id"]].append(describe_week(row))
    return training, weather, weekly_pin, weather_pin


def scaled_weather(weather, locations):
    first, last = RETROSPECTIVE_CUTOFFS[:2]
    reference_days = days_between(first, last)
    reference = np.asarray([weather[location, day] for location in locations for day in reference_days])
    scale = reference.std(axis=0)
    if not np.all(scale > 0):
        raise ValueError("retained training weather has a constant or invalid feature")
    return reference.mean(axis=0), scale


def design_block(weather, location, days, lag, mean, scale):
    values = np.asarray([weather[location, day - lag * DAY] for day in days])
    features = np.tanh(((values - mean) / scale) @ FEATURES.T)
    # Location centering removes both the training-reference offset and a free intercept.
    features -= features.mean(axis=0)
    temperature, joint = features.T
    zero = np.zeros(len(days))
    if location.startswith("JP-"):
        return (features, np.column_stack((temperature, joint, zero)),
                np.column_stack((features, zero, zero)))
    return (features, np.column_stack((temperature, zero, joint)),
            np.column_stack((zero, zero, features)))


def spectrum(blocks):
    matrix = np.concatenate(blocks, axis=0)
    _, singular, directions = np.linalg.svd(matrix, full_matrices=False)
    tolerance = max(matrix.shape) * np.finfo(matrix.dtype).eps * singular[0]
    rank = int(np.count_nonzero(singular > tolerance))
    return rank, singular[:rank] / np.sqrt(len(matrix)), directions[rank - 1]


def compare_training_weather(bundle, weather_path):
    training, weather, weekly_pin, weather_pin = read_inputs(bundle, weather_path)
    results = []
    for target in FOLDS:
        locations = sorted(fit_support(target, "training")[0])
        mean, scale = scaled_weather(weather, locations)
        for lag in (0, LAG_DAYS):
            for screen in SCREEN_NAMES:
                propagated_blocks, eligible_blocks = [], []
                location_counts = {}
                for location in locations:
                    retained = [week for week in training[location] if eligible_for_screen(week, screen)]
                    contribution_days = [
                        day for week in retained
                        for day in days_between(parse_date(week["week_start"]), parse_date(week["week_end"]))
                    ]
                    propagation_days = days_between(NATIVE_START[location], contribution_days[-1])
                    location_counts[location] = {
                        "propagated": len(propagation_days),
                        "in_eligible_weeks": len(contribution_days),
                    }
                    propagated_blocks.append(design_block(weather, location, propagation_days, lag, mean, scale))
                    eligible_blocks.append(design_block(weather, location, contribution_days, lag, mean, scale))
                for index, design in enumerate(DESIGNS):
                    full_rank, full, full_dir = spectrum([block[index] for block in propagated_blocks])
                    kept_rank, kept, kept_dir = spectrum([block[index] for block in eligible_blocks])
                    # Use the shorter angle between the two sign-equivalent directions.
                    gap = min(np.linalg.norm(full_dir - kept_dir), np.linalg.norm(full_dir + kept_dir))
                    angle = np.degrees(2 * np.arcsin(min(1.0, gap / 2)))
                    results.append({
                        "target": target, "lag_days": lag, "screen": screen, "design": design,
                        "location_day_counts": location_counts,
                        "propagation_rank": full_rank, "eligible_rank": kept_rank,
                        "propagation_normalised_singular_values": full.tolist(),
                        "eligible_normalised_singular_values": kept.tolist(),
                        "weak_direction_angle_degrees": float(angle),
                    })
    return {"weekly_sha256": weekly_pin, "regional_weather_sha256": weather_pin,
            "numpy": np.__version__, "results": results}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="directory produced by stage_first_panel.py")
    parser.add_argument("weather", type=Path, help="pinned regional weather_daily.csv")
    args = parser.parse_args()
    try:
        receipt = compare_training_weather(args.bundle, args.weather)
    except (OSError, ValueError, TypeError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(receipt, sort_keys=True, separators=(",", ":")))


if __name__ == "__main__":
    main()
