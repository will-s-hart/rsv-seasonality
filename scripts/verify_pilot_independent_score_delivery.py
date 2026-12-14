#!/usr/bin/env python3
"""Verify two pilot prediction producers and their scores on one common calendar."""

import argparse
import csv
from dataclasses import dataclass
from hashlib import sha256
import json
from pathlib import Path

from audit_pilot_observation_eligibility import SCREEN_NAMES
from check_analysis_inputs import load_manifest
from export_pilot_evaluation_observations import verify_evaluation_observations
from export_pilot_target_exposure import PREDICTION_TARGETS
from verify_pilot_evaluation_keys import verify_evaluation_keys
from verify_pilot_fixed_prediction import verify_score_run
from verify_pilot_prediction_exposure import verify_prediction_exposure


ROLES = ("baseline", "comparison")


@dataclass(frozen=True)
class PredictionScoreInputs:
    prediction: Path
    producer_run: Path
    producer_run_sha256: str
    keys: Path
    score_run: Path
    score_run_sha256: str


def verify_independent_score_delivery(target, screen, exposure, evaluation_exposure, deliveries, inventory,
                                      *, evaluation_bundle, evaluation_observations):
    if deliveries["baseline"].producer_run_sha256 == deliveries["comparison"].producer_run_sha256:
        raise ValueError("baseline and comparison must supply distinct producer run SHA-256 digests")
    calendar = verify_evaluation_keys(
        evaluation_exposure, deliveries["baseline"].keys, deliveries["comparison"].keys,
        target, screen, inventory,
    )
    calendar_bytes = (json.dumps(calendar, indent=2) + "\n").encode("utf-8")
    common = {name: calendar[name] for name in (
        "target", "screen", "weekly_sha256", "evaluation_exposure_sha256",
    )}
    common["evaluation_observations_sha256"] = verify_evaluation_observations(
        evaluation_bundle, evaluation_exposure, evaluation_observations, target, screen, inventory,
    )
    predictions = {}
    scores = {}
    for role in ROLES:
        delivery = deliveries[role]
        prediction = verify_prediction_exposure(
            target, exposure, delivery.prediction, delivery.producer_run, delivery.producer_run_sha256, inventory,
        )
        score_inputs = {
            **common,
            "prediction_sha256": prediction["prediction_sha256"],
            "prediction_run_sha256": prediction["prediction_run_sha256"],
        }
        scores[role] = verify_score_run(delivery.score_run, role, delivery.score_run_sha256, calendar, score_inputs)
        predictions[role] = prediction
    return {
        "calendar": calendar,
        "calendar_receipt_sha256": sha256(calendar_bytes).hexdigest(),
        "evaluation_observations_sha256": common["evaluation_observations_sha256"],
        "predictions": predictions,
        "score_runs": scores,
    }


def delivery_receipt_bytes(receipt):
    return (json.dumps(receipt, indent=2) + "\n").encode("utf-8")


def add_delivery_arguments(parser):
    parser.add_argument("--target", choices=PREDICTION_TARGETS, required=True)
    parser.add_argument("--screen", choices=SCREEN_NAMES, required=True)
    parser.add_argument("--prediction-exposure", type=Path, required=True, help="released outcome-free target exposure")
    parser.add_argument("--evaluation-exposure", type=Path, required=True, help="released evaluation exposure receipt")
    parser.add_argument("--evaluation-bundle", type=Path, required=True, help="released weekly panel in the scoring workspace")
    parser.add_argument("--evaluation-observations", type=Path, required=True, help="common observations consumed by both scorers")
    for role in ROLES:
        parser.add_argument(f"--{role}-prediction", type=Path, required=True)
        parser.add_argument(f"--{role}-producer-run", type=Path, required=True)
        parser.add_argument(f"--{role}-producer-run-sha256", required=True, help=f"published {role} producer SHA-256")
        parser.add_argument(f"--{role}-keys", type=Path, required=True)
        parser.add_argument(f"--{role}-score-run", type=Path, required=True)
        parser.add_argument(f"--{role}-score-run-sha256", required=True, help=f"published {role} scorer SHA-256")


def prediction_score_inputs(args, role):
    return PredictionScoreInputs(
        prediction=getattr(args, f"{role}_prediction"),
        producer_run=getattr(args, f"{role}_producer_run"),
        producer_run_sha256=getattr(args, f"{role}_producer_run_sha256"),
        keys=getattr(args, f"{role}_keys"),
        score_run=getattr(args, f"{role}_score_run"),
        score_run_sha256=getattr(args, f"{role}_score_run_sha256"),
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    add_delivery_arguments(parser)
    args = parser.parse_args()
    deliveries = {role: prediction_score_inputs(args, role) for role in ROLES}
    try:
        receipt = verify_independent_score_delivery(
            args.target, args.screen, args.prediction_exposure, args.evaluation_exposure, deliveries, load_manifest(),
            evaluation_bundle=args.evaluation_bundle, evaluation_observations=args.evaluation_observations,
        )
    except (OSError, ValueError, KeyError, TypeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(delivery_receipt_bytes(receipt).decode("utf-8"), end="")


if __name__ == "__main__":
    main()
