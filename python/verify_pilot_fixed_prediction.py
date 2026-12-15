#!/usr/bin/env python3
"""Verify that two pilot score records bind one fixed prediction and common calendar."""

import argparse
from hashlib import sha256
import json
from pathlib import Path
import re
import sys
import tomllib

if __name__ == "__main__":
    sys.dont_write_bytecode = True

from audit_pilot_observation_eligibility import SCREEN_NAMES
from check_analysis_inputs import SHA256, load_manifest
from demographic_sources import file_digest
from export_pilot_fit_observations import FOLDS


def read_pinned(path, expected):
    content = path.read_bytes()
    if sha256(content).hexdigest() != expected:
        raise ValueError(f"{path.name}: SHA-256 mismatch")
    return content.decode("utf-8")


def verify_score_run(path, role, run_pin, calendar, common):
    run = tomllib.loads(read_pinned(path, run_pin))
    key_pin = calendar["evaluation_keys_sha256"][role]
    if not SHA256.fullmatch(key_pin):
        raise ValueError(f"paired calendar: invalid {role} evaluation key SHA-256")
    for field, expected in {**common, "role": role, "evaluation_keys_sha256": key_pin}.items():
        if run.get(field) != expected:
            raise ValueError(f"{path.name}: {field} disagrees with the verified comparison")
    commit = run["commit"]
    if not isinstance(commit, str) or not re.fullmatch(r"[0-9a-f]{40}", commit):
        raise ValueError(f"{path.name}: expected a full Git commit")
    return {"commit": commit, "run_sha256": run_pin, "evaluation_keys_sha256": key_pin}


def verify_score_runs(calendar, calendar_pin, prediction_pin, run_files, run_pins, inventory, *,
                      observation_pin=None):
    target, screen = calendar["target"], calendar["screen"]
    if target not in FOLDS or screen not in SCREEN_NAMES:
        raise ValueError("paired calendar: unknown target or scoring screen")

    weekly_pin = inventory["unresolved"]["climate"]["weekly_panel_sha256"]
    exposure_pin = inventory["pilot_release_receipts"]["sha256"]["evaluation_exposure"]
    if calendar["weekly_sha256"] != weekly_pin or calendar["evaluation_exposure_sha256"] != exposure_pin:
        raise ValueError("paired calendar: weekly panel or exposure receipt disagrees with the analysis manifest")

    common = {
        "target": target,
        "screen": screen,
        "weekly_sha256": weekly_pin,
        "evaluation_exposure_sha256": exposure_pin,
        "prediction_sha256": prediction_pin,
    }
    if observation_pin is not None:
        common["evaluation_observations_sha256"] = observation_pin
    verified_runs = {
        role: verify_score_run(run_files[role], role, run_pins[role], calendar, common)
        for role in ("baseline", "comparison")
    }
    return {
        **common, "calendar_receipt_sha256": calendar_pin, "score_runs": verified_runs,
    }


def verify_fixed_prediction(calendar_file, prediction_file, run_files, pins, inventory):
    calendar = json.loads(read_pinned(calendar_file, pins["calendar"]))
    prediction_pin = pins["prediction"]
    if file_digest(prediction_file) != prediction_pin:
        raise ValueError(f"{prediction_file.name}: SHA-256 mismatch with the fixed prediction pin")
    return verify_score_runs(calendar, pins["calendar"], prediction_pin, run_files, pins, inventory)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("calendar", type=Path, help="verified paired evaluation calendar receipt")
    parser.add_argument("prediction", type=Path, help="unchanged prediction artifact used by both scorers")
    parser.add_argument("baseline_run", type=Path, help="baseline scorer's TOML record")
    parser.add_argument("comparison_run", type=Path, help="comparison scorer's TOML record")
    parser.add_argument("--calendar-sha256", required=True, help="paired key verifier's receipt digest")
    parser.add_argument("--prediction-sha256", required=True, help="fixed prediction digest recorded before scoring")
    parser.add_argument("--baseline-run-sha256", required=True, help="published baseline record digest")
    parser.add_argument("--comparison-run-sha256", required=True, help="published comparison record digest")
    args = parser.parse_args()
    pins = {
        "calendar": args.calendar_sha256, "prediction": args.prediction_sha256,
        "baseline": args.baseline_run_sha256, "comparison": args.comparison_run_sha256,
    }
    try:
        receipt = verify_fixed_prediction(
            args.calendar, args.prediction,
            {"baseline": args.baseline_run, "comparison": args.comparison_run}, pins, load_manifest(),
        )
    except (OSError, ValueError, KeyError, TypeError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(receipt, indent=2))


if __name__ == "__main__":
    main()
