#!/usr/bin/env python3
"""Replay background test-volume proxies on the two US pilot training streams."""

import argparse
import csv
from datetime import date
import json
from pathlib import Path

import numpy as np
from scipy.optimize import minimize
from scipy.special import expit

from check_nrevss_background import OPENING, annual_harmonic
from export_pilot_fit_observations import fit_observations
from export_pilot_target_exposure import target_exposure
from stage_first_panel import digest


DIRECTIONS = (("hhs1", "hhs5"), ("hhs5", "hhs1"))
MINIMUM_TESTS = (1, 100)


def week_key(row):
    return row["week_start"], row["week_end"]


def design(rows):
    days = np.array([(date.fromisoformat(row["week_start"]) - OPENING).days + 3
                     for row in rows])
    return np.column_stack((np.ones(len(days)), annual_harmonic(days)))


def fit_donor(rows):
    matrix = design(rows)
    tests = np.array([int(row["denominator"]) for row in rows])
    positives = np.array([int(row["count"]) for row in rows])
    total = tests.sum()
    if np.linalg.matrix_rank(matrix) != matrix.shape[1] or not 0 < positives.sum() < total:
        raise ValueError("retained data do not support a seasonal PCR share fit")

    def loss_and_gradient(coefficients):
        logits = matrix @ coefficients
        loss = (tests @ np.logaddexp(0, logits) - positives @ logits) / total
        gradient = matrix.T @ (tests * expit(logits) - positives) / total
        return loss, gradient

    average = positives.sum() / total
    initial = [np.log(average / (1 - average)), 0, 0]
    result = minimize(loss_and_gradient, initial, jac=True, method="BFGS",
                      options={"gtol": 1e-9})
    if np.linalg.norm(result.jac, ord=np.inf) > 1e-8 or not np.isfinite(result.x).all():
        raise ValueError(f"retained PCR share fit failed to converge: {result.message}")
    return result.x


def predict_background(donor_rows, exposure_rows):
    coefficients = fit_donor(donor_rows)
    tests = np.array([int(row["denominator"]) for row in exposure_rows])
    return coefficients, tests * expit(-(design(exposure_rows) @ coefficients))


def errors(expected, observed):
    log_error = np.log(expected / observed)
    return {
        "predicted_to_observed_total": float(expected.sum() / observed.sum()),
        "median_absolute_log_error": float(np.median(np.abs(log_error))),
        "p90_absolute_centered_log_error": float(
            np.quantile(np.abs(log_error - np.median(log_error)), 0.9)),
    }


def replay_direction(bundle, donor, target):
    donor_rows = {week_key(row): row for row in fit_observations(bundle, target, "training")
                  if row["location_id"] == donor}
    exposure = {week_key(row): row for row in target_exposure(bundle, target)
                if row["strict_period"] == "train"}
    if donor_rows.keys() != exposure.keys():
        raise ValueError(f"{donor} and {target} have different complete training intervals")

    results = []
    for minimum in MINIMUM_TESTS:
        retained = {key: row for key, row in donor_rows.items()
                    if row["count"] != "" and int(row["denominator"] or 0) >= minimum}
        matched = sorted(key for key in retained if int(exposure[key]["denominator"] or 0) >= minimum)
        predictor_input = [exposure[key] for key in matched]
        coefficients, forecast = predict_background(list(retained.values()), predictor_input)

        # Use target outcomes only for the retrospective diagnostic.
        target_rows = {week_key(row): row for row in fit_observations(bundle, target, "calibration")}
        scored = [index for index, key in enumerate(matched) if target_rows[key]["count"] != ""]
        tests = np.array([int(predictor_input[index]["denominator"]) for index in scored])
        negatives = tests - np.array([int(target_rows[matched[index]]["count"]) for index in scored])
        if not len(negatives) or (negatives <= 0).any():
            raise ValueError(f"{target}: background log errors require positive observed negatives")
        results.append({
            "minimum_tests": minimum,
            "donor_training_weeks": len(retained),
            "target_exposure_weeks": len(matched),
            "target_audit_weeks": len(scored),
            "donor_logit_coefficients": coefficients.tolist(),
            "total_tests": errors(tests, negatives),
            "donor_seasonal_share": errors(forecast[scored], negatives),
        })
    return {"donor": donor, "target": target, "supports": results}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="directory produced by stage_first_panel.py")
    args = parser.parse_args()
    try:
        results = [replay_direction(args.bundle, donor, target) for donor, target in DIRECTIONS]
        report = {"weekly_sha256": digest(args.bundle / "weekly.csv"), "directions": results}
    except (ValueError, OSError, KeyError, TypeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(report, indent=2, allow_nan=False))


if __name__ == "__main__":
    main()
