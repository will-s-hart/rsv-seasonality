#!/usr/bin/env python3
"""Reconcile paired weekly PCR training scores with the pinned pilot panel."""

import argparse
from collections import defaultdict
import csv
from hashlib import sha256
from io import StringIO
import json
import math
from pathlib import Path

from audit_pilot_observation_eligibility import SCREEN_NAMES
from check_analysis_inputs import load_manifest
from export_pilot_fit_observations import FOLDS, fit_observations
from verify_pilot_training_keys import CSV_FIELDS, INTERVAL_FIELDS


SCORE_FIELDS = (*CSV_FIELDS, "reported_tests", "reported_positives", "probability", "log_mass")
ABSOLUTE_TOLERANCE = 1e-7
RELATIVE_TOLERANCE = 1e-12


def log_rising_correction(log_shape, count):
    """Sum log(1 + i / shape) without overflowing the ratio."""
    terms = (math.log(index) - log_shape for index in range(1, count))
    return math.fsum(max(0.0, term) + math.log1p(math.exp(-abs(term))) for term in terms)


def log_mass(tests, positives, probability, concentration=math.inf):
    if probability == 0:
        return 0.0 if positives == 0 else -math.inf
    if probability == 1:
        return 0.0 if positives == tests else -math.inf

    negatives = tests - positives
    log_p = math.log(probability)
    log_q = math.log1p(-probability)
    binomial = math.log(math.comb(tests, positives)) + positives * log_p + negatives * log_q
    if concentration == math.inf:
        return binomial

    log_shape = math.log(concentration)
    return math.fsum((
        binomial,
        log_rising_correction(log_shape + log_p, positives),
        log_rising_correction(log_shape + log_q, negatives),
        -log_rising_correction(log_shape, tests),
    ))


def verify_score_file(path, target, expected, concentration):
    score_bytes = path.read_bytes()
    reader = csv.reader(StringIO(score_bytes.decode("utf-8"), newline=""), strict=True)
    if tuple(next(reader, ())) != SCORE_FIELDS:
        raise ValueError(f"{path.name}: expected columns {','.join(SCORE_FIELDS)}")

    scores = {}
    errors = []
    for row in reader:
        where = f"{path.name}:{reader.line_num}"
        if len(row) != len(SCORE_FIELDS) or any(not value for value in row):
            raise ValueError(f"{where}: expected one complete weekly PCR score")
        fold, location, first, last, tests, positives, probability, score = row
        key = (location, first, last)
        if fold != target or key not in expected:
            raise ValueError(f"{where}: unexpected interval for {target}")
        if key in scores:
            raise ValueError(f"{where}: duplicate interval")
        if (tests, positives) != expected[key]:
            raise ValueError(f"{where}: reported PCR counts disagree with the pinned panel")

        p, emitted = float(probability), float(score)
        if not 0 <= p <= 1 or not math.isfinite(emitted):
            raise ValueError(f"{where}: expected a probability in [0, 1] and a finite log mass")
        recomputed = log_mass(int(tests), int(positives), p, concentration)
        if not math.isclose(emitted, recomputed, abs_tol=ABSOLUTE_TOLERANCE, rel_tol=RELATIVE_TOLERANCE):
            raise ValueError(f"{where}: emitted log mass disagrees with the recomputed value")
        scores[key] = recomputed
        errors.append(abs(recomputed - emitted))

    missing = expected.keys() - scores.keys()
    if missing:
        raise ValueError(f"{path.name}: {len(missing)} missing training intervals")
    return scores, sha256(score_bytes).hexdigest(), max(errors)


def verify_paired_pcr_scores(bundle, binomial_file, beta_file, *, target, screen, concentration, weekly_pin):
    if screen not in SCREEN_NAMES:
        raise ValueError(f"unknown observation screen: {screen}")
    if not concentration > 0:
        raise ValueError("concentration must be positive or inf for the binomial limit")
    observations = fit_observations(bundle, target, "training", screen=screen, weekly_pin=weekly_pin)
    expected = {
        tuple(row[field] for field in INTERVAL_FIELDS): (row["denominator"], row["count"])
        for row in observations if row["denominator_kind"] == "reported_tests"
    }
    if not expected:
        raise ValueError("the selected fold and screen have no eligible PCR training weeks")

    binomial, binomial_sha, binomial_error = verify_score_file(binomial_file, target, expected, math.inf)
    beta, beta_sha, beta_error = verify_score_file(beta_file, target, expected, concentration)
    by_location = defaultdict(list)
    for key in sorted(expected):
        by_location[key[0]].append(key)

    totals = {}
    for location, keys in by_location.items():
        binomial_total = math.fsum(binomial[k] for k in keys)
        beta_total = math.fsum(beta[k] for k in keys)
        totals[location] = {
            "weeks": len(keys),
            "reported_tests": sum(int(expected[k][0]) for k in keys),
            "binomial_log_mass": binomial_total,
            "beta_binomial_log_mass": beta_total,
            "beta_binomial_minus_binomial": beta_total - binomial_total,
        }
    return {
        "target": target,
        "screen": screen,
        "weekly_sha256": weekly_pin,
        "concentration": concentration if math.isfinite(concentration) else "inf",
        "binomial_scores_sha256": binomial_sha,
        "beta_binomial_scores_sha256": beta_sha,
        "maximum_absolute_log_mass_error": {"binomial": binomial_error, "beta_binomial": beta_error},
        "pcr_training_scores_by_location": totals,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="directory produced by stage_first_panel.py")
    parser.add_argument("binomial_scores", type=Path, help="weekly scores emitted by the binomial fit")
    parser.add_argument("beta_binomial_scores", type=Path, help="weekly scores emitted by the beta-binomial fit")
    parser.add_argument("--target", choices=FOLDS, required=True)
    parser.add_argument("--screen", choices=SCREEN_NAMES, required=True)
    parser.add_argument("--concentration", type=float, required=True, help="shared concentration or inf")
    args = parser.parse_args()
    try:
        weekly_pin = load_manifest()["unresolved"]["climate"]["weekly_panel_sha256"]
        receipt = verify_paired_pcr_scores(
            args.bundle, args.binomial_scores, args.beta_binomial_scores, target=args.target,
            screen=args.screen, concentration=args.concentration, weekly_pin=weekly_pin,
        )
    except (ValueError, OSError, KeyError, TypeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(receipt, indent=2, sort_keys=True, allow_nan=False))


if __name__ == "__main__":
    main()
