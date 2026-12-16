#!/usr/bin/env python3
"""Report paired pilot weekly score totals by location on the common evaluation calendar."""

import argparse
import csv
from datetime import date, timedelta
from decimal import Decimal, InvalidOperation
from io import StringIO
import json
from math import fsum, inf, isfinite
from pathlib import Path
import tomllib

from check_analysis_inputs import SHA256, load_manifest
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
    if delivery_pin is not None:
        result["score_delivery_receipt_sha256"] = delivery_pin
    if by_evaluation_year:
        result["by_location_and_year"] = {
            location: year_scores(keys, baseline, comparison) for location, keys in by_location.items()
        }
    return result


def read_paired_score_members(cal, key_files, runs, score_files):
    masses, member_pins = {}, {}
    for role in ROLES:
        key_pin = cal["evaluation_keys_sha256"][role]
        keys = csv.reader(StringIO(read_pinned(key_files[role], key_pin), newline=""), strict=True)
        next(keys)
        expected_keys = {tuple(row) for row in keys}
        member_pins[role] = runs[role]["evaluation_scores_sha256"]
        masses[role] = read_score_member(score_files[role], member_pins[role], expected_keys)
    return masses, member_pins


def verify_score_totals(delivery, delivery_pin, exposure, key_files, run_files, score_files, inventory, *,
                        by_evaluation_year=False):
    receipt = json.loads(read_pinned(delivery, delivery_pin))
    recorded_calendar = receipt["calendar"]
    cal = verify_evaluation_keys(exposure, key_files["baseline"], key_files["comparison"],
                                 recorded_calendar["target"], recorded_calendar["screen"], inventory)
    if cal != recorded_calendar:
        raise ValueError("delivered calendar disagrees with the verified release and native key files")

    score_runs = receipt["scores"]["score_runs"] if "scores" in receipt else receipt["score_runs"]
    runs = {}
    for role in ROLES:
        run_file = run_files[role]
        run = tomllib.loads(read_pinned(run_file, score_runs[role]["run_sha256"]))
        key_pin = cal["evaluation_keys_sha256"][role]
        if (run.get("role") != role or run.get("commit") != score_runs[role]["commit"]
                or run.get("evaluation_keys_sha256") != key_pin):
            raise ValueError(f"{run_file.name}: role, commit or key digest disagrees with the verified delivery")
        runs[role] = run
    masses, member_pins = read_paired_score_members(cal, key_files, runs, score_files)
    return summarize_score_totals(cal, delivery_pin, masses, member_pins, by_evaluation_year=by_evaluation_year)


def report_score_totals(exposure, target, screen, key_files, run_files, run_pins, score_files, inventory, *,
                        by_evaluation_year=False):
    """Report a comparison from two independently pinned scorer records and their CSVs."""
    cal = verify_evaluation_keys(exposure, key_files["baseline"], key_files["comparison"],
                                 target, screen, inventory)
    common = {field: cal[field] for field in ("target", "screen", "weekly_sha256", "evaluation_exposure_sha256")}
    runs = {}
    for role in ROLES:
        path = run_files[role]
        run = tomllib.loads(read_pinned(path, run_pins[role]))
        expected = {**common, "role": role, "evaluation_keys_sha256": cal["evaluation_keys_sha256"][role]}
        for field, value in expected.items():
            if run.get(field) != value:
                raise ValueError(f"{path.name}: {field} disagrees with the requested comparison")
        pins = ("prediction_run_sha256", "evaluation_observations_sha256")
        if "calibration_run_sha256" in run:
            pins += ("calibration_run_sha256",)
        for field in pins:
            value = run.get(field)
            if not isinstance(value, str) or not SHA256.fullmatch(value):
                raise ValueError(f"{path.name}: invalid {field}")
        runs[role] = run

    baseline, comparison = (runs[role] for role in ROLES)
    observation_pin = baseline["evaluation_observations_sha256"]
    if comparison["evaluation_observations_sha256"] != observation_pin:
        raise ValueError("score runs use different observation releases")
    producer_pins = {role: runs[role]["prediction_run_sha256"] for role in ROLES}
    if len(set(producer_pins.values())) != len(ROLES):
        raise ValueError("score roles require distinct producer records")
    calibration_pin = baseline.get("calibration_run_sha256")
    comparison_calibration_pin = comparison.get("calibration_run_sha256")
    if (calibration_pin is None) != (comparison_calibration_pin is None):
        raise ValueError("score runs must both be blind or both be calibrated")
    if calibration_pin != comparison_calibration_pin:
        raise ValueError("calibrated score runs must come from the same calibration run")

    masses, member_pins = read_paired_score_members(cal, key_files, runs, score_files)
    result = {
        **summarize_score_totals(cal, None, masses, member_pins, by_evaluation_year=by_evaluation_year),
        "mode": "calibrated" if calibration_pin is not None else "blind",
        "evaluation_observations_sha256": observation_pin,
        "score_run_sha256": run_pins,
        "prediction_run_sha256": producer_pins,
    }
    if calibration_pin is not None:
        result["calibration_run_sha256"] = calibration_pin
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("delivery", type=Path, nargs="?", help="historical paired-score delivery receipt")
    parser.add_argument("exposure", type=Path, help="pinned common evaluation exposure receipt")
    parser.add_argument("--delivery-sha256", help="historical paired delivery digest")
    parser.add_argument("--target", help="target fold for the direct report")
    parser.add_argument("--screen", help="common scoring screen for the direct report")
    parser.add_argument("--by-evaluation-year", action="store_true",
                        help="also subtotal the common weeks by the calendar year of each week's midpoint")
    for role in ROLES:
        parser.add_argument(f"--{role}-keys", type=Path, required=True)
        parser.add_argument(f"--{role}-run", type=Path, required=True)
        parser.add_argument(f"--{role}-scores", type=Path, required=True)
        parser.add_argument(f"--{role}-run-sha256", help=f"published {role} score run digest for the direct report")
    args = parser.parse_args()
    key_files = {role: getattr(args, f"{role}_keys") for role in ROLES}
    run_files = {role: getattr(args, f"{role}_run") for role in ROLES}
    score_files = {role: getattr(args, f"{role}_scores") for role in ROLES}
    run_pins = {role: getattr(args, f"{role}_run_sha256") for role in ROLES}
    direct_flags = (args.target, args.screen, *run_pins.values())
    try:
        if args.delivery is None:
            if args.delivery_sha256 is not None or None in direct_flags:
                parser.error("direct reporting requires --target, --screen and both score run digests")
            result = report_score_totals(
                args.exposure, args.target, args.screen, key_files, run_files, run_pins, score_files,
                load_manifest(), by_evaluation_year=args.by_evaluation_year,
            )
        else:
            if args.delivery_sha256 is None or any(value is not None for value in direct_flags):
                parser.error("historical delivery requires --delivery-sha256 and takes no direct reporting flags")
            result = verify_score_totals(
                args.delivery, args.delivery_sha256, args.exposure, key_files, run_files, score_files,
                load_manifest(), by_evaluation_year=args.by_evaluation_year,
            )
    except (OSError, ValueError, KeyError, TypeError, OverflowError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(result, indent=2, sort_keys=True, allow_nan=False))


if __name__ == "__main__":
    main()
