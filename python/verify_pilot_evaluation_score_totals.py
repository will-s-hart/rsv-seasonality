#!/usr/bin/env python3
"""Verify paired pilot weekly score members and reconcile their location totals."""

import argparse
import csv
from datetime import date, timedelta
from decimal import Decimal, InvalidOperation
from io import StringIO
import json
from math import fsum, inf, isfinite
from pathlib import Path
import tomllib

from check_analysis_inputs import load_manifest
from verify_pilot_evaluation_keys import verify_evaluation_keys
from verify_pilot_fixed_prediction import read_pinned
from verify_pilot_training_keys import CSV_FIELDS


ROLES = ("baseline", "comparison")
SCORE_FIELDS = (*CSV_FIELDS, "log_mass")


def read_score_member(path, score_pin, expected_keys):
    reader = csv.reader(StringIO(read_pinned(path, score_pin), newline=""), strict=True)
    if tuple(next(reader, ())) != SCORE_FIELDS:
        raise ValueError(f"{path.name}: expected columns {','.join(SCORE_FIELDS)}")
    masses = {}
    for row in reader:
        if len(row) != len(SCORE_FIELDS):
            raise ValueError(f"{path.name} line {reader.line_num}: expected one complete score row")
        key = tuple(row[:-1])
        if key not in expected_keys:
            raise ValueError(f"{path.name} line {reader.line_num}: unexpected evaluation interval")
        if key in masses:
            raise ValueError(f"{path.name} line {reader.line_num}: duplicate evaluation interval")
        try:
            written = Decimal(row[-1])
        except InvalidOperation as error:
            raise ValueError(f"{path.name} line {reader.line_num}: invalid log probability mass") from error
        if written.is_nan() or written > 0:
            raise ValueError(f"{path.name} line {reader.line_num}: invalid log probability mass")
        mass = float(written)
        if mass == -inf and written.is_finite():
            raise ValueError(f"{path.name} line {reader.line_num}: log probability mass exceeds float range")
        masses[key] = mass
    missing = expected_keys - masses.keys()
    if missing:
        raise ValueError(f"{path.name}: {len(missing)} missing evaluation intervals")
    return masses


def location_scores(keys, baseline, comparison):
    base = [baseline[key] for key in keys]
    comp = [comparison[key] for key in keys]
    base_total = -inf if -inf in base else fsum(base)
    comp_total = -inf if -inf in comp else fsum(comp)
    if isfinite(base_total) and isfinite(comp_total):
        gap = fsum(other - first for first, other in zip(base, comp, strict=True))
    elif base_total == comp_total:
        gap = None
    else:
        gap = "+Inf" if base_total == -inf else "-Inf"
    return {
        "weeks": len(keys),
        "baseline_log_mass": "-Inf" if base_total == -inf else base_total,
        "comparison_log_mass": "-Inf" if comp_total == -inf else comp_total,
        "comparison_minus_baseline": gap,
    }


def year_scores(keys, baseline, comparison):
    by_year = {}
    for key in keys:
        midpoint = date.fromisoformat(key[2]) + timedelta(days=3)
        by_year.setdefault(str(midpoint.year), []).append(key)
    return {year: location_scores(year_keys, baseline, comparison) for year, year_keys in by_year.items()}


def summarize_score_totals(cal, delivery_pin, masses, member_pins, *, by_evaluation_year=False):
    """Aggregate score members already verified against the same calendar."""
    baseline, comparison = masses["baseline"], masses["comparison"]
    by_location = {}
    for key in sorted(baseline):
        by_location.setdefault(key[1], []).append(key)
    result = {
        "target": cal["target"],
        "screen": cal["screen"],
        "score_delivery_receipt_sha256": delivery_pin,
        "evaluation_weeks": cal["evaluation_weeks"],
        "evaluation_scores_sha256": member_pins,
        "by_location": {
            location: {
                **cal["evaluation_exposure_by_location"][location],
                **location_scores(keys, baseline, comparison),
            }
            for location, keys in by_location.items()
        },
    }
    if by_evaluation_year:
        result["by_location_and_year"] = {
            location: year_scores(keys, baseline, comparison) for location, keys in by_location.items()
        }
    return result


def verify_score_totals(delivery, delivery_pin, exposure, key_files, run_files, score_files, inventory, *,
                        by_evaluation_year=False):
    receipt = json.loads(read_pinned(delivery, delivery_pin))
    recorded_calendar = receipt["calendar"]
    cal = verify_evaluation_keys(exposure, key_files["baseline"], key_files["comparison"],
                                 recorded_calendar["target"], recorded_calendar["screen"], inventory)
    if cal != recorded_calendar:
        raise ValueError("delivered calendar disagrees with the verified release and native key files")

    score_runs = receipt["scores"]["score_runs"] if "scores" in receipt else receipt["score_runs"]
    masses, member_pins = {}, {}
    for role in ROLES:
        run_file = run_files[role]
        run = tomllib.loads(read_pinned(run_file, score_runs[role]["run_sha256"]))
        key_pin = cal["evaluation_keys_sha256"][role]
        if (run.get("role") != role or run.get("commit") != score_runs[role]["commit"]
                or run.get("evaluation_keys_sha256") != key_pin):
            raise ValueError(f"{run_file.name}: role, commit or key digest disagrees with the verified delivery")
        keys = csv.reader(StringIO(read_pinned(key_files[role], key_pin), newline=""), strict=True)
        next(keys)
        expected_keys = {tuple(row) for row in keys}
        member_pins[role] = run["evaluation_scores_sha256"]
        masses[role] = read_score_member(score_files[role], member_pins[role], expected_keys)
    return summarize_score_totals(cal, delivery_pin, masses, member_pins, by_evaluation_year=by_evaluation_year)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("delivery", type=Path, help="verified paired-score delivery receipt")
    parser.add_argument("exposure", type=Path, help="pinned common evaluation exposure receipt")
    parser.add_argument("--delivery-sha256", required=True, help="digest from the paired delivery verification")
    parser.add_argument("--by-evaluation-year", action="store_true",
                        help="also subtotal the common weeks by the calendar year of each week's midpoint")
    for role in ROLES:
        parser.add_argument(f"--{role}-keys", type=Path, required=True)
        parser.add_argument(f"--{role}-run", type=Path, required=True)
        parser.add_argument(f"--{role}-scores", type=Path, required=True)
    args = parser.parse_args()
    try:
        result = verify_score_totals(
            args.delivery, args.delivery_sha256, args.exposure,
            {role: getattr(args, f"{role}_keys") for role in ROLES},
            {role: getattr(args, f"{role}_run") for role in ROLES},
            {role: getattr(args, f"{role}_scores") for role in ROLES},
            load_manifest(), by_evaluation_year=args.by_evaluation_year,
        )
    except (OSError, ValueError, KeyError, TypeError, OverflowError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(result, indent=2, sort_keys=True, allow_nan=False))


if __name__ == "__main__":
    main()
