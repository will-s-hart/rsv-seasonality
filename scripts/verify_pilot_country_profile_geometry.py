#!/usr/bin/env python3
"""Check a saved mixed country profile's geometry against pinned training weather."""

import argparse
import csv
from io import StringIO
import json
import math
from pathlib import Path
import tomllib

import numpy as np

from audit_pilot_observation_eligibility import SCREEN_NAMES, eligible_for_screen
from check_pilot_profile_score_provenance import LAWS, pair_profiles, read_verified
from check_pilot_weather_join import DAY, LAG_DAYS, NATIVE_START
from check_weekly_cutoffs import RETROSPECTIVE_CUTOFFS, parse_date
from compare_pilot_training_weather import days_between, design_block, read_inputs, scaled_weather
from export_pilot_fit_observations import FOLDS, fit_support
from pilot_country_contrast_grid import COEFFICIENTS, RMS_GRID, profile_coordinates


GEOMETRY_TOLERANCE = 1e-10
COEFFICIENT_TOLERANCE = 1e-8


def country_geometry(training, weather, locations, screen, lag):
    if {location.startswith("JP-") for location in locations} != {False, True}:
        raise ValueError("the mixed country profile requires retained locations in both countries")
    mean, scale = scaled_weather(weather, locations)
    blocks, supports = [], {}
    for location in locations:
        eligible = [week for week in training[location] if eligible_for_screen(week, screen)]
        if not eligible:
            raise ValueError(f"{location}: no eligible training weeks")
        last_day = max(parse_date(week["week_end"]) for week in eligible)
        model_days = days_between(NATIVE_START[location], last_day)
        blocks.append(design_block(weather, location, model_days, lag, mean, scale)[1])
        supports[location] = {
            "training_weeks": len(eligible),
            "model_days": len(model_days),
            "first_model_date": model_days[0].isoformat(),
            "last_model_date": last_day.isoformat(),
            "first_predictor_date": (model_days[0] - lag * DAY).isoformat(),
            "last_predictor_date": (last_day - lag * DAY).isoformat(),
        }
    return mean, scale, supports, profile_coordinates(blocks)["rms_per_unit_difference"]


def verify_grid(profiles, origin, rms_per_unit):
    origin_difference = float(origin[2] - origin[1])
    coordinates = sorted({0.0, *(origin_difference + rms / rms_per_unit for rms in RMS_GRID)})
    if not all(map(math.isfinite, coordinates)):
        raise ValueError("run.toml: nonfinite country grid from the binomial origin")
    pairs = {
        index: pair["binomial"] for (path, index), pair in pair_profiles(profiles).items()
        if path == "country"
    }
    if set(pairs) != set(range(1, len(coordinates) + 1)):
        raise ValueError("profiles.csv: expected all country grid indices for both laws")
    for index, expected in enumerate(coordinates, start=1):
        recorded = pairs[index]["coordinate"]
        expected_rms = (expected - origin_difference) * rms_per_unit
        if (expected == 0 and recorded != 0
                or not math.isclose(recorded, expected, rel_tol=0.0, abs_tol=GEOMETRY_TOLERANCE)
                or not math.isclose(pairs[index]["signed_rms_from_binomial_origin"], expected_rms,
                                    rel_tol=0.0, abs_tol=GEOMETRY_TOLERANCE)):
            raise ValueError(f"profiles.csv: country index {index} disagrees with the retained weather grid")

    reader = csv.DictReader(StringIO(profiles.decode("utf-8"), newline=""), strict=True)
    for row in reader:
        if row["path"] != "country":
            continue
        difference = float(row["us_joint"]) - float(row["japan_joint"])
        if not math.isclose(difference, float(row["coordinate"]), rel_tol=0.0, abs_tol=COEFFICIENT_TOLERANCE):
            raise ValueError(f"profiles.csv: {row['law']} coefficients disagree at index {row['index']}")
    return coordinates


def verify_country_profile_geometry(bundle, weather_path, directory, run_sha, target, screen, lag):
    run = tomllib.loads(read_verified(directory, "run.toml", run_sha).decode("utf-8"))
    if (run["target"] != target or run["design"] != "mixed"
            or run["training_only"] is not True or run["synthetic"] is not False):
        raise ValueError(f"run.toml: expected a measured mixed training profile for target {target}")
    if run["screen"] != screen or type(run["lag_days"]) is not int or run["lag_days"] != lag:
        raise ValueError("run.toml: screen or lag differs from the requested comparison")
    training, weather, weekly_pin, weather_pin = read_inputs(bundle, weather_path)
    if run["weekly_sha256"] != weekly_pin or run["weather_sha256"] != weather_pin:
        raise ValueError("run.toml: weekly or weather digest differs from the release pin")

    locations, _ = fit_support(target, "training")
    mean, scale, supports, rms_per_unit = country_geometry(training, weather, sorted(locations), screen, lag)
    for field, expected in (("weather_mean", mean), ("weather_sd", scale)):
        recorded = np.asarray(run[field], dtype=float)
        if recorded.shape != expected.shape or not np.allclose(
            recorded, expected, rtol=0.0, atol=GEOMETRY_TOLERANCE,
        ):
            raise ValueError(f"run.toml: {field} disagrees with retained training weather")
    for field, support_field in (("propagation_start", "first_model_date"), ("propagation_end", "last_model_date")):
        if run[field] != {location: support[support_field] for location, support in supports.items()}:
            raise ValueError(f"run.toml: {field} disagrees with the retained native training intervals")

    origin = np.asarray(run["binomial_origin"], dtype=float)
    if origin.shape != (len(COEFFICIENTS),) or not np.isfinite(origin).all():
        raise ValueError("run.toml: invalid binomial origin")
    profiles_pin = run["output_sha256"]["profiles.csv"]
    profiles = read_verified(directory, "profiles.csv", profiles_pin)
    coordinates = verify_grid(profiles, origin, rms_per_unit)
    reference_first, reference_last = RETROSPECTIVE_CUTOFFS[:2]
    return {
        "run_sha256": run_sha,
        "profiles_sha256": profiles_pin,
        "weekly_sha256": weekly_pin,
        "weather_sha256": weather_pin,
        "target": target,
        "screen": screen,
        "lag_days": lag,
        "scale_reference_start": reference_first.isoformat(),
        "scale_reference_end": reference_last.isoformat(),
        "weather_mean": mean.tolist(),
        "weather_sd": scale.tolist(),
        "supports": supports,
        "rms_per_unit_country_difference": rms_per_unit,
        "country_coordinates": coordinates,
        "verified_country_fits": len(LAWS) * len(coordinates),
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="directory produced by stage_first_panel.py")
    parser.add_argument("weather", type=Path, help="released measured weather_daily.csv")
    parser.add_argument("directory", type=Path, help="run.toml and profiles.csv")
    parser.add_argument("--run-sha256", required=True, help="independently supplied run.toml SHA-256")
    parser.add_argument("--target", choices=FOLDS, default="none", help="expected held location")
    parser.add_argument("--screen", choices=SCREEN_NAMES, default="baseline", help="expected training screen")
    parser.add_argument("--lag", type=int, choices=range(LAG_DAYS + 1), default=0, help="expected weather lag in days")
    args = parser.parse_args()
    try:
        receipt = verify_country_profile_geometry(
            args.bundle, args.weather, args.directory, args.run_sha256, args.target, args.screen, args.lag,
        )
    except (OSError, ValueError, KeyError, TypeError, csv.Error, np.linalg.LinAlgError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(receipt, indent=2, sort_keys=True, allow_nan=False))


if __name__ == "__main__":
    main()
