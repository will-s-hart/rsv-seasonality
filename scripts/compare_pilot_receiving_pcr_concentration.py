#!/usr/bin/env python3
"""Compare common and regional PCR concentrations at saved training predictions."""

import argparse
import csv
import json
import math
from pathlib import Path
import tomllib

import numpy as np
import scipy
from scipy.optimize import minimize_scalar
from scipy.stats import betabinom

from check_analysis_inputs import load_manifest
from check_pilot_profile_score_provenance import LAWS, read_verified
from check_pilot_training_profile_inputs import check_profile_inputs
from compare_pilot_pcr_score_laws import US_LOCATIONS
from verify_pilot_joint_profile_scores import csv_rows, verify_joint_profile_scores
from verify_pilot_opening_score_comparison import matched_settings


def pcr_predictions(directory, fit):
    weekly = read_verified(directory, fit["weekly_file"], fit["weekly_sha256"])
    locations = {location: [] for location in US_LOCATIONS}
    for row in csv_rows(weekly):
        locations[row["location_id"]].append((
            int(row["reported_positives"]), int(row["reported_tests"]), float(row["probability"]),
        ))
    predictions = {location: np.asarray(rows).T for location, rows in locations.items()}
    for location, (counts, _, probabilities) in predictions.items():
        if len(counts) != 208 or not np.all((0 < probabilities) & (probabilities < 1)):
            raise ValueError(f"{fit['weekly_file']}: expected 208 interior probabilities in {location}")
    return predictions


def pcr_score(predictions, concentration):
    counts, tests, probabilities = predictions
    return float(betabinom.logpmf(counts, tests, concentration * probabilities,
                                 concentration * (1 - probabilities)).sum())


def fit_concentration(predictions, bounds):
    """Check the bounded likelihood on a log grid and refine its interior peaks."""
    def objective(log_concentration):
        concentration = math.exp(log_concentration)
        return -math.fsum(pcr_score(series, concentration) for series in predictions)

    grid = np.linspace(math.log(bounds[0]), math.log(bounds[1]), 129)
    losses = np.array([objective(value) for value in grid])
    if not np.isfinite(losses).all():
        raise ValueError("nonfinite concentration grid score")
    candidates = [(float(losses[index]), float(grid[index]), True) for index in (0, len(grid) - 1)]
    for index in range(1, len(grid) - 1):
        if losses[index] > min(losses[index - 1], losses[index + 1]):
            continue
        fit = minimize_scalar(objective, bounds=(grid[index - 1], grid[index + 1]),
                              method="bounded", options={"xatol": 1e-9})
        if not fit.success or fit.fun > losses[index] + 1e-7:
            raise ValueError("concentration likelihood did not refine its bracketed maximum")
        candidates.append((float(fit.fun), float(fit.x), False))
    _, log_concentration, at_boundary = min(candidates)
    return math.exp(log_concentration), at_boundary


def score_point(directory, fit, bounds):
    predictions = pcr_predictions(directory, fit)
    common, common_boundary = fit_concentration(tuple(predictions.values()), bounds)
    regional = {location: fit_concentration((rows,), bounds) for location, rows in predictions.items()}
    japan = {location: score for location, score in fit["scores_by_location"].items()
             if location not in US_LOCATIONS}
    common_scores = {location: pcr_score(rows, common) for location, rows in predictions.items()}
    regional_scores = {location: pcr_score(rows, regional[location][0]) for location, rows in predictions.items()}
    locality_gain = math.fsum(regional_scores[key] - common_scores[key] for key in US_LOCATIONS)
    if locality_gain < -1e-7:
        raise ValueError("regional concentration fits scored below the common fit")
    return {
        "weekly_sha256": fit["weekly_sha256"], "reports_sha256": fit["reports_sha256"],
        "saved_fit_converged": fit["converged"], "saved_fit_gradient_maximum": fit["gradient_maximum"],
        "japan_log_mass_by_location": japan,
        "common": {"concentration": common, "at_boundary": common_boundary,
                   "pcr_log_mass_by_location": common_scores,
                   "joint_log_mass": math.fsum((*common_scores.values(), *japan.values()))},
        "regional": {"concentration_by_location": {key: value[0] for key, value in regional.items()},
                     "boundary_by_location": {key: value[1] for key, value in regional.items()},
                     "pcr_log_mass_by_location": regional_scores,
                     "joint_log_mass": math.fsum((*regional_scores.values(), *japan.values()))},
        "regional_minus_common": locality_gain,
    }


def compare_country_grid(bundle, weather, directory, pin, inventory, bounds):
    inputs = check_profile_inputs(bundle, weather, directory, pin, inventory)
    weekly_pin = inventory["unresolved"]["climate"]["weekly_panel_sha256"]
    receipt = verify_joint_profile_scores(bundle, directory, pin, weekly_pin, paths=("country",), all_points=True)
    pairs = receipt["selected_pairs"]
    equality, = (pair["index"] for pair in pairs if "coordinate=0" in pair["selection_reasons"])
    if len(pairs) != 6:
        raise ValueError("expected six saved country points")
    fits = {}
    for law in LAWS:
        points = {pair["index"]: {"coordinate": pair["fits"][law]["coordinate"],
                                 **score_point(directory, pair["fits"][law], bounds)} for pair in pairs}
        comparisons = {}
        for rule in ("common", "regional"):
            scores = {index: point[rule]["joint_log_mass"] for index, point in points.items()}
            maximum = max(scores.values())
            comparisons[rule] = {"max_indices": [index for index, score in scores.items() if score == maximum],
                                 "best_minus_equality": maximum - scores[equality]}
        fits[law] = {"points": points, **comparisons,
                     "change_in_best_minus_equality": (comparisons["regional"]["best_minus_equality"]
                                                      - comparisons["common"]["best_minus_equality"])}
    return {"inputs": inputs, "profiles_sha256": receipt["profiles_sha256"], "equality_index": equality,
            "predictions_from_saved_fit": fits}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="released four-location staged panel")
    parser.add_argument("weather", type=Path, help="released regional weather file")
    parser.add_argument("wide_run", type=Path, help="archived profile with opening ceiling 0.020")
    parser.add_argument("narrow_run", type=Path, help="archived profile with opening ceiling 0.005")
    parser.add_argument("--wide-run-sha256", required=True, help="published wide run digest")
    parser.add_argument("--narrow-run-sha256", required=True, help="published narrow run digest")
    args = parser.parse_args()
    try:
        sources = {"wide": (args.wide_run, args.wide_run_sha256), "narrow": (args.narrow_run, args.narrow_run_sha256)}
        records = {label: tomllib.loads(read_verified(directory, "run.toml", pin).decode("utf-8"))
                   for label, (directory, pin) in sources.items()}
        matched_settings(records["wide"], records["narrow"], "none", "baseline", 0)
        bounds = records["wide"]["concentration_bounds"]
        if len(bounds) != 2 or not 0 < bounds[0] < bounds[1] < math.inf:
            raise ValueError("expected finite, positive concentration bounds")
        inventory = load_manifest()
        receipt = {"concentration_bounds": bounds, "target": "none", "screen": "baseline", "lag_days": 0,
                   "numpy": np.__version__, "scipy": scipy.__version__,
                   "openings": {label: compare_country_grid(args.bundle, args.weather, directory, pin,
                                                           inventory, bounds)
                                for label, (directory, pin) in sources.items()}}
    except (ArithmeticError, OSError, ValueError, KeyError, TypeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(receipt, indent=2, sort_keys=True, allow_nan=False))


if __name__ == "__main__":
    main()
