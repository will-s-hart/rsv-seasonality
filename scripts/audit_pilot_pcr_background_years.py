#!/usr/bin/env python3
"""Compare PCR background proxies by omitting one pilot training year at a time."""

import argparse
import csv
from datetime import date, timedelta
import json
from pathlib import Path

import numpy as np
from scipy.special import expit

from audit_pilot_donor_pcr_background import DIRECTIONS, design, fit_donor
from check_analysis_inputs import load_manifest, verify_sha256
from export_pilot_fit_observations import fit_observations


LOCATIONS = ("hhs1", "hhs5")
SCREENS = ("baseline", "min_100_tests")


def midpoint_year(row):
    return (date.fromisoformat(row["week_start"]) + timedelta(days=3)).year


def test_counts(rows):
    return np.array([int(row["denominator"]) for row in rows])


def negative_counts(rows):
    negatives = test_counts(rows) - np.array([int(row["count"]) for row in rows])
    if (negatives <= 0).any():
        raise ValueError("PCR background errors require strictly positive reported negatives")
    return negatives


def background(rows, coefficients):
    tests = test_counts(rows)
    if coefficients is None:
        return tests
    return tests * expit(-(design(rows) @ coefficients))


def train_background(training_rows, coefficients):
    """Fit a common multiplicative level on the reference weeks."""
    log_ratio = np.log(negative_counts(training_rows) / background(training_rows, coefficients))
    return float(np.median(log_ratio))


def errors(log_errors):
    absolute = np.abs(log_errors)
    return {
        "median_absolute_log_error": float(np.median(absolute)),
        "p90_absolute_log_error": float(np.quantile(absolute, 0.9)),
    }


def audit_screen(observations):
    years = sorted({midpoint_year(row) for rows in observations.values() for row in rows})
    report = {location: {"by_year": []} for location in LOCATIONS}
    for partner, location in DIRECTIONS:
        pooled = {name: [] for name in ("total_tests", "same_region_share", "partner_region_share")}
        for year in years:
            reference = [row for row in observations[location] if midpoint_year(row) != year]
            partner_reference = [row for row in observations[partner] if midpoint_year(row) != year]
            comparison = [row for row in observations[location] if midpoint_year(row) == year]
            if not comparison:
                raise ValueError(f"{location}: missing comparison weeks for {year}")
            candidates = {
                "total_tests": None,
                "same_region_share": fit_donor(reference),
                "partner_region_share": fit_donor(partner_reference),
            }
            target_negatives = negative_counts(comparison)
            metrics = {}
            for name, coefficients in candidates.items():
                log_scale = train_background(reference, coefficients)
                log_error = np.log(background(comparison, coefficients) / target_negatives)
                adjusted = log_error + log_scale
                pooled[name].extend(adjusted)
                metrics[name] = {
                    "share_logit_coefficients": None if coefficients is None else coefficients.tolist(),
                    "reference_log_background_scale": log_scale,
                    "unadjusted_median_absolute_log_error": float(np.median(np.abs(log_error))),
                    **errors(adjusted),
                }
            report[location]["by_year"].append({
                "comparison_year": year,
                "comparison_weeks": len(comparison),
                "comparison_tests": int(test_counts(comparison).sum()),
                "location_reference_weeks": len(reference),
                "partner_reference_weeks": len(partner_reference),
                "backgrounds": metrics,
            })
        report[location]["pooled_adjusted_errors"] = {
            name: errors(values) for name, values in pooled.items()
        }
    return report


def replay(bundle):
    pin = load_manifest()["unresolved"]["climate"]["weekly_panel_sha256"]
    verify_sha256(bundle / "weekly.csv", pin)
    receipt = {"weekly_sha256": pin, "screens": {}}
    for screen in SCREENS:
        rows = fit_observations(bundle, "none", "training", screen=screen)
        observations = {
            location: [row for row in rows if row["location_id"] == location]
            for location in LOCATIONS
        }
        receipt["screens"][screen] = audit_screen(observations)
    return receipt


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="directory produced by stage_first_panel.py")
    args = parser.parse_args()
    try:
        receipt = replay(args.bundle)
    except (OSError, ValueError, KeyError, TypeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(receipt, indent=2, sort_keys=True, allow_nan=False))


if __name__ == "__main__":
    main()
