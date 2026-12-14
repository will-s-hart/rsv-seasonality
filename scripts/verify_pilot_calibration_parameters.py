#!/usr/bin/env python3
"""Verify a target calibration and its application to fixed evaluation predictions."""

import argparse
import csv
from decimal import Decimal, localcontext
from io import StringIO
import json
import math
from pathlib import Path
import tomllib

from audit_pilot_observation_eligibility import SCREEN_NAMES
from check_analysis_inputs import load_manifest
from export_pilot_target_exposure import TARGETS
from verify_pilot_calibration_delivery import verify_calibration_delivery
from verify_pilot_evaluation_log_masses import INPUT_FIELDS, finite_parameter
from verify_pilot_fixed_prediction import read_pinned
from verify_pilot_training_keys import CSV_FIELDS, INTERVAL_FIELDS


LOG_SCALE_TOLERANCE = Decimal("1e-9")
PARAMETER_TOLERANCE = Decimal("1e-12")


def read_parameters(path, pin, expected):
    table = csv.reader(StringIO(read_pinned(path, pin), newline=""), strict=True)
    if tuple(next(table, ())) != INPUT_FIELDS:
        raise ValueError(f"{path.name}: expected the weekly distribution input columns")
    parameters = {}
    for row in table:
        where = f"{path.name}:{table.line_num}"
        if len(row) != len(INPUT_FIELDS):
            raise ValueError(f"{where}: expected one complete distribution row")
        key = tuple(row[:len(CSV_FIELDS)])
        if key not in expected or key in parameters:
            raise ValueError(f"{where}: unexpected or duplicate native interval")
        family, mean, shape, probability, concentration = row[len(CSV_FIELDS):]
        if expected[key] == "paediatric_sentinel_sites" and family == "nb2" and not (probability or concentration):
            mean = finite_parameter(mean, "expected_reports", where, allow_zero=True)
            shape = finite_parameter(shape, "nb2_shape", where)
            parameters[key] = (family, Decimal.from_float(mean), Decimal.from_float(shape))
        elif expected[key] == "reported_tests" and family == "binomial" and not (mean or shape or concentration):
            probability = finite_parameter(probability, "probability", where, allow_zero=True, probability=True)
            parameters[key] = (family, Decimal.from_float(probability), None)
        else:
            raise ValueError(f"{where}: expected NB2 for sentinel counts or binomial for reported tests")
    if missing := expected.keys() - parameters.keys():
        raise ValueError(f"{path.name}: missing {len(missing)} native intervals")
    return parameters


def calibration_score(scale, weeks):
    score = Decimal(0)
    for count, denominator, (family, value, shape) in weeks:
        scaled = scale * value
        if family == "nb2":
            score += shape * (count - scaled) / (shape + scaled)
        else:
            negative = 1 - value
            score += (count * negative - (denominator - count) * scaled) / (negative + scaled)
    return score


def verify_reported_fit(location, settings, weeks):
    if any(value == 0 or (family == "binomial" and value == 1) for _, _, (family, value, _) in weeks):
        raise ValueError(f"{location}: calibration needs positive means or interior probabilities")
    recorded = finite_parameter(str(settings["multiplier"]), "multiplier", location)
    scale = Decimal.from_float(recorded)
    lower, upper = (Decimal(str(value)) for value in settings["log_bounds"])
    if not (lower.is_finite() and upper.is_finite() and lower < scale.ln() < upper):
        raise ValueError(f"{location}: expected the reported multiplier inside finite, increasing log bounds")
    if math.exp(float(lower)) == 0 or not math.isfinite(math.exp(float(upper))):
        raise ValueError(f"{location}: log bounds exceed the supported working range")
    if not calibration_score(lower.exp(), weeks) > 0 > calibration_score(upper.exp(), weeks):
        raise ValueError(f"{location}: the score root lies outside the open log bounds")

    while upper - lower > LOG_SCALE_TOLERANCE / 100:
        middle = (lower + upper) / 2
        if calibration_score(middle.exp(), weeks) > 0:
            lower = middle
        else:
            upper = middle
    if abs(scale.ln() - (lower + upper) / 2) > LOG_SCALE_TOLERANCE:
        raise ValueError(f"{location}: reported multiplier disagrees with the recomputed score root")
    return scale


def verify_adjustment(key, fixed, adjusted, scale):
    family, value, shape = fixed
    _, reported, reported_shape = adjusted
    scaled = scale * value
    where = " ".join(key)
    if value == 0 or (family == "binomial" and value == 1):
        matches = value == reported and shape == reported_shape
    elif family == "nb2":
        finite_parameter(str(scaled), "recomputed expected reports", where)
        matches = shape == reported_shape and abs(reported / scaled - 1) <= PARAMETER_TOLERANCE
    else:
        expected = scaled / (1 - value + scaled)
        expected_float = finite_parameter(str(expected), "recomputed probability", where, probability=True)
        tolerance = PARAMETER_TOLERANCE * min(expected, 1 - expected)
        # The producer can round to an adjacent binary64 value.
        representable_neighbors = (math.nextafter(expected_float, 0.0), expected_float,
                                   math.nextafter(expected_float, 1.0))
        matches = 0 < reported < 1 and (
            abs(reported - expected) <= tolerance or float(reported) in representable_neighbors
        )
    if not matches:
        raise ValueError(f"{where}: the calibrated parameters disagree with the fixed prediction and multiplier")


def native_key(target, row):
    return (target, *(row[field] for field in INTERVAL_FIELDS))


def verify_calibration_parameters(bundle, target, screen, prediction, exposure, producer, observations,
                                  calibration, calibrated_parameters, pins, inventory):
    receipt = verify_calibration_delivery(
        bundle, target, screen, prediction, exposure, producer, observations, calibration, pins, inventory,
    )
    run = tomllib.loads(read_pinned(calibration, pins["calibration"]))
    exposure_text = read_pinned(exposure, receipt["prediction"]["prediction_exposure_sha256"])
    periods = {"train": {}, "holdout": {}}
    for row in csv.DictReader(StringIO(exposure_text, newline=""), strict=True):
        if row["strict_period"] in periods:
            periods[row["strict_period"]][native_key(target, row)] = row["denominator_kind"]
    fixed = read_parameters(prediction, receipt["prediction"]["prediction_sha256"],
                            periods["train"] | periods["holdout"])
    adjusted_pin = run["calibrated_parameters_sha256"]
    adjusted = read_parameters(calibrated_parameters, adjusted_pin, periods["holdout"])

    weeks = {location: [] for location in TARGETS[target]}
    observation_text = read_pinned(observations, receipt["calibration"]["observations_sha256"])
    for row in csv.DictReader(StringIO(observation_text, newline=""), strict=True):
        key = native_key(target, row)
        weeks[key[1]].append((int(row["count"]), int(row["denominator"]), fixed[key]))
    if set(run["multipliers"]) != weeks.keys():
        raise ValueError("calibration record: expected exactly one multiplier and bracket per target location")

    with localcontext() as working:
        working.prec = 60
        scales = {location: verify_reported_fit(location, run["multipliers"][location], rows)
                  for location, rows in weeks.items()}
        by_location = {location: 0 for location in scales}
        for key, parameters in adjusted.items():
            verify_adjustment(key, fixed[key], parameters, scales[key[1]])
            by_location[key[1]] += 1
    return {**receipt, "verified_multipliers": run["multipliers"],
            "calibrated_parameters_sha256": adjusted_pin, "evaluation_weeks_by_location": by_location}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="staged panel for the calibration receipt verifier")
    parser.add_argument("--target", choices=TARGETS, required=True)
    parser.add_argument("--screen", choices=SCREEN_NAMES, required=True, help="held training calibration screen")
    parser.add_argument("--prediction", type=Path, required=True, help="fixed weekly distributions for training and evaluation")
    parser.add_argument("--prediction-exposure", type=Path, required=True)
    parser.add_argument("--producer-run", type=Path, required=True)
    parser.add_argument("--producer-run-sha256", required=True)
    parser.add_argument("--calibration-observations", type=Path, required=True)
    parser.add_argument("--calibration-run", type=Path, required=True)
    parser.add_argument("--calibration-run-sha256", required=True)
    parser.add_argument("--calibrated-parameters", type=Path, required=True, help="adjusted distributions for all complete evaluation weeks")
    args = parser.parse_args()
    try:
        receipt = verify_calibration_parameters(
            args.bundle, args.target, args.screen, args.prediction, args.prediction_exposure, args.producer_run,
            args.calibration_observations, args.calibration_run, args.calibrated_parameters,
            {"producer": args.producer_run_sha256, "calibration": args.calibration_run_sha256}, load_manifest(),
        )
        output = json.dumps(receipt, indent=2, sort_keys=True, allow_nan=False)
    except (ArithmeticError, OSError, ValueError, KeyError, TypeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(output)


if __name__ == "__main__":
    main()
