#!/usr/bin/env python3
"""Verify independently produced pilot predictions and both sets of weekly log masses."""

import argparse
import csv
from dataclasses import dataclass
from datetime import date, timedelta
from hashlib import sha256
from io import StringIO
import json
from pathlib import Path

from check_analysis_inputs import load_manifest
from verify_pilot_evaluation_log_masses import read_distribution_member, read_verified_log_masses
from verify_pilot_evaluation_score_totals import location_scores, summarize_score_totals
from verify_pilot_fixed_prediction import read_pinned
from verify_pilot_independent_score_delivery import (
    ROLES, PredictionScoreInputs, add_delivery_arguments, delivery_receipt_bytes, prediction_score_inputs,
    verify_independent_score_delivery,
)
from verify_pilot_training_keys import INTERVAL_FIELDS


@dataclass(frozen=True)
class NumericalScoreInputs:
    delivery: PredictionScoreInputs
    parameters: Path
    scores: Path


def summarize_score_years(calendar, observations, masses):
    """Group verified native intervals by location and local midpoint year."""
    groups = {}
    for row in csv.DictReader(StringIO(observations, newline=""), strict=True):
        key = (calendar["target"], *(row[field] for field in INTERVAL_FIELDS))
        location = row["location_id"]
        year = str((date.fromisoformat(row["week_start"]) + timedelta(days=3)).year)
        groups.setdefault(location, {}).setdefault(year, {})[key] = int(row["denominator"])

    result = {}
    for location, years in groups.items():
        exposure = calendar["evaluation_exposure_by_location"][location]
        result[location] = {
            year: {
                "denominator_kind": exposure["denominator_kind"],
                "common_denominator": sum(weeks.values()),
                **location_scores(weeks, masses["baseline"], masses["comparison"]),
            }
            for year, weeks in years.items()
        }
        blocks = result[location].values()
        if (sum(block["weeks"] for block in blocks) != exposure["common_weeks"]
                or sum(block["common_denominator"] for block in blocks) != exposure["common_denominator"]):
            raise ValueError(f"{location}: evaluation year exposure disagrees with the verified calendar")
    return result


def verify_paired_numerical_scores(target, screen, exposure, evaluation_exposure, inputs, inventory,
                                   *, evaluation_bundle, evaluation_observations, by_evaluation_year=False,
                                   verify_fixed_distributions=False):
    deliveries = {role: inputs[role].delivery for role in ROLES}
    delivery = verify_independent_score_delivery(
        target, screen, exposure, evaluation_exposure, deliveries, inventory,
        evaluation_bundle=evaluation_bundle, evaluation_observations=evaluation_observations,
    )
    observations = read_pinned(evaluation_observations, delivery["evaluation_observations_sha256"])

    if verify_fixed_distributions:
        exposure_text = read_pinned(exposure, inventory["pilot_prediction_exposure"]["sha256"][target])
        holdout_kinds = {
            (target, *(row[field] for field in INTERVAL_FIELDS)): row["denominator_kind"]
            for row in csv.DictReader(StringIO(exposure_text, newline=""), strict=True)
            if row["strict_period"] == "holdout"
        }

    receipts, masses = {}, {}
    for role in ROLES:
        members = inputs[role]
        try:
            fixed_distributions = None
            if verify_fixed_distributions:
                prediction_pin = delivery["predictions"][role]["prediction_sha256"]
                fixed_distributions = {
                    key: model for key, model, _ in read_distribution_member(
                        members.delivery.prediction, prediction_pin, holdout_kinds,
                    )
                }
            receipts[role], masses[role] = read_verified_log_masses(
                observations, members.delivery.score_run, members.parameters, members.scores,
                delivery["score_runs"][role]["run_sha256"], target, screen, inventory,
                fixed_distributions=fixed_distributions,
            )
            if verify_fixed_distributions:
                receipts[role]["fixed_prediction_projection"] = {
                    "prediction_sha256": prediction_pin,
                    "prediction_holdout_weeks": len(fixed_distributions),
                    "verified_common_weeks": len(masses[role]),
                }
        except (ArithmeticError, OSError, ValueError, KeyError, TypeError, csv.Error) as error:
            raise ValueError(f"{role} log masses: {error}") from error

    member_pins = {role: receipts[role]["evaluation_scores_sha256"] for role in ROLES}
    totals = summarize_score_totals(
        delivery["calendar"], sha256(delivery_receipt_bytes(delivery)).hexdigest(), masses, member_pins,
    )
    if by_evaluation_year:
        totals["by_location_and_year"] = summarize_score_years(delivery["calendar"], observations, masses)
    return {"delivery": delivery, "log_masses": receipts, "totals": totals}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    add_delivery_arguments(parser)
    for role in ROLES:
        parser.add_argument(f"--{role}-score-inputs", type=Path, required=True, help="weekly distribution inputs")
        parser.add_argument(f"--{role}-scores", type=Path, required=True, help="weekly log masses")
    parser.add_argument("--by-evaluation-year", action="store_true",
                        help="include location totals by native midpoint year after both scorers pass")
    parser.add_argument("--verify-fixed-distributions", action="store_true",
                        help="verify both scorer inputs against producers' final weekly distribution CSVs")
    args = parser.parse_args()
    inputs = {
        role: NumericalScoreInputs(
            delivery=prediction_score_inputs(args, role),
            parameters=getattr(args, f"{role}_score_inputs"),
            scores=getattr(args, f"{role}_scores"),
        )
        for role in ROLES
    }
    try:
        receipt = verify_paired_numerical_scores(
            args.target, args.screen, args.prediction_exposure, args.evaluation_exposure, inputs, load_manifest(),
            evaluation_bundle=args.evaluation_bundle, evaluation_observations=args.evaluation_observations,
            by_evaluation_year=args.by_evaluation_year,
            verify_fixed_distributions=args.verify_fixed_distributions,
        )
        output = json.dumps(receipt, indent=2, allow_nan=False)
    except (ArithmeticError, OSError, ValueError, KeyError, TypeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(output)


if __name__ == "__main__":
    main()
