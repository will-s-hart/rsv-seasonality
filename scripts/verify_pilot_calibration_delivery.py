#!/usr/bin/env python3
"""Verify a pilot calibration's fixed prediction and exact held-location inputs."""

import argparse
import csv
from io import StringIO
import json
from pathlib import Path
import re
import tomllib

from audit_pilot_observation_eligibility import SCREEN_NAMES
from check_analysis_inputs import load_manifest
from export_pilot_fit_observations import fit_observations, write_observations
from export_pilot_target_exposure import TARGETS
from verify_pilot_fixed_prediction import read_pinned
from verify_pilot_prediction_exposure import verify_prediction_exposure
from verify_pilot_training_keys import DENOMINATOR_UNITS


def verify_calibration_delivery(bundle, target, screen, prediction, exposure, producer,
                                observations, calibration, pins, inventory):
    if target not in TARGETS or screen not in SCREEN_NAMES:
        raise ValueError("calibration needs an agreed geographic target and observation screen")
    prediction_receipt = verify_prediction_exposure(
        target, exposure, prediction, producer, pins["producer"], inventory,
    )
    run = tomllib.loads(read_pinned(calibration, pins["calibration"]))
    if not isinstance(run["commit"], str) or not re.fullmatch(r"[0-9a-f]{40}", run["commit"]):
        raise ValueError(f"{calibration.name}: expected a full Git commit")
    expected_settings = {
        key: prediction_receipt[key] for key in (
            "target", "weekly_sha256", "prediction_exposure_sha256", "prediction_sha256", "prediction_run_sha256",
        )
    }
    for field, expected in {**expected_settings, "role": "calibration", "screen": screen}.items():
        if run.get(field) != expected:
            raise ValueError(f"{calibration.name}: {field} disagrees with the requested calibration")
    actual = read_pinned(observations, run["calibration_observations_sha256"])
    held = fit_observations(bundle, target, "calibration", screen=screen, weekly_pin=run["weekly_sha256"])
    expected_csv = StringIO(newline="")
    write_observations(expected_csv, held)
    if actual != expected_csv.getvalue():
        raise ValueError(f"{observations.name}: rows disagree with the pinned held-location calibration export")

    coverage = {}
    for location in TARGETS[target]:
        rows = [row for row in held if row["location_id"] == location]
        if not rows:
            raise ValueError(f"{location}: no eligible calibration weeks")
        coverage[location] = {
            "weeks": len(rows),
            "denominator": sum(int(row["denominator"]) for row in rows),
            "unit": DENOMINATOR_UNITS[rows[0]["denominator_kind"]],
        }
    return {
        "prediction": prediction_receipt,
        "calibration": {
            "commit": run["commit"],
            "run_sha256": pins["calibration"],
            "screen": screen,
            "observations_sha256": run["calibration_observations_sha256"],
            "eligible_training_by_location": coverage,
        },
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="directory produced by stage_first_panel.py")
    parser.add_argument("--target", choices=TARGETS, required=True)
    parser.add_argument("--screen", choices=SCREEN_NAMES, required=True)
    parser.add_argument("--prediction", type=Path, required=True)
    parser.add_argument("--prediction-exposure", type=Path, required=True)
    parser.add_argument("--producer-run", type=Path, required=True)
    parser.add_argument("--producer-run-sha256", required=True, help="published prediction run record digest")
    parser.add_argument("--calibration-observations", type=Path, required=True)
    parser.add_argument("--calibration-run", type=Path, required=True)
    parser.add_argument("--calibration-run-sha256", required=True, help="published calibration run record digest")
    args = parser.parse_args()
    try:
        receipt = verify_calibration_delivery(
            args.bundle, args.target, args.screen, args.prediction, args.prediction_exposure, args.producer_run,
            args.calibration_observations, args.calibration_run,
            {"producer": args.producer_run_sha256, "calibration": args.calibration_run_sha256}, load_manifest(),
        )
    except (OSError, ValueError, KeyError, TypeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(receipt, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
