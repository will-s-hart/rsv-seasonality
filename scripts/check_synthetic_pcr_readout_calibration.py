#!/usr/bin/env python3
"""Verify strict concavity and fitted scores for the synthetic fixed-PCR slice."""

import argparse
from collections import defaultdict
import csv
from math import log, sqrt
from pathlib import Path

import numpy as np
from scipy.optimize import brentq
from scipy.special import betaln, digamma, expit, gammaln, logit, polygamma


CONCENTRATION = 350
LOG_BOUND = log(2)
CELLS = 32
SLICE_FIELDS = ("seed", "location", "temperature_weight", "joint_weight")


def read_slices(directory):
    training = defaultdict(dict)
    with (directory / "weekly.csv").open(newline="", encoding="utf-8") as stream:
        for row in csv.DictReader(stream):
            if row["period"] != "train":
                continue
            key = tuple(row[field] for field in SLICE_FIELDS)
            week = row["week_end"]
            successes, tests = int(row["detections"]), int(row["tests"])
            probability = float(row["probability"])
            if week in training[key] or not (0 <= successes <= tests and tests > 0 and 0 < probability < 1):
                raise ValueError(f"invalid or duplicate training row at {key}, {week}")
            training[key][week] = successes, tests - successes, probability

    fitted = {}
    with (directory / "fits.csv").open(newline="", encoding="utf-8") as stream:
        for row in csv.DictReader(stream):
            if row["family"] != "beta_binomial_350" or row["calibration"] != "calibrated":
                continue
            key = tuple(row[field] for field in SLICE_FIELDS)
            if key in fitted:
                raise ValueError(f"duplicate calibrated beta-binomial result at {key}")
            fitted[key] = row
    if not training or training.keys() != fitted.keys():
        raise ValueError("the training and fitted slices must have the same nonempty key set")
    return training, fitted


def probability_slope(p, successes, failures):
    alpha, beta = CONCENTRATION * p, CONCENTRATION * (1 - p)
    return CONCENTRATION * (
        digamma(alpha + successes) - digamma(alpha)
        - digamma(beta + failures) + digamma(beta)
    )


def curvature_upper(p_low, p_high, successes, failures):
    # The negative probability curvature is a sum of positive reciprocal
    # squares. Bound each sum using its largest shape over this interval.
    alpha, beta = CONCENTRATION * p_high, CONCENTRATION * (1 - p_low)
    magnitude_lower = CONCENTRATION**2 * (
        polygamma(1, alpha) - polygamma(1, alpha + successes)
        + polygamma(1, beta) - polygamma(1, beta + failures)
    )
    min_p_dot = np.minimum(p_low * (1 - p_low), p_high * (1 - p_high))

    def p_second(p):
        return p * (1 - p) * (1 - 2 * p)

    second_low = np.minimum(p_second(p_low), p_second(p_high))
    second_high = np.maximum(p_second(p_low), p_second(p_high))
    critical_max, critical_min = (3 - sqrt(3)) / 6, (3 + sqrt(3)) / 6
    second_low = np.where((p_low <= critical_min) & (critical_min <= p_high),
                          p_second(critical_min), second_low)
    second_high = np.where((p_low <= critical_max) & (critical_max <= p_high),
                           p_second(critical_max), second_high)
    slopes = np.stack((probability_slope(p_low, successes, failures),
                       probability_slope(p_high, successes, failures)))
    # The probability slope decreases over the interval. The maximum of its
    # product with p'' is bounded by the four corners of the two ranges.
    product_upper = np.max(np.stack((slopes * second_low, slopes * second_high)), axis=(0, 1))
    return np.sum(-magnitude_lower * min_p_dot**2 + product_upper, axis=-1)


def audit_slice(weeks, saved):
    if len(weeks) != int(saved["training_weeks"]):
        raise ValueError("training week count differs from the saved fit")
    successes, failures, fixed = np.array(list(weeks.values())).T
    logits = logit(fixed)
    edges = np.linspace(-LOG_BOUND, LOG_BOUND, CELLS + 1)
    probabilities = expit(logits + edges[:, None])
    bound = np.max(curvature_upper(probabilities[:-1], probabilities[1:], successes, failures))
    if not bound < 0:
        raise ValueError(f"could not certify strict concavity on the saved bracket: {bound}")

    def slope(log_multiplier):
        p = expit(logits + log_multiplier)
        return np.dot(probability_slope(p, successes, failures), p * (1 - p))

    if not slope(-LOG_BOUND) > 0 > slope(LOG_BOUND):
        raise ValueError("calibration maximum is on the boundary")
    optimum = brentq(slope, -LOG_BOUND, LOG_BOUND)
    p = expit(logits + optimum)
    a, b = CONCENTRATION * p, CONCENTRATION * (1 - p)
    log_choose = gammaln(successes + failures + 1) - gammaln(successes + 1) - gammaln(failures + 1)
    score = np.sum(log_choose + betaln(a + successes, b + failures) - betaln(a, b))
    multiplier = np.exp(optimum)
    saved_multiplier = float(saved["odds_multiplier"])
    saved_score = float(saved["training_loglikelihood"])
    if not (0.5 <= saved_multiplier <= 2 and np.isfinite(saved_score)):
        raise ValueError("invalid saved calibrated multiplier or score")
    return bound, abs(multiplier - saved_multiplier), score - saved_score


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("results", type=Path, help="synthetic PCR readout results with weekly.csv and fits.csv")
    args = parser.parse_args()
    slices, fitted = read_slices(args.results)
    checks = np.array([audit_slice(weeks, fitted[key]) for key, weeks in slices.items()])
    print(f"training_slices={len(slices)}")
    print(f"training_rows={sum(map(len, slices.values()))}")
    print(f"intervals_per_slice={CELLS}")
    print(f"largest_curvature_upper_bound={max(checks[:, 0]):.9f}")
    print(f"max_multiplier_difference={max(checks[:, 1]):.9g}")
    print(f"max_absolute_log_score_difference={max(abs(checks[:, 2])):.9g}")
    if max(checks[:, 1]) > 1e-4 or max(abs(checks[:, 2])) > 2e-6:
        raise ValueError("saved calibration disagrees with the independently verified optimum")


if __name__ == "__main__":
    main()
