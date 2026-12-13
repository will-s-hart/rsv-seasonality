#!/usr/bin/env python3
"""Verify a measured pilot training profile's published inputs against the release pins."""

import argparse
from collections import Counter
import csv
from io import StringIO
import json
from pathlib import Path
import tomllib

from check_analysis_inputs import load_manifest
from check_pilot_profile_score_provenance import read_verified
from export_pilot_fit_observations import FOLDS, fit_observations, fold_locations, write_observations
from export_pilot_target_exposure import SOURCE_EXPOSURE
from verify_pilot_training_keys import verify_training_keys


def check_profile_inputs(bundle, weather, directory, run_sha, inventory, *, target="none"):
    run = tomllib.loads(read_verified(directory, "run.toml", run_sha).decode("utf-8"))
    if run["target"] != target or run["training_only"] is not True or run["synthetic"] is not False:
        raise ValueError(f"run.toml: expected a measured training profile for target {target}")

    climate = inventory["unresolved"]["climate"]
    weekly_pin = climate["weekly_panel_sha256"]
    weather_pin = climate["sha256"]["weather_daily.csv"]
    release_demography_pins = inventory["pilot_demography"]["sha256"]
    if run["weekly_sha256"] != weekly_pin:
        raise ValueError("run.toml: weekly SHA-256 does not match the release pin")
    if run["weather_sha256"] != weather_pin:
        raise ValueError("run.toml: measured weather SHA-256 does not match the release pin")
    if set(release_demography_pins) != SOURCE_EXPOSURE.keys():
        raise ValueError("analysis input manifest: expected demography pins for all four locations")
    retained, _ = fold_locations(target)
    demography_pins = {location: pin for location, pin in release_demography_pins.items() if location in retained}
    if run["demography_sha256"] != demography_pins:
        raise ValueError("run.toml: daily demography SHA-256 values do not match the flat release pins")
    read_verified(weather.parent, weather.name, weather_pin)
    for location, expected in demography_pins.items():
        read_verified(bundle, f"demography/{location}.csv", expected)

    screen = run["screen"]
    hashes = run["output_sha256"]
    key_receipt = verify_training_keys(
        bundle, directory / "training-keys.csv", screen, weekly_pin,
        target=target, include_denominators=True,
    )
    if key_receipt["training_keys_sha256"] != hashes["training-keys.csv"]:
        raise ValueError("training-keys.csv: SHA-256 mismatch")

    observations = fit_observations(bundle, target, "training", screen=screen, weekly_pin=weekly_pin)
    expected_csv = StringIO(newline="")
    write_observations(expected_csv, observations)
    observations_pin = hashes["training-observations.csv"]
    actual_csv = read_verified(directory, "training-observations.csv", observations_pin)
    if actual_csv != expected_csv.getvalue().encode("utf-8"):
        raise ValueError("training-observations.csv: rows do not match the pinned training export")

    return {
        "run_sha256": run_sha,
        "run_commit": run["commit"],
        "weather_sha256": weather_pin,
        "demography_sha256": demography_pins,
        "training_observations_sha256": observations_pin,
        "training_observations_by_location": dict(Counter(row["location_id"] for row in observations)),
        "training_key_receipt": key_receipt,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="directory produced by stage_first_panel.py")
    parser.add_argument("weather", type=Path, help="released measured weather_daily.csv")
    parser.add_argument("directory", type=Path, help="run record and both training CSVs")
    parser.add_argument("--run-sha256", required=True, help="independently supplied run.toml SHA-256")
    parser.add_argument("--target", choices=FOLDS, default="none", help="expected held location or country")
    args = parser.parse_args()
    try:
        receipt = check_profile_inputs(
            args.bundle, args.weather, args.directory, args.run_sha256, load_manifest(), target=args.target,
        )
    except (OSError, ValueError, KeyError, TypeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(receipt, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
