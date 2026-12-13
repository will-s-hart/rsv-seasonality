#!/usr/bin/env python3
"""Verify one pilot prediction, its exposure, and both common-week scorer records."""

import argparse
import csv
from hashlib import sha256
import json
from pathlib import Path

from audit_pilot_observation_eligibility import SCREEN_NAMES
from check_analysis_inputs import load_manifest
from export_pilot_evaluation_observations import evaluation_observations_csv
from export_pilot_target_exposure import PREDICTION_TARGETS
from verify_pilot_evaluation_keys import verify_evaluation_keys
from verify_pilot_fixed_prediction import verify_score_runs
from verify_pilot_prediction_exposure import verify_prediction_exposure


def verify_score_delivery(target, screen, prediction, exposure, producer, evaluation_exposure,
                          key_files, score_runs, pins, inventory, *, evaluation_bundle=None,
                          evaluation_observations=None):
    if (evaluation_bundle is None) != (evaluation_observations is None):
        raise ValueError("supply both the evaluation bundle and the evaluation observations")
    prediction_receipt = verify_prediction_exposure(
        target, exposure, prediction, producer, pins["producer"], inventory,
    )
    calendar = verify_evaluation_keys(
        evaluation_exposure, key_files["baseline"], key_files["comparison"], target, screen, inventory,
    )
    # Match the bytes printed by the standalone calendar verifier, including its final newline.
    calendar_bytes = (json.dumps(calendar, indent=2) + "\n").encode("utf-8")
    observation_pin = None
    if evaluation_bundle is not None:
        expected = evaluation_observations_csv(
            evaluation_bundle, evaluation_exposure, target, screen, inventory,
        )
        if evaluation_observations.read_bytes() != expected:
            raise ValueError(f"{evaluation_observations.name}: rows disagree with the released evaluation observations")
        observation_pin = sha256(expected).hexdigest()
    score_receipt = verify_score_runs(
        calendar, sha256(calendar_bytes).hexdigest(), prediction_receipt["prediction_sha256"],
        score_runs, pins, inventory, observation_pin=observation_pin,
    )
    return {"prediction": prediction_receipt, "calendar": calendar, "scores": score_receipt}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--target", choices=PREDICTION_TARGETS, required=True)
    parser.add_argument("--screen", choices=SCREEN_NAMES, required=True)
    parser.add_argument("--prediction", type=Path, required=True)
    parser.add_argument("--prediction-exposure", type=Path, required=True)
    parser.add_argument("--producer-run", type=Path, required=True)
    parser.add_argument("--producer-run-sha256", required=True, help="published prediction run record digest")
    parser.add_argument("--evaluation-exposure", type=Path, required=True, help="released evaluation exposure receipt")
    parser.add_argument("--evaluation-bundle", type=Path, help="released weekly panel in the scoring workspace")
    parser.add_argument("--evaluation-observations", type=Path, help="common observations consumed by both scorers")
    parser.add_argument("--baseline-keys", type=Path, required=True)
    parser.add_argument("--comparison-keys", type=Path, required=True)
    parser.add_argument("--baseline-run", type=Path, required=True)
    parser.add_argument("--baseline-run-sha256", required=True, help="published baseline scorer record digest")
    parser.add_argument("--comparison-run", type=Path, required=True)
    parser.add_argument("--comparison-run-sha256", required=True, help="published comparison scorer record digest")
    args = parser.parse_args()
    try:
        receipt = verify_score_delivery(
            args.target, args.screen, args.prediction, args.prediction_exposure, args.producer_run,
            args.evaluation_exposure, {"baseline": args.baseline_keys, "comparison": args.comparison_keys},
            {"baseline": args.baseline_run, "comparison": args.comparison_run},
            {"producer": args.producer_run_sha256, "baseline": args.baseline_run_sha256,
             "comparison": args.comparison_run_sha256},
            load_manifest(), evaluation_bundle=args.evaluation_bundle,
            evaluation_observations=args.evaluation_observations,
        )
    except (OSError, ValueError, KeyError, TypeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(receipt, indent=2))


if __name__ == "__main__":
    main()
