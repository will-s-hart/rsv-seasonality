#!/usr/bin/env python3
"""Reconcile selected Japan NB2 training scores with the pinned pilot panel."""

import argparse
from collections import defaultdict
import csv
from io import StringIO
import json
import math
from pathlib import Path
import tomllib

from check_analysis_inputs import load_manifest
from check_pilot_profile_score_provenance import REFERENCES, pair_profiles, read_verified, selected_pairs
from export_pilot_fit_observations import fit_observations
from verify_pilot_pcr_profile_scores import ABSOLUTE_TOLERANCE, RELATIVE_TOLERANCE
from verify_pilot_training_keys import CSV_FIELDS, INTERVAL_FIELDS, verify_training_keys


REPORT_FIELDS = (*CSV_FIELDS, "denominator", "count", "expected_reports", "log_mass")
SITE_DENOMINATOR = "paediatric_sentinel_sites"


def nb2_log_mass(count, mean, shape):
    log_ratio = math.log(mean) - math.log(shape)
    correction = math.log1p(math.exp(-abs(log_ratio)))
    log_success = -max(0.0, log_ratio) - correction
    log_failure = min(0.0, log_ratio) - correction
    return (
        math.lgamma(count + shape) - math.lgamma(shape) - math.lgamma(count + 1)
        + shape * log_success + count * log_failure
    )


def verify_report(content, name, expected, shape, *, target):
    reader = csv.reader(StringIO(content.decode("utf-8"), newline=""), strict=True)
    if tuple(next(reader, ())) != REPORT_FIELDS:
        raise ValueError(f"{name}: expected the training report columns")

    seen = set()
    masses = defaultdict(list)
    errors = []
    for row in reader:
        where = f"{name}:{reader.line_num}"
        if len(row) != len(REPORT_FIELDS) or any(not value for value in row):
            raise ValueError(f"{where}: expected one complete weekly report")
        fold, location, start, end, denominator, count, mean_value, mass_value = row
        key = (location, start, end)
        if fold != target or key not in expected:
            raise ValueError(f"{where}: unexpected training interval")
        if key in seen:
            raise ValueError(f"{where}: duplicate training interval")
        seen.add(key)
        observation = expected[key]
        if observation["denominator_kind"] != SITE_DENOMINATOR:
            continue

        if (denominator, count) != (observation["denominator"], observation["count"]):
            raise ValueError(f"{where}: Japan count or site denominator disagrees with the pinned panel")
        mean, emitted = float(mean_value), float(mass_value)
        if not math.isfinite(mean) or mean <= 0 or not math.isfinite(emitted):
            raise ValueError(f"{where}: expected a finite positive mean and a finite log mass")
        recomputed = nb2_log_mass(int(count), mean, shape)
        if not math.isclose(emitted, recomputed, abs_tol=ABSOLUTE_TOLERANCE, rel_tol=RELATIVE_TOLERANCE):
            raise ValueError(f"{where}: emitted Japan log mass disagrees with the NB2 value")
        masses[location].append(recomputed)
        errors.append(abs(emitted - recomputed))

    if missing := expected.keys() - seen:
        raise ValueError(f"{name}: {len(missing)} missing training intervals")
    return {location: math.fsum(values) for location, values in masses.items()}, max(errors)


def verify_japan_profile_scores(bundle, directory, run_sha, weekly_pin, *, target="none",
                                paths=REFERENCES, all_points=False):
    run = tomllib.loads(read_verified(directory, "run.toml", run_sha).decode("utf-8"))
    if run["target"] != target or run["training_only"] is not True or run["synthetic"] is not False:
        raise ValueError(f"run.toml: expected a measured training profile for target {target}")
    if run["weekly_sha256"] != weekly_pin:
        raise ValueError("run.toml: weekly SHA-256 does not match the release pin")
    shape = run["japan_nb2_shape"]
    if type(shape) not in (int, float) or not math.isfinite(shape) or shape <= 0:
        raise ValueError("run.toml: Japan NB2 shape must be finite and positive")

    screen = run["screen"]
    hashes = run["output_sha256"]
    profile_bytes = read_verified(directory, "profiles.csv", hashes["profiles.csv"])
    key_receipt = verify_training_keys(
        bundle, directory / "training-keys.csv", screen, weekly_pin, target=target,
    )
    if key_receipt["training_keys_sha256"] != hashes["training-keys.csv"]:
        raise ValueError("training-keys.csv: SHA-256 mismatch")

    expected = {}
    japan_exposure = defaultdict(list)
    for row in fit_observations(bundle, target, "training", screen=screen, weekly_pin=weekly_pin):
        expected[tuple(row[field] for field in INTERVAL_FIELDS)] = row
        if row["denominator_kind"] == SITE_DENOMINATOR:
            japan_exposure[row["location_id"]].append(int(row["denominator"]))
    if not japan_exposure:
        raise ValueError("the screen has no eligible Japan training weeks")

    selected = []
    groups = pair_profiles(profile_bytes)
    for path, index, pair, reasons in selected_pairs(groups, paths=paths, all_points=all_points):
        fits = {}
        for law in pair:
            name = f"{path}-{index}-{law}-reports.csv"
            content = read_verified(directory, name, hashes[name])
            scores, max_error = verify_report(content, name, expected, shape, target=target)
            fits[law] = {
                "reports_sha256": hashes[name],
                "maximum_absolute_log_mass_error": max_error,
                "japan_scores_by_location": scores,
            }
        selected.append({
            "path": path, "index": index, "selection_reasons": reasons, "fits": fits,
            "beta_binomial_fit_minus_binomial_fit": {
                location: fits["beta_binomial"]["japan_scores_by_location"][location]
                - fits["binomial"]["japan_scores_by_location"][location]
                for location in japan_exposure
            },
        })

    return {
        "run_sha256": run_sha,
        "run_commit": run["commit"],
        "japan_nb2_shape": shape,
        "profiles_sha256": hashes["profiles.csv"],
        "training_key_receipt": key_receipt,
        "japan_exposure_by_location": {
            location: {"weeks": len(denominators), "sentinel_site_weeks": sum(denominators)}
            for location, denominators in japan_exposure.items()
        },
        "selected_pairs": selected,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="directory produced by stage_first_panel.py")
    parser.add_argument("directory", type=Path, help="run record, profile table, keys and selected report files")
    parser.add_argument("--run-sha256", required=True, help="independently supplied run.toml SHA-256")
    args = parser.parse_args()
    try:
        weekly_pin = load_manifest()["unresolved"]["climate"]["weekly_panel_sha256"]
        receipt = verify_japan_profile_scores(args.bundle, args.directory, args.run_sha256, weekly_pin)
    except (ArithmeticError, OSError, ValueError, KeyError, TypeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(receipt, indent=2, sort_keys=True, allow_nan=False))


if __name__ == "__main__":
    main()
