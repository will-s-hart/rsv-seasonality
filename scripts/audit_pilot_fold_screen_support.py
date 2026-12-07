#!/usr/bin/env python3
"""Record fold-wise observation support and common evaluation keys without outcome values."""

import argparse
from collections import Counter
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


def audit_fold_screen_support(bundle):
    audit = audit_observation_support(bundle)
    weeks = audit["weeks"]
    screen_names = sorted({name for row in weeks for name in row["screens"]})
    folds = {}
    for target in FOLDS:
        retained, held = fold_locations(target)
        roles = {purpose: fit_support(target, purpose) for purpose in PERIODS
                 if purpose != "calibration" or held}
        roles["evaluation"] = (held or retained, "holdout")
        support = {}
        for role, (locations, period) in roles.items():
            role_weeks = [row for row in weeks if row["period"] == period and row["location_id"] in locations]
            support[role] = role_support(role_weeks, screen_names)
        evaluation = support["evaluation"]["screens"]
        baseline_keys = set(evaluation["baseline"]["eligible_keys"])
        folds[target] = {
            "retained_locations": sorted(retained),
            "held_locations": sorted(held),
            "roles": support,
            "common_evaluation_keys": {
                name: sorted(baseline_keys.intersection(screen["eligible_keys"]))
                for name, screen in evaluation.items() if name != "baseline"
            },
        }
    return {
        "weekly_sha256": audit["weekly_sha256"],
        "week_key_fields": WEEK_KEY_FIELDS,
        "unassigned_keys": [week_key(row) for row in weeks if row["period"] == "unassigned"],
        "folds": folds,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="directory produced by stage_first_panel.py")
    args = parser.parse_args()
    try:
        receipt = audit_fold_screen_support(args.bundle)
    except (ValueError, OSError, KeyError, TypeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(receipt, separators=(",", ":"), sort_keys=True))


if __name__ == "__main__":
    main()
