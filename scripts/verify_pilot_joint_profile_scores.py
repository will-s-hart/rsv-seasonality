#!/usr/bin/env python3
"""Reconcile selected pilot training scores with the profile table."""

import argparse
import csv
from io import StringIO
import json
import math
from pathlib import Path

from check_analysis_inputs import load_manifest
from check_pilot_profile_score_provenance import LAWS, REFERENCES, check_score_provenance, read_verified
from export_pilot_target_exposure import SOURCE_EXPOSURE
from verify_pilot_japan_profile_scores import verify_japan_profile_scores
from verify_pilot_pcr_profile_scores import (
    ABSOLUTE_TOLERANCE,
    RELATIVE_TOLERANCE,
    verify_paired_pcr_scores,
)
from verify_pilot_training_keys import INTERVAL_FIELDS


def csv_rows(content):
    return csv.DictReader(StringIO(content.decode("utf-8"), newline=""), strict=True)


def check_pcr_projection(weekly, reports, locations, name):
    # Both member headers and native keys have already been validated.
    reported = {
        tuple(row[field] for field in INTERVAL_FIELDS): row
        for row in csv_rows(reports) if row["location_id"] in locations
    }
    for row in csv_rows(weekly):
        key = tuple(row[field] for field in INTERVAL_FIELDS)
        report = reported[key]
        if (report["denominator"], report["count"], report["log_mass"]) != (
            row["reported_tests"], row["reported_positives"], row["log_mass"],
        ):
            raise ValueError(f"{name}: training report and PCR projection disagree at {key}")
        mean = float(report["expected_reports"])
        if not math.isfinite(mean) or mean < 0:
            raise ValueError(f"{name}: invalid expected positive tests at {key}")
        probability = mean / (mean + int(row["reported_tests"]))
        if not math.isclose(probability, float(row["probability"]), rel_tol=RELATIVE_TOLERANCE):
            raise ValueError(f"{name}: reported-test probability disagrees with the saved mean at {key}")


def verify_joint_profile_scores(bundle, directory, run_sha, weekly_pin, *, target="none",
                                paths=REFERENCES, all_points=False):
    provenance = check_score_provenance(directory, run_sha, paths=paths, all_points=all_points)
    if provenance["target"] != target:
        raise ValueError(f"run.toml: expected target {target}")
    if provenance["pcr_background"] != "reported_tests":
        raise ValueError("run.toml: expected the reported-test background")
    japan = verify_japan_profile_scores(
        bundle, directory, run_sha, weekly_pin, target=target, paths=paths, all_points=all_points,
    )
    japan_pairs = {(pair["path"], pair["index"]): pair["fits"] for pair in japan["selected_pairs"]}

    for pair in provenance["selected_pairs"]:
        path, index = pair["path"], pair["index"]
        binomial, beta = (pair["fits"][law] for law in LAWS)
        pcr = verify_paired_pcr_scores(
            bundle, directory / binomial["weekly_file"], directory / beta["weekly_file"],
            target=provenance["target"], screen=provenance["screen"],
            concentration=float(beta["concentration"]), weekly_pin=weekly_pin,
        )
        locations = pcr["pcr_training_scores_by_location"]
        for law, fit in pair["fits"].items():
            if pcr[f"{law}_scores_sha256"] != fit["weekly_sha256"]:
                raise ValueError(f"{fit['weekly_file']}: SHA-256 mismatch")
            japan_fit = japan_pairs[path, index][law]
            name = f"{path}-{index}-{law}-reports.csv"
            reports = read_verified(directory, name, japan_fit["reports_sha256"])
            weekly = read_verified(directory, fit["weekly_file"], fit["weekly_sha256"])
            check_pcr_projection(weekly, reports, locations, name)
            location_scores = {
                **japan_fit["japan_scores_by_location"],
                **{key: values[f"{law}_log_mass"] for key, values in locations.items()},
            }
            total = math.fsum(location_scores.values())
            expected = fit["exact_loglikelihood"]
            if not math.isclose(total, expected, abs_tol=ABSOLUTE_TOLERANCE, rel_tol=RELATIVE_TOLERANCE):
                raise ValueError(f"profiles.csv {path}/{index}/{law}: joint log score disagrees")
            fit.update(
                reports_sha256=japan_fit["reports_sha256"],
                scores_by_location=location_scores,
                recomputed_exact_loglikelihood=total,
                absolute_total_error=abs(total - expected),
                maximum_absolute_weekly_error=max(
                    japan_fit["maximum_absolute_log_mass_error"],
                    pcr["maximum_absolute_log_mass_error"][law],
                ),
            )
    return provenance


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="directory produced by stage_first_panel.py")
    parser.add_argument("directory", type=Path, help="pinned run record and selected training score files")
    parser.add_argument("--run-sha256", required=True, help="independently supplied run.toml SHA-256")
    parser.add_argument("--target", choices=("none", *SOURCE_EXPOSURE), default="none",
                        help="expected held location in a joint profile")
    parser.add_argument("--profile-path", choices=REFERENCES, help="verify one path instead of both")
    args = parser.parse_args()
    paths = (args.profile_path,) if args.profile_path else REFERENCES
    try:
        weekly_pin = load_manifest()["unresolved"]["climate"]["weekly_panel_sha256"]
        receipt = verify_joint_profile_scores(
            args.bundle, args.directory, args.run_sha256, weekly_pin, target=args.target, paths=paths,
        )
    except (ArithmeticError, OSError, ValueError, KeyError, TypeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(receipt, indent=2, sort_keys=True, allow_nan=False))


if __name__ == "__main__":
    main()
