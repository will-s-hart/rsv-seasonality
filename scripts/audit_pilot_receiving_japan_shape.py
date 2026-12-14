#!/usr/bin/env python3
"""Fit Japan NB2 shapes at fixed, pinned training predictions."""

import argparse
import csv
from io import StringIO
import json
import math
from pathlib import Path
import tomllib

import numpy as np
from scipy.optimize import brentq
from scipy.special import digamma
from scipy.stats import nbinom

from audit_pilot_reporting_dispersion import SHAPES
from check_analysis_inputs import load_manifest
from check_pilot_profile_score_provenance import LAWS, read_verified
from check_pilot_training_profile_inputs import check_profile_inputs
from export_pilot_japan_site_offsets import LOCATIONS
from verify_pilot_joint_profile_scores import verify_joint_profile_scores


def weekly_inputs(content):
    by_location = {location: [] for location in LOCATIONS}
    for row in csv.DictReader(StringIO(content.decode("utf-8"), newline=""), strict=True):
        location = row["location_id"]
        if location in by_location:
            by_location[location].append((int(row["count"]), float(row["expected_reports"])))
    return {location: np.asarray(values).T for location, values in by_location.items()}


def score(values, shape):
    counts, means = values
    return float(nbinom.logpmf(counts, shape, shape / (shape + means)).sum())


def fit_shape(values):
    counts, means = values

    def gradient(log_shape):
        shape = math.exp(log_shape)
        return float(np.sum(
            digamma(counts + shape) - digamma(shape) - np.log1p(means / shape)
            + (means - counts) / (shape + means),
        ))

    bounds = tuple(map(float, (SHAPES[0], SHAPES[-1])))
    low, high = map(math.log, bounds)
    candidates = list(bounds)
    if gradient(low) > 0 > gradient(high):
        candidates.append(math.exp(brentq(gradient, low, high)))
    fitted = max(candidates, key=lambda shape: score(values, shape))
    if score(values, fitted) + 1e-8 < max(score(values, shape) for shape in SHAPES):
        raise ValueError("shape estimate failed to match or improve the training likelihood grid")
    return fitted


def compare_at_predictions(content, fixed_shape, fit):
    by_location = weekly_inputs(content)
    shared_shape = fit_shape(np.concatenate(tuple(by_location.values()), axis=1))
    local_shapes = {location: fit_shape(weeks) for location, weeks in by_location.items()}
    scores = {}
    for location, weeks in by_location.items():
        scores[location] = {
            "fixed": score(weeks, fixed_shape),
            "shared": score(weeks, shared_shape),
            "location_specific": score(weeks, local_shapes[location]),
        }
    totals = {
        case: math.fsum([fit["exact_loglikelihood"], *(
            values[case] - values["fixed"] for values in scores.values()
        )])
        for case in ("fixed", "shared", "location_specific")
    }
    return {"shared_shape": shared_shape, "location_shapes": local_shapes,
            "japan_log_scores": scores, "joint_log_scores": totals}


def compare_profile(bundle, weather, directory, run_pin, inventory):
    run = tomllib.loads(read_verified(directory, "run.toml", run_pin).decode("utf-8"))
    if run["screen"] != "baseline" or run["japan_site_adjustment"] != "none":
        raise ValueError("run.toml: expected baseline training with the original constant site exposure")
    inputs = check_profile_inputs(bundle, weather, directory, run_pin, inventory)
    weekly_pin = inventory["unresolved"]["climate"]["weekly_panel_sha256"]
    verified = verify_joint_profile_scores(bundle, directory, run_pin, weekly_pin,
                                           paths=("country",), all_points=True)
    results = {law: [] for law in LAWS}
    for pair in verified["selected_pairs"]:
        index = pair["index"]
        for law, fit in pair["fits"].items():
            name = f"country-{index}-{law}-reports.csv"
            content = read_verified(directory, name, fit["reports_sha256"])
            results[law].append({
                "index": index,
                **{field: fit[field] for field in ("coordinate", "converged", "gradient_maximum", "reports_sha256")},
                **compare_at_predictions(content, run["japan_nb2_shape"], fit),
            })

    penalties = {}
    for law, fits in results.items():
        equality, = (fit for fit in fits if fit["coordinate"] == 0)
        penalties[law] = {}
        for case, score_at_equality in equality["joint_log_scores"].items():
            best = max(fits, key=lambda fit: fit["joint_log_scores"][case])
            penalties[law][case] = {
                "best_index": best["index"], "equality_index": equality["index"],
                "best_minus_equality": best["joint_log_scores"][case] - score_at_equality,
            }
    return {"inputs": inputs, "profiles_sha256": verified["profiles_sha256"],
            "history_max": run["history_max"], "fixed_japan_nb2_shape": run["japan_nb2_shape"],
            "shape_bounds": [float(SHAPES[0]), float(SHAPES[-1])], "fits": results, "penalties": penalties}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="staged four-location panel")
    parser.add_argument("weather", type=Path, help="pinned regional daily weather CSV")
    parser.add_argument("profile", type=Path, help="receiving directory with the saved training predictions")
    parser.add_argument("--run-sha256", required=True, help="published SHA-256 of the receiving run record")
    args = parser.parse_args()
    try:
        receipt = compare_profile(args.bundle, args.weather, args.profile, args.run_sha256, load_manifest())
    except (ArithmeticError, CSVError, KeyError, OSError, TypeError, ValueError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(receipt, indent=2, sort_keys=True, allow_nan=False))


if __name__ == "__main__":
    main()
