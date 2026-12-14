#!/usr/bin/env python3
"""Recompute one scorer's predictive log masses on released evaluation observations."""

import argparse
from collections import Counter
import csv
from decimal import Decimal, InvalidOperation
from hashlib import sha256
from io import StringIO
import json
import math
from pathlib import Path
import re
import tomllib

from audit_pilot_observation_eligibility import SCREEN_NAMES
from check_analysis_inputs import load_manifest
from export_pilot_evaluation_observations import evaluation_observations_csv
from export_pilot_fit_observations import FOLDS
from verify_pilot_evaluation_score_totals import ROLES, read_score_member
from verify_pilot_fixed_prediction import read_pinned
from verify_pilot_japan_profile_scores import SITE_DENOMINATOR
from verify_pilot_pcr_profile_scores import (
    ABSOLUTE_TOLERANCE, RELATIVE_TOLERANCE, log_mass, log_rising_correction,
)
from verify_pilot_training_keys import CSV_FIELDS, INTERVAL_FIELDS


INPUT_FIELDS = (*CSV_FIELDS, "family", "expected_reports", "nb2_shape", "probability", "concentration")


def nb2_score(count, mean, shape):
    """Compute NB2 with mass ratios that remain usable at large finite shape."""
    if mean == 0:
        return 0.0 if count == 0 else -math.inf

    ratio = min(mean, shape) / max(mean, shape)
    correction = math.log1p(ratio)
    if mean <= shape:
        zero_mass = -mean if ratio == 0 else -mean * (correction / ratio)
    else:
        zero_mass = -shape * (math.log(mean) - math.log(shape) + correction)
    if count == 0:
        return zero_mass

    first_step = math.log(min(mean, shape)) - correction
    if shape >= 1:
        return math.fsum((
            zero_mass, count * first_step, -math.lgamma(count + 1),
            log_rising_correction(math.log(shape), count),
        ))

    log_failure = -correction
    if mean < shape:
        log_failure += math.log(mean) - math.log(shape)
    rest = math.fsum(log_failure + math.log1p((shape - 1) / i) for i in range(2, count + 1))
    return math.fsum((zero_mass, first_step, rest))


def finite_parameter(text, name, where, *, allow_zero=False, probability=False):
    try:
        exact = Decimal(text)
    except InvalidOperation as error:
        raise ValueError(f"{where}: invalid {name}") from error
    if not exact.is_finite() or exact < 0 or (exact == 0 and not allow_zero):
        raise ValueError(f"{where}: invalid {name}")
    value = float(exact)
    if not math.isfinite(value) or (exact != 0 and value == 0):
        raise ValueError(f"{where}: {name} exceeds the supported float range")
    if probability and (exact > 1 or (exact < 1 and value == 1)):
        raise ValueError(f"{where}: {name} is outside [0, 1] or rounds to its boundary")
    return value


def distribution_parameters(kind, values, where):
    """Decode one distribution using the same numeric support as score replay."""
    family, mean, shape, probability, concentration = values
    if kind == SITE_DENOMINATOR and family == "nb2" and not (probability or concentration):
        mean = finite_parameter(mean, "expected_reports", where, allow_zero=True)
        shape = finite_parameter(shape, "nb2_shape", where)
        return family, mean, shape

    if kind == "reported_tests" and not (mean or shape):
        if (family == "binomial" and not concentration) or family == "beta_binomial":
            probability = finite_parameter(probability, "probability", where, allow_zero=True, probability=True)
            concentration = (
                finite_parameter(concentration, "concentration", where)
                if family == "beta_binomial" else math.inf
            )
            return family, probability, concentration

    raise ValueError(f"{where}: family or parameter columns incompatible with {kind}")


def read_distribution_member(path, pin, kinds):
    """Yield exactly one supported distribution per expected native interval."""
    rows = csv.reader(StringIO(read_pinned(path, pin), newline=""), strict=True)
    if tuple(next(rows, ())) != INPUT_FIELDS:
        raise ValueError(f"{path.name}: expected columns {','.join(INPUT_FIELDS)}")

    seen = set()
    for row in rows:
        where = f"{path.name}:{rows.line_num}"
        if len(row) != len(INPUT_FIELDS):
            raise ValueError(f"{where}: expected one complete score input row")
        key, values = tuple(row[:len(CSV_FIELDS)]), row[len(CSV_FIELDS):]
        if key not in kinds:
            raise ValueError(f"{where}: unexpected evaluation interval")
        if key in seen:
            raise ValueError(f"{where}: duplicate evaluation interval")
        seen.add(key)
        yield key, distribution_parameters(kinds[key], values, where), where

    if missing := kinds.keys() - seen:
        raise ValueError(f"{path.name}: {len(missing)} missing evaluation intervals")


def observation_score(observation, parameters):
    family, value, dispersion = parameters
    count = int(observation["count"])
    if family == "nb2":
        return nb2_score(count, value, dispersion)
    return log_mass(int(observation["denominator"]), count, value, dispersion)


def read_verified_log_masses(released, run_file, parameter_file, score_file, run_pin, target, screen, inventory,
                             *, fixed_distributions=None):
    """Verify score members against a released observation CSV already checked by the caller."""
    run = tomllib.loads(read_pinned(run_file, run_pin))
    if run.get("role") not in ROLES or not re.fullmatch(r"[0-9a-f]{40}", run.get("commit", "")):
        raise ValueError(f"{run_file.name}: expected a scorer role and a full Git commit")

    expected = {
        "target": target,
        "screen": screen,
        "weekly_sha256": inventory["unresolved"]["climate"]["weekly_panel_sha256"],
        "evaluation_exposure_sha256": inventory["pilot_release_receipts"]["sha256"]["evaluation_exposure"],
        "evaluation_observations_sha256": sha256(released.encode("utf-8")).hexdigest(),
    }
    for field, value in expected.items():
        if run.get(field) != value:
            raise ValueError(f"{run_file.name}: {field} disagrees with the requested release")

    observations = {
        (target, *(row[field] for field in INTERVAL_FIELDS)): row
        for row in csv.DictReader(StringIO(released, newline=""), strict=True)
    }
    scores = read_score_member(score_file, run["evaluation_scores_sha256"], observations.keys())
    kinds = {key: row["denominator_kind"] for key, row in observations.items()}
    by_location = {}
    for key, values, where in read_distribution_member(parameter_file, run["evaluation_score_inputs_sha256"], kinds):
        if fixed_distributions is not None and fixed_distributions.get(key) != values:
            raise ValueError(f"{where}: scoring distribution disagrees with the pinned prediction for {' '.join(key)}")
        recomputed = observation_score(observations[key], values)
        if not math.isclose(scores[key], recomputed, abs_tol=ABSOLUTE_TOLERANCE, rel_tol=RELATIVE_TOLERANCE):
            raise ValueError(f"{where}: emitted log mass disagrees with the recomputed value")
        impossible = recomputed == -math.inf
        error = 0.0 if impossible else abs(scores[key] - recomputed)
        record = by_location.setdefault(
            key[1], {"weeks": 0, "families": Counter(), "impossible_weeks": 0, "maximum_absolute_error": 0.0},
        )
        record["weeks"] += 1
        record["families"][values[0]] += 1
        record["impossible_weeks"] += int(impossible)
        record["maximum_absolute_error"] = max(record["maximum_absolute_error"], error)

    receipt = {
        **expected,
        "role": run["role"],
        "commit": run["commit"],
        "run_sha256": run_pin,
        "evaluation_score_inputs_sha256": run["evaluation_score_inputs_sha256"],
        "evaluation_scores_sha256": run["evaluation_scores_sha256"],
        "evaluation_weeks": len(observations),
        "by_location": by_location,
    }
    return receipt, scores


def verify_log_masses(bundle, exposure, run_file, parameter_file, score_file, run_pin, target, screen, inventory):
    released = evaluation_observations_csv(bundle, exposure, target, screen, inventory).decode("utf-8")
    receipt, _ = read_verified_log_masses(
        released, run_file, parameter_file, score_file, run_pin, target, screen, inventory,
    )
    return receipt


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="released staged weekly panel")
    parser.add_argument("exposure", type=Path, help="pinned common evaluation exposure receipt")
    parser.add_argument("run", type=Path, help="scorer's TOML record")
    parser.add_argument("inputs", type=Path, help="weekly distribution inputs emitted by the scorer")
    parser.add_argument("scores", type=Path, help="weekly log masses emitted by the scorer")
    parser.add_argument("--run-sha256", required=True, help="independently published scorer record digest")
    parser.add_argument("--target", choices=FOLDS, required=True)
    parser.add_argument("--screen", choices=SCREEN_NAMES, required=True)
    args = parser.parse_args()
    try:
        receipt = verify_log_masses(
            args.bundle, args.exposure, args.run, args.inputs, args.scores,
            args.run_sha256, args.target, args.screen, load_manifest(),
        )
    except (ArithmeticError, OSError, ValueError, KeyError, TypeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(receipt, indent=2, sort_keys=True, allow_nan=False))


if __name__ == "__main__":
    main()
