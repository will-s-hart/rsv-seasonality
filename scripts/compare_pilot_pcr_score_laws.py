#!/usr/bin/env python3
"""Separate the PCR law and saved-prediction changes in pilot training scores."""

import argparse
import csv
import json
import math
from pathlib import Path
import tomllib

from check_analysis_inputs import load_manifest
from check_pilot_profile_score_provenance import LAWS, read_verified
from check_pilot_training_profile_inputs import check_profile_inputs
from verify_pilot_joint_profile_scores import csv_rows, verify_joint_profile_scores
from verify_pilot_opening_score_comparison import CEILINGS, matched_settings
from verify_pilot_pcr_profile_scores import log_mass


BINOMIAL, BETA_BINOMIAL = LAWS
US_LOCATIONS = ("hhs1", "hhs5")


def off_diagonal_scores(directory, fit, concentration):
    weekly = read_verified(directory, fit["weekly_file"], fit["weekly_sha256"])
    masses = {location: [] for location in US_LOCATIONS}
    for row in csv_rows(weekly):
        mass = log_mass(
            int(row["reported_tests"]), int(row["reported_positives"]), float(row["probability"]),
            concentration,
        )
        if not math.isfinite(mass):
            raise ValueError(f"{fit['weekly_file']}: nonfinite cross-law score")
        masses[row["location_id"]].append(mass)
    return {location: math.fsum(values) for location, values in masses.items()}


def score_matrix(directory, fits, concentration):
    binomial, beta = (fits[law] for law in LAWS)
    binomial_diagonal = binomial["scores_by_location"]
    beta_diagonal = beta["scores_by_location"]
    binomial_cross = off_diagonal_scores(directory, binomial, concentration)
    beta_cross = off_diagonal_scores(directory, beta, math.inf)

    # The PCR law leaves the Japan NB2 score unchanged for a given saved fit.
    return {
        location: {
            BINOMIAL: {
                BINOMIAL: binomial_score,
                BETA_BINOMIAL: binomial_cross.get(location, binomial_score),
            },
            BETA_BINOMIAL: {
                BINOMIAL: beta_cross.get(location, beta_diagonal[location]),
                BETA_BINOMIAL: beta_diagonal[location],
            },
        }
        for location, binomial_score in binomial_diagonal.items()
    }


def score_change(scores):
    """Decompose the diagonal change along each route across the score matrix."""
    base = scores[BINOMIAL][BINOMIAL]
    law_first = scores[BINOMIAL][BETA_BINOMIAL]
    predictions_first = scores[BETA_BINOMIAL][BINOMIAL]
    final = scores[BETA_BINOMIAL][BETA_BINOMIAL]
    orders = {
        "law_first": {"law": law_first - base, "predictions": final - law_first},
        "predictions_first": {"law": final - predictions_first, "predictions": predictions_first - base},
    }
    average = {
        term: math.fsum(order[term] for order in orders.values()) / 2
        for term in ("law", "predictions")
    }
    return {**orders, "average": average, "beta_binomial_minus_binomial": final - base}


def compare_country_grid(bundle, weather, directory, pin, inventory):
    inputs = check_profile_inputs(bundle, weather, directory, pin, inventory)
    weekly_pin = inventory["unresolved"]["climate"]["weekly_panel_sha256"]
    receipt = verify_joint_profile_scores(
        bundle, directory, pin, weekly_pin, paths=("country",), all_points=True,
    )
    pairs = receipt["selected_pairs"]
    equality, = (pair["index"] for pair in pairs if "coordinate=0" in pair["selection_reasons"])
    points = {}
    for pair in pairs:
        fits = pair["fits"]
        concentration = float(fits[BETA_BINOMIAL]["concentration"])
        if not math.isfinite(concentration):
            raise ValueError(f"country index {pair['index']}: expected finite beta-binomial concentration")
        points[pair["index"]] = {
            "coordinate": fits[BINOMIAL]["coordinate"],
            "beta_binomial_concentration": concentration,
            "selection_reasons": pair["selection_reasons"],
            "fit_diagnostics": {
                law: {key: fit[key] for key in ("converged", "gradient_maximum")}
                for law, fit in fits.items()
            },
            "scores_by_location_prediction_fit_and_law": score_matrix(directory, fits, concentration),
        }

    reference = points[equality]["scores_by_location_prediction_fit_and_law"]
    for point in points.values():
        matrices = point["scores_by_location_prediction_fit_and_law"]
        point["change_from_equality_by_location"] = {
            location: score_change({
                predictions: {
                    law: scores[predictions][law] - reference[location][predictions][law]
                    for law in LAWS
                }
                for predictions in LAWS
            })
            for location, scores in matrices.items()
        }

    return {
        "inputs": inputs, "profiles_sha256": receipt["profiles_sha256"], "equality_index": equality,
        "points": points,
    }


def compare_openings(bundle, weather, wide, narrow, wide_pin, narrow_pin):
    sources = {"wide": (wide, wide_pin), "narrow": (narrow, narrow_pin)}
    records = {
        label: tomllib.loads(read_verified(directory, "run.toml", pin).decode("utf-8"))
        for label, (directory, pin) in sources.items()
    }
    common = matched_settings(records["wide"], records["narrow"], "none", "baseline", 0)
    inventory = load_manifest()
    return {
        "target": "none", "screen": "baseline", "lag_days": 0, "matched_settings": common,
        "openings": {
            label: {
                "history_max": CEILINGS[label],
                **compare_country_grid(bundle, weather, directory, pin, inventory),
            }
            for label, (directory, pin) in sources.items()
        },
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="staged four-location panel")
    parser.add_argument("weather", type=Path, help="released regional weather_daily.csv")
    parser.add_argument("wide_run", type=Path, help="profile directory for opening ceiling 0.020")
    parser.add_argument("narrow_run", type=Path, help="profile directory for opening ceiling 0.005")
    parser.add_argument("--wide-run-sha256", required=True, help="independently published wide run digest")
    parser.add_argument("--narrow-run-sha256", required=True, help="independently published narrow run digest")
    args = parser.parse_args()
    try:
        receipt = compare_openings(
            args.bundle, args.weather, args.wide_run, args.narrow_run, args.wide_run_sha256, args.narrow_run_sha256,
        )
    except (ArithmeticError, OSError, ValueError, KeyError, TypeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(receipt, indent=2, sort_keys=True, allow_nan=False))


if __name__ == "__main__":
    main()
