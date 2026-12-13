#!/usr/bin/env python3
"""Verify the two native key files from a common-week pilot score comparison."""

import argparse
import csv
from datetime import date, timedelta
from hashlib import sha256
from io import StringIO
import json
from pathlib import Path

from audit_pilot_observation_eligibility import SCREEN_NAMES
from check_analysis_inputs import load_manifest
from export_pilot_fit_observations import FOLDS
from verify_pilot_training_keys import CSV_FIELDS


def verify_key_file(key_file, target, expected):
    raw = key_file.read_bytes()
    reader = csv.reader(StringIO(raw.decode("utf-8"), newline=""), strict=True)
    if tuple(next(reader, ())) != CSV_FIELDS:
        raise ValueError(f"{key_file.name}: expected columns {','.join(CSV_FIELDS)}")
    actual = set()
    for row in reader:
        if len(row) != len(CSV_FIELDS) or any(not value for value in row):
            raise ValueError(f"{key_file.name} line {reader.line_num}: expected one complete evaluation interval")
        fold, *interval = row
        if fold != target:
            raise ValueError(f"{key_file.name} line {reader.line_num}: expected target {target}")
        key = tuple(interval)
        if key in actual:
            raise ValueError(f"{key_file.name} line {reader.line_num}: duplicate evaluation interval")
        actual.add(key)

    if actual != expected:
        raise ValueError(
            f"{key_file.name}: {len(expected - actual)} missing and "
            f"{len(actual - expected)} unexpected evaluation intervals"
        )
    return sha256(raw).hexdigest()


def comparison_exposure(fold, screen):
    by_location = {}
    for location, exposure in fold["evaluation_exposure_by_location"].items():
        baseline_weeks = exposure["baseline_weeks"]
        baseline_denominator = exposure["baseline_denominator"]
        if screen == "baseline":
            common_weeks, common_denominator = baseline_weeks, baseline_denominator
        else:
            common = exposure["screens"][screen]
            common_weeks = common["shared_weeks"]
            common_denominator = common["shared_denominator"]
        by_location[location] = {
            "denominator_kind": exposure["denominator_kind"],
            "baseline_weeks": baseline_weeks,
            "baseline_denominator": baseline_denominator,
            "common_weeks": common_weeks,
            "common_denominator": common_denominator,
        }
    return by_location


def read_evaluation_support(exposure_file, target, screen, inventory):
    if target not in FOLDS:
        raise ValueError(f"unknown pilot target: {target}")
    if screen not in SCREEN_NAMES:
        raise ValueError(f"unknown observation screen: {screen}")

    raw = exposure_file.read_bytes()
    exposure_digest = sha256(raw).hexdigest()
    if exposure_digest != inventory["pilot_release_receipts"]["sha256"]["evaluation_exposure"]:
        raise ValueError("evaluation exposure: receipt SHA-256 mismatch with the analysis manifest")
    exposure = json.loads(raw)
    weekly_digest = exposure["weekly_sha256"]
    if weekly_digest != inventory["unresolved"]["climate"]["weekly_panel_sha256"]:
        raise ValueError("evaluation exposure receipt uses a different weekly panel")

    fold = exposure["folds"][target]
    if screen == "baseline":
        keys = fold["roles"]["evaluation"]["screens"]["baseline"]["eligible_keys"]
    else:
        keys = fold["common_evaluation_keys"][screen]
    # The pinned receipt validates seven-day native intervals but stores only their starts.
    expected = {
        (location, start, (date.fromisoformat(start) + timedelta(days=6)).isoformat())
        for location, start in keys
    }
    if not expected:
        raise ValueError(f"{target} {screen}: no common evaluation intervals")
    return expected, fold, weekly_digest, exposure_digest


def verify_evaluation_keys(exposure_file, baseline_keys, comparison_keys, target, screen, inventory):
    expected, fold, weekly_digest, exposure_digest = read_evaluation_support(
        exposure_file, target, screen, inventory,
    )
    baseline_hash = verify_key_file(baseline_keys, target, expected)
    comparison_hash = verify_key_file(comparison_keys, target, expected)
    return {
        "target": target,
        "screen": screen,
        "weekly_sha256": weekly_digest,
        "evaluation_exposure_sha256": exposure_digest,
        "evaluation_weeks": len(expected),
        "evaluation_keys_sha256": {"baseline": baseline_hash, "comparison": comparison_hash},
        "evaluation_exposure_by_location": comparison_exposure(fold, screen),
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("exposure_file", type=Path, help="pinned common evaluation exposure receipt")
    parser.add_argument("baseline_keys", type=Path, help="native weeks summed for the baseline score")
    parser.add_argument("comparison_keys", type=Path, help="native weeks summed for the comparison score")
    parser.add_argument("--target", choices=FOLDS, required=True)
    parser.add_argument("--screen", choices=SCREEN_NAMES, required=True)
    args = parser.parse_args()
    try:
        receipt = verify_evaluation_keys(
            args.exposure_file, args.baseline_keys, args.comparison_keys,
            args.target, args.screen, load_manifest(),
        )
    except (ValueError, OSError, KeyError, TypeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(receipt, indent=2))


if __name__ == "__main__":
    main()
