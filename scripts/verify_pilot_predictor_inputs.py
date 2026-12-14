#!/usr/bin/env python3
"""Verify the released inputs for a pilot fold and optionally its delivered prediction."""

import argparse
import csv
from hashlib import sha256
from io import StringIO
import json
from pathlib import Path

from audit_pilot_observation_eligibility import SCREEN_NAMES
from check_analysis_inputs import load_manifest
from demographic_sources import file_digest
from export_pilot_fit_observations import fit_observations, write_observations
from export_pilot_target_exposure import PREDICTION_TARGETS
from verify_pilot_prediction_exposure import verify_prediction_exposure


def verify_predictor_inputs(bundle, target, exposure, fit_files, screens, inventory):
    weekly_pin = inventory["unresolved"]["climate"]["weekly_panel_sha256"]
    exposure_pin = inventory["pilot_prediction_exposure"]["sha256"][target]
    if file_digest(exposure) != exposure_pin:
        raise ValueError("target exposure: SHA-256 mismatch with the requested fold's release pin")

    verified_fit = {}
    for purpose in ("training", "tuning"):
        screen = screens[purpose]
        rows = fit_observations(bundle, target, purpose, screen=screen, weekly_pin=weekly_pin)
        expected = StringIO(newline="")
        write_observations(expected, rows)
        expected_pin = sha256(expected.getvalue().encode("utf-8")).hexdigest()
        if file_digest(fit_files[purpose]) != expected_pin:
            raise ValueError(f"{purpose}: SHA-256 mismatch with the pinned {target} {screen} export")
        verified_fit[purpose] = {"screen": screen, "sha256": expected_pin}

    return {
        "target": target,
        "weekly_sha256": weekly_pin,
        "prediction_exposure_sha256": exposure_pin,
        **verified_fit,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="released staged panel, available to the verifier")
    parser.add_argument("--target", choices=PREDICTION_TARGETS, required=True)
    parser.add_argument("--target-exposure", type=Path, required=True)
    parser.add_argument("--training", type=Path, required=True)
    parser.add_argument("--training-screen", choices=SCREEN_NAMES, required=True)
    parser.add_argument("--tuning", type=Path, required=True)
    parser.add_argument("--tuning-screen", choices=SCREEN_NAMES, required=True)
    parser.add_argument("--prediction", type=Path, help="prediction artifact produced from the verified inputs")
    parser.add_argument("--producer-run", type=Path, help="producing prediction run's TOML record")
    parser.add_argument("--producer-run-sha256", help="independently published prediction run digest")
    args = parser.parse_args()
    delivery = (args.prediction, args.producer_run, args.producer_run_sha256)
    if any(delivery) and not all(delivery):
        parser.error("--prediction, --producer-run and --producer-run-sha256 must be supplied together")
    try:
        inventory = load_manifest()
        receipt = verify_predictor_inputs(
            args.bundle, args.target, args.target_exposure,
            {"training": args.training, "tuning": args.tuning},
            {"training": args.training_screen, "tuning": args.tuning_screen},
            inventory,
        )
        if all(delivery):
            receipt["prediction"] = verify_prediction_exposure(
                args.target, args.target_exposure, args.prediction, args.producer_run,
                args.producer_run_sha256, inventory, fitting_inputs=receipt,
            )
    except (OSError, ValueError, KeyError, TypeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(receipt, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
