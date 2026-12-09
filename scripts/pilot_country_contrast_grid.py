#!/usr/bin/env python3
"""Scale the pilot's mixed-design country contrast on baseline training weather."""

import argparse
import csv
import json
from pathlib import Path

import numpy as np

from audit_pilot_observation_eligibility import eligible_for_screen
from check_pilot_weather_join import LAG_DAYS, NATIVE_START
from check_weekly_cutoffs import parse_date
from compare_pilot_training_weather import (
    days_between,
    design_block,
    read_inputs,
    scaled_weather,
    spectrum,
)
from export_pilot_fit_observations import FOLDS, fit_support


COEFFICIENTS = ("temperature", "japan_joint", "us_joint")
CONTRAST = np.array((0.0, -1.0, 1.0))
NUISANCE = np.array(((1.0, 0.0), (0.0, 1.0), (0.0, 1.0)))
RMS_GRID = (-0.020, -0.010, 0.0, 0.010, 0.020)


def profile_coordinates(blocks):
    matrix = np.concatenate(blocks, axis=0)
    rank, singular, weak = spectrum(blocks)
    if rank != len(COEFFICIENTS):
        raise ValueError("country contrast needs a full-rank mixed design")

    # A unit US-minus-Japan difference initially moves the two joint weights equally.
    unit_shift = CONTRAST / (CONTRAST @ CONTRAST)
    fixed_response = matrix @ unit_shift
    nuisance_response = matrix @ NUISANCE
    # Allow changes to the shared temperature and common joint weights.
    nuisance_shift = np.linalg.lstsq(nuisance_response, -fixed_response, rcond=None)[0]
    minimum_shift = unit_shift + NUISANCE @ nuisance_shift
    root_days = np.sqrt(len(matrix))
    profiled_rms = float(np.linalg.norm(matrix @ minimum_shift) / root_days)
    if not np.isfinite(profiled_rms) or profiled_rms <= 0:
        raise ValueError("country contrast needs a positive finite residual RMS")

    # Fix the sign by making the largest-magnitude coefficient positive.
    weak = weak * np.sign(weak[np.argmax(np.abs(weak))])
    return {
        "days": len(matrix),
        "rms_per_unit_difference": profiled_rms,
        "rms_per_unit_difference_with_common_weights_fixed": float(
            np.linalg.norm(fixed_response) / root_days
        ),
        "minimum_response_shift_per_unit_difference": minimum_shift.tolist(),
        "country_difference_grid": [rms / profiled_rms for rms in RMS_GRID],
        "unit_weak_direction": weak.tolist(),
        "weak_coefficient_grid": [float(rms / singular[-1]) for rms in RMS_GRID],
        "weak_direction_country_difference": float(CONTRAST @ weak),
    }


def country_contrast_grid(bundle, weather_path):
    training, weather, weekly_pin, weather_pin = read_inputs(bundle, weather_path)
    results = []
    for target in FOLDS:
        locations = sorted(fit_support(target, "training")[0])
        if len({location.startswith("JP-") for location in locations}) != 2:
            continue
        mean, scale = scaled_weather(weather, locations)
        dates = {}
        for location in locations:
            last = max(
                parse_date(week["week_end"]) for week in training[location]
                if eligible_for_screen(week, "baseline")
            )
            dates[location] = days_between(NATIVE_START[location], last)
        for lag in (0, LAG_DAYS):
            blocks = [
                design_block(weather, location, dates[location], lag, mean, scale)[1]
                for location in locations
            ]
            results.append({"target": target, "lag_days": lag, **profile_coordinates(blocks)})
    return {
        "weekly_sha256": weekly_pin,
        "regional_weather_sha256": weather_pin,
        "screen": "baseline",
        "coefficient_order": COEFFICIENTS,
        "signed_within_location_rms_grid": RMS_GRID,
        "results": results,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="directory produced by stage_first_panel.py")
    parser.add_argument("weather", type=Path, help="pinned regional weather_daily.csv")
    args = parser.parse_args()
    try:
        receipt = country_contrast_grid(args.bundle, args.weather)
    except (OSError, ValueError, TypeError, KeyError, csv.Error, np.linalg.LinAlgError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(receipt, sort_keys=True, separators=(",", ":")))


if __name__ == "__main__":
    main()
