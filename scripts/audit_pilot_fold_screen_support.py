#!/usr/bin/env python3
"""Record fold-wise observation support and common evaluation keys without outcome values."""

import argparse
from collections import Counter, defaultdict
import csv
import json
from pathlib import Path

from audit_pilot_observation_eligibility import audit_observation_support
from export_pilot_fit_observations import FOLDS, PERIODS, fit_support, fold_locations


WEEK_KEY_FIELDS = ("location_id", "week_start")


def week_key(row):
    return tuple(row[field] for field in WEEK_KEY_FIELDS)


def role_support(rows, screen_names):
    baseline = {week_key(row) for row in rows if row["screens"]["baseline"]}
    exclusions = Counter(reason for row in rows for reason in row["baseline_exclusions"])
    screens = {}
    for screen in screen_names:
        # The source audit defines PCR sensitivities only for the US rows.
        keys = [week_key(row) for row in rows if row["screens"].get(screen, row["screens"]["baseline"])]
        screens[screen] = {
            "eligible_keys": keys,
            "retained_weeks": len(keys),
            "excluded_weeks": len(rows) - len(keys),
            "excluded_from_baseline_weeks": len(baseline.difference(keys)),
        }
    return {"calendar_weeks": len(rows), "baseline_exclusion_reasons": exclusions, "screens": screens}


def evaluation_exposure(rows, baseline_keys, common_keys):
    kinds = {}
    baseline_by_location = defaultdict(dict)
    for row in rows:
        location = row["location_id"]
        kinds[location] = row["denominator_kind"]
        key = week_key(row)
        if key in baseline_keys:
            baseline_by_location[location][key] = row["denominator"]

    by_location = {}
    for location, kind in kinds.items():
        baseline = baseline_by_location[location]
        baseline_denominator = sum(baseline.values())
        screens = {}
        for screen, keys in common_keys.items():
            shared = baseline.keys() & keys
            shared_denominator = sum(baseline[key] for key in shared)
            screens[screen] = {
                "shared_weeks": len(shared),
                "shared_denominator": shared_denominator,
                "excluded_baseline_weeks": len(baseline) - len(shared),
                "excluded_baseline_denominator": baseline_denominator - shared_denominator,
            }
        by_location[location] = {
            "denominator_kind": kind,
            "baseline_weeks": len(baseline),
            "baseline_denominator": baseline_denominator,
            "screens": screens,
        }
    return by_location


def audit_fold_screen_support(bundle, *, include_evaluation_exposure=False):
    audit = audit_observation_support(bundle)
    weeks = audit["weeks"]
    screen_names = sorted({name for row in weeks for name in row["screens"]})
    folds = {}
    for target in FOLDS:
        retained, held = fold_locations(target)
        roles = {purpose: fit_support(target, purpose) for purpose in PERIODS
                 if purpose != "calibration" or held}
        roles["evaluation"] = (held or retained, "holdout")
        role_weeks = {
            role: [row for row in weeks if row["period"] == period and row["location_id"] in locations]
            for role, (locations, period) in roles.items()
        }
        support = {role: role_support(rows, screen_names) for role, rows in role_weeks.items()}
        evaluation = support["evaluation"]["screens"]
        baseline_keys = set(evaluation["baseline"]["eligible_keys"])
        common_keys = {
            name: sorted(baseline_keys.intersection(screen["eligible_keys"]))
            for name, screen in evaluation.items() if name != "baseline"
        }
        folds[target] = {
            "retained_locations": sorted(retained),
            "held_locations": sorted(held),
            "roles": support,
            "common_evaluation_keys": common_keys,
        }
        if include_evaluation_exposure:
            folds[target]["evaluation_exposure_by_location"] = evaluation_exposure(
                role_weeks["evaluation"], baseline_keys, common_keys,
            )
    return {
        "weekly_sha256": audit["weekly_sha256"],
        "week_key_fields": WEEK_KEY_FIELDS,
        "unassigned_keys": [week_key(row) for row in weeks if row["period"] == "unassigned"],
        "folds": folds,
    }


def receipt_json(receipt):
    return json.dumps(receipt, separators=(",", ":"), sort_keys=True) + "\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="directory produced by stage_first_panel.py")
    parser.add_argument("--evaluation-exposure", action="store_true",
                        help="sum recorded denominators on the common scoring weeks by location")
    args = parser.parse_args()
    try:
        receipt = audit_fold_screen_support(args.bundle, include_evaluation_exposure=args.evaluation_exposure)
    except (ValueError, OSError, KeyError, TypeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(receipt_json(receipt), end="")


if __name__ == "__main__":
    main()
