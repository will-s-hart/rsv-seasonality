#!/usr/bin/env python3
"""Verify native training keys supplied by a retrospective pilot diagnostic."""

import argparse
from collections import Counter
import csv
from hashlib import sha256
from io import StringIO
import json
from pathlib import Path

from audit_pilot_observation_eligibility import EXPOSURE, SCREEN_NAMES, describe_week, eligible_for_screen
from check_analysis_inputs import load_manifest
from export_pilot_fit_observations import FOLDS, fit_support
from export_pilot_target_exposure import read_staged_weeks


INTERVAL_FIELDS = ("location_id", "week_start", "week_end")
CSV_FIELDS = ("target", *INTERVAL_FIELDS)
DENOMINATOR_UNITS = {"paediatric_sentinel_sites": "site_weeks", "reported_tests": "pcr_tests"}


def summarize_training_denominators(supplied, retained_by_target, baseline_denominators):
    baseline_totals = Counter()
    for key, denominator in baseline_denominators.items():
        baseline_totals[key[0]] += denominator

    summary = {}
    for fold, keys in supplied.items():
        retained_totals = Counter()
        for key in keys:
            retained_totals[key[0]] += baseline_denominators[key]
        summary[fold] = {}
        for location in sorted(retained_by_target[fold]):
            baseline = baseline_totals[location]
            retained = retained_totals[location]
            summary[fold][location] = {
                "unit": DENOMINATOR_UNITS[EXPOSURE[location][3]],
                "baseline_denominator": baseline,
                "retained_denominator": retained,
                "excluded_baseline_denominator": baseline - retained,
            }
    return summary


def verify_training_keys(bundle, key_file, screen, weekly_pin, *, target=None, include_denominators=False):
    if screen not in SCREEN_NAMES:
        raise ValueError(f"unknown observation screen: {screen}")
    if target is not None and target not in FOLDS:
        raise ValueError(f"unknown pilot target: {target}")
    targets = tuple(FOLDS) if target is None else (target,)
    retained_by_target = {fold: fit_support(fold, "training")[0] for fold in targets}
    retained_locations = set().union(*retained_by_target.values())

    rows = read_staged_weeks(bundle, ("count", "coverage", "source_outlier"), weekly_pin=weekly_pin)
    eligible_weeks = set()
    baseline_denominators = {}
    for row in rows:
        if row["strict_period"] != "train" or row["location_id"] not in retained_locations:
            continue
        key = tuple(row[field] for field in INTERVAL_FIELDS)
        week = describe_week(row)
        if eligible_for_screen(week, screen):
            eligible_weeks.add(key)
        if include_denominators and week["screens"]["baseline"]:
            baseline_denominators[key] = week["denominator"]

    supplied = {fold: set() for fold in targets}
    key_bytes = key_file.read_bytes()
    reader = csv.reader(StringIO(key_bytes.decode("utf-8"), newline=""), strict=True)
    if tuple(next(reader, ())) != CSV_FIELDS:
        raise ValueError("expected columns target,location_id,week_start,week_end")
    for row in reader:
        if len(row) != len(CSV_FIELDS) or any(not value for value in row):
            raise ValueError(f"line {reader.line_num}: expected one complete training interval")
        fold, *interval = row
        if fold not in supplied:
            raise ValueError(f"line {reader.line_num}: target outside the requested folds")
        key = tuple(interval)
        if key in supplied[fold]:
            raise ValueError(f"line {reader.line_num}: duplicate training interval")
        supplied[fold].add(key)

    retained_counts = {}
    for fold, actual in supplied.items():
        expected = {key for key in eligible_weeks if key[0] in retained_by_target[fold]}
        missing = expected - actual
        extra = actual - expected
        if missing or extra:
            raise ValueError(
                f"{fold}: {len(missing)} missing and {len(extra)} unexpected training intervals"
            )
        retained_counts[fold] = len(actual)
    receipt = {
        "weekly_sha256": weekly_pin,
        "training_keys_sha256": sha256(key_bytes).hexdigest(),
        "screen": screen,
        "training_weeks_by_target": retained_counts,
    }
    if include_denominators:
        receipt["training_denominators_by_target"] = summarize_training_denominators(
            supplied, retained_by_target, baseline_denominators,
        )
    return receipt


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="directory produced by stage_first_panel.py")
    parser.add_argument("key_file", type=Path, help="CSV of native training keys")
    parser.add_argument("--screen", choices=SCREEN_NAMES, required=True)
    parser.add_argument("--target", choices=FOLDS, help="verify one fold instead of all seven")
    parser.add_argument("--training-denominators", action="store_true",
                        help="sum the verified training denominators by retained location")
    args = parser.parse_args()
    try:
        weekly_pin = load_manifest()["unresolved"]["climate"]["weekly_panel_sha256"]
        receipt = verify_training_keys(
            args.bundle, args.key_file, args.screen, weekly_pin, target=args.target,
            include_denominators=args.training_denominators,
        )
    except (ValueError, OSError, KeyError, TypeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(receipt, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
