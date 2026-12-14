#!/usr/bin/env python3
"""Verify the declared access order for a paired all-location temporal score receipt."""

import argparse
from datetime import datetime
import json
from pathlib import Path
import re
import tomllib

from audit_pilot_observation_eligibility import SCREEN_NAMES
from check_analysis_inputs import SHA256
from verify_pilot_fixed_prediction import read_pinned
from verify_pilot_independent_score_delivery import ROLES


UTC_TIMESTAMP = re.compile(r"[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(?:\.[0-9]{1,6})?Z")


def require_fields(record, expected, label):
    for field, value in expected.items():
        if record.get(field) != value:
            raise ValueError(f"{label}: {field} disagrees with the pinned record")


def require_text(record, field, label):
    value = record.get(field)
    if not isinstance(value, str) or not value.strip():
        raise ValueError(f"{label}: expected a nonempty {field}")
    return value


def event(record, name, *, role=None):
    label = f"{role}.{name}" if role else name
    item = record[name]
    actor = require_text(item, "actor", label)
    stamp = require_text(item, "at_utc", label)
    if not UTC_TIMESTAMP.fullmatch(stamp):
        raise ValueError(f"{label}: expected an ISO UTC timestamp ending in Z")
    try:
        timestamp = datetime.fromisoformat(stamp)
    except ValueError as error:
        raise ValueError(f"{label}: invalid UTC timestamp") from error
    return {"actor": actor, "at_utc": stamp}, timestamp


def verify_temporal_score_access(access_file, paired_file, freeze_file, *, access_pin, paired_pin, freeze_pin):
    for label, pin in (("access record", access_pin), ("paired receipt", paired_pin), ("freeze settings", freeze_pin)):
        if not SHA256.fullmatch(pin):
            raise ValueError(f"{label}: expected an independently published lowercase SHA-256 digest")
    record = tomllib.loads(read_pinned(access_file, access_pin))
    paired = json.loads(read_pinned(paired_file, paired_pin))
    if not read_pinned(freeze_file, freeze_pin).strip():
        raise ValueError("freeze settings: expected a nonempty decision record")

    delivery = paired["delivery"]
    calendar = delivery["calendar"]
    if calendar["target"] != "none" or calendar["screen"] not in SCREEN_NAMES:
        raise ValueError("paired receipt: expected the all-location temporal fold and a known screen")
    screen = calendar["screen"]
    observations_pin = delivery["evaluation_observations_sha256"]
    require_fields(record, {
        "target": "none", "screen": screen, "paired_receipt_sha256": paired_pin,
        "freeze_settings_sha256": freeze_pin, "evaluation_observations_sha256": observations_pin,
    }, "access record")
    prior_access = require_text(record, "prior_evaluation_access", "access record")

    freeze, freeze_at = event(record, "freeze")
    observations, export_at = event(record, "observation_export")
    role_receipts, distribution_times, access_times = {}, {}, {}
    for role in ROLES:
        role_record = record[role]
        prediction = delivery["predictions"][role]
        scorer_pin = delivery["score_runs"][role]["run_sha256"]
        masses = paired["log_masses"][role]
        require_fields(masses, {
            "role": role, "target": "none", "screen": screen, "run_sha256": scorer_pin,
            "evaluation_observations_sha256": observations_pin,
        }, f"{role} log-mass receipt")
        pins = {
            "prediction_sha256": prediction["prediction_sha256"],
            "prediction_run_sha256": prediction["prediction_run_sha256"],
            "evaluation_score_inputs_sha256": masses["evaluation_score_inputs_sha256"],
            "evaluation_scores_sha256": masses["evaluation_scores_sha256"],
            "score_run_sha256": scorer_pin,
        }
        require_fields(role_record, pins, role)

        published, published_at = event(role_record, "prediction_publication", role=role)
        distributions, distributions_at = event(role_record, "distribution_pin", role=role)
        accessed, accessed_at = event(role_record, "first_evaluation_access", role=role)
        scored, scored_at = event(role_record, "score_completion", role=role)
        if not freeze_at < published_at < export_at:
            raise ValueError(f"{role}: prediction publication must follow the freeze and precede observation export")
        if distributions_at < published_at:
            raise ValueError(f"{role}: distribution pin precedes prediction publication")
        if not export_at <= accessed_at <= scored_at:
            raise ValueError(f"{role}: expected observation export, then first access, then score completion")

        distribution_times[role] = distributions_at
        access_times[role] = accessed_at
        role_receipts[role] = {
            **pins, "prediction_publication": published, "distribution_pin": distributions,
            "first_evaluation_access": accessed, "score_completion": scored,
        }

    first_reader = min(access_times, key=access_times.get)
    for role, distributions_at in distribution_times.items():
        if distributions_at >= access_times[first_reader]:
            raise ValueError(f"{role}: distribution pin must precede first evaluation access by {first_reader}")

    return {
        "target": "none", "screen": screen, "access_record_sha256": access_pin, "paired_receipt_sha256": paired_pin,
        "freeze_settings_sha256": freeze_pin, "evaluation_observations_sha256": observations_pin,
        "prior_evaluation_access": prior_access, "freeze": freeze, "observation_export": observations,
        "roles": role_receipts,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("access_record", type=Path, help="dated access declaration")
    parser.add_argument("paired_receipt", type=Path, help="receipt from verify_pilot_paired_numerical_scores.py")
    parser.add_argument("freeze_settings", type=Path, help="approved settings and eligibility record")
    for member in ("access", "paired", "freeze"):
        parser.add_argument(f"--{member}-sha256", required=True)
    args = parser.parse_args()
    try:
        receipt = verify_temporal_score_access(
            args.access_record, args.paired_receipt, args.freeze_settings,
            access_pin=args.access_sha256, paired_pin=args.paired_sha256, freeze_pin=args.freeze_sha256,
        )
    except (AttributeError, KeyError, OSError, TypeError, ValueError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(receipt, indent=2))


if __name__ == "__main__":
    main()
