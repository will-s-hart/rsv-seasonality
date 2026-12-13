#!/usr/bin/env python3
"""Verify a recorded prediction and its exposure against the requested pilot fold."""

import argparse
import json
from pathlib import Path
import re
import tomllib

from check_analysis_inputs import load_manifest
from demographic_sources import file_digest
from export_pilot_target_exposure import PREDICTION_TARGETS
from verify_pilot_fixed_prediction import read_pinned


def verify_prediction_exposure(target, exposure_file, prediction_file, run_file, run_pin, inventory,
                               *, fitting_inputs=None):
    if target not in PREDICTION_TARGETS:
        raise ValueError(f"unknown prediction target {target}")
    run = tomllib.loads(read_pinned(run_file, run_pin))
    commit = run.get("commit")
    if not isinstance(commit, str) or not re.fullmatch(r"[0-9a-f]{40}", commit):
        raise ValueError(f"{run_file.name}: expected a full Git commit")

    exposure_pin = inventory["pilot_prediction_exposure"]["sha256"][target]
    recorded_inputs = {
        "target": target,
        "weekly_sha256": inventory["unresolved"]["climate"]["weekly_panel_sha256"],
        "prediction_exposure_sha256": exposure_pin,
    }
    if fitting_inputs is not None:
        for role in ("training", "tuning"):
            recorded_inputs[f"{role}_screen"] = fitting_inputs[role]["screen"]
            recorded_inputs[f"{role}_observations_sha256"] = fitting_inputs[role]["sha256"]
    for field, expected in recorded_inputs.items():
        if run.get(field) != expected:
            raise ValueError(f"{run_file.name}: {field} disagrees with the requested fold or release")
    if file_digest(exposure_file) != exposure_pin:
        raise ValueError(f"{exposure_file.name}: SHA-256 mismatch with the requested fold exposure")
    prediction_pin = file_digest(prediction_file)
    if run.get("prediction_sha256") != prediction_pin:
        raise ValueError(f"{prediction_file.name}: SHA-256 mismatch with the prediction run record")
    return {
        **recorded_inputs,
        "commit": commit,
        "prediction_sha256": prediction_pin,
        "prediction_run_sha256": run_pin,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("exposure", type=Path, help="exposure CSV recorded by the predictor")
    parser.add_argument("prediction", type=Path, help="prediction artifact produced by the run")
    parser.add_argument("run", type=Path, help="producing prediction run's TOML record")
    parser.add_argument("--target", required=True, choices=PREDICTION_TARGETS, help="requested pilot fold")
    parser.add_argument("--run-sha256", required=True, help="published prediction run record digest")
    args = parser.parse_args()
    try:
        receipt = verify_prediction_exposure(
            args.target, args.exposure, args.prediction, args.run, args.run_sha256, load_manifest(),
        )
    except (OSError, ValueError, KeyError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(receipt, indent=2))


if __name__ == "__main__":
    main()
