#!/usr/bin/env python3
"""Verify the released training, tuning and exposure inputs for a pilot fold."""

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
    args = parser.parse_args()
    try:
        receipt = verify_predictor_inputs(
            args.bundle, args.target, args.target_exposure,
            {"training": args.training, "tuning": args.tuning},
            {"training": args.training_screen, "tuning": args.tuning_screen},
            load_manifest(),
        )
    except (OSError, ValueError, KeyError, TypeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(receipt, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
