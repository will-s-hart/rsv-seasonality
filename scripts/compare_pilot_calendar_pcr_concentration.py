#!/usr/bin/env python3
"""Compare pooled and regional PCR dispersion on held pilot training years."""

import argparse
import csv
from datetime import date, timedelta
import json
from pathlib import Path

import numpy as np
import scipy

from audit_pilot_reporting_dispersion import (
    HARMONICS, SHAPES, TRAIN_YEARS, calendar_design, count_models, fit_calendar, predict,
)
from check_analysis_inputs import load_manifest
from export_pilot_fit_observations import fit_observations


LOCATIONS = ("hhs1", "hhs5")


def released_pcr_weeks(bundle, weekly_pin):
    # This export selector retains both US regions and withholds the two Japan series.
    rows = fit_observations(bundle, "japan", "training", screen="baseline", weekly_pin=weekly_pin)
    weeks = {location: [] for location in LOCATIONS}
    for row in rows:
        location = row["location_id"]
        first, last = (date.fromisoformat(row[field]) for field in ("week_start", "week_end"))
        positives, tests = int(row["count"]), int(row["denominator"])
        if (
            row["denominator_kind"] != "reported_tests" or not 0 <= positives <= tests or tests == 0
            or (last - first).days != 6 or first.year < TRAIN_YEARS[0] or last.year > TRAIN_YEARS[-1]
        ):
            raise ValueError(f"{location} {first}: expected a complete training week with valid PCR counts")
        weeks[location].append((first, positives, tests))

    for location, series in weeks.items():
        series.sort()
        if len(series) != 208 or len({row[0] for row in series}) != 208:
            raise ValueError(f"{location}: expected 208 distinct native training weeks")
    return weeks


def july_june_year(start):
    return start.year - (start.month < 7)


def complete_july_june_weeks(weeks):
    selected = {}
    for location, series in weeks.items():
        retained = []
        for row in series:
            start = row[0]
            year = july_june_year(start)
            end = start + timedelta(days=6)
            if TRAIN_YEARS[0] <= year < TRAIN_YEARS[-1] and end < date(year + 1, 7, 1):
                retained.append(row)
        selected[location] = retained
    return selected


def fit_fold(series, harmonics, held_year, *, july_june=False):
    starts, counts, tests = zip(*series)
    counts, tests = np.asarray(counts), np.asarray(tests)
    years, design = calendar_design(starts, harmonics)
    if july_june:
        years = np.array([july_june_year(start) for start in starts])
    held = years == held_year
    fitted_design, fitted_counts, fitted_tests = design[~held], counts[~held], tests[~held]
    coefficients = fit_calendar(fitted_design, fitted_counts, fitted_tests, japan=False)
    fitted_probability = predict(fitted_design, fitted_tests, coefficients, japan=False)
    grid_scores = np.array([
        count_models(fitted_probability, fitted_tests, False, shape)[1].logpmf(fitted_counts).sum()
        for shape in SHAPES
    ])
    if not np.all(np.isfinite(grid_scores)):
        raise ValueError("concentration grid has nonfinite training scores")
    held_probability = predict(design[held], tests[held], coefficients, japan=False)
    return grid_scores, held_probability, counts[held], tests[held]


def summarize_held(model, counts):
    scores = model.logpmf(counts)
    low, high = model.ppf(0.025), model.ppf(0.975)
    if not np.all(np.isfinite([scores, low, high])):
        raise ValueError("held week has a nonfinite log mass or interval")
    return {
        "log_score": float(scores.sum()),
        "inside_95_interval": int(np.sum((low <= counts) & (counts <= high))),
    }


def compare_concentrations(weeks, *, july_june=False):
    held_years = TRAIN_YEARS
    if july_june:
        weeks = complete_july_june_weeks(weeks)
        held_years = TRAIN_YEARS[:-1]
    results = []
    for harmonics in HARMONICS:
        for held_year in held_years:
            folds = {
                location: fit_fold(weeks[location], harmonics, held_year, july_june=july_june)
                for location in LOCATIONS
            }
            pooled_index = int(np.argmax(np.sum([fold[0] for fold in folds.values()], axis=0)))
            pooled = SHAPES[pooled_index]
            for location, (training_grid, probabilities, counts, tests) in folds.items():
                regional_index = int(np.argmax(training_grid))
                regional = SHAPES[regional_index]
                binomial, pooled_beta = count_models(probabilities, tests, False, pooled)
                _, regional_beta = count_models(probabilities, tests, False, regional)
                results.append({
                    "location": location,
                    "harmonics": harmonics,
                    "held_year": held_year,
                    "fitted_weeks": len(weeks[location]) - len(counts),
                    "held_weeks": len(counts),
                    "reported_tests": int(tests.sum()),
                    "reported_positives": int(counts.sum()),
                    "pooled_concentration": float(pooled),
                    "pooled_at_grid_boundary": pooled_index in (0, len(SHAPES) - 1),
                    "regional_concentration": float(regional),
                    "regional_at_grid_boundary": regional_index in (0, len(SHAPES) - 1),
                    "binomial": summarize_held(binomial, counts),
                    "pooled_beta_binomial": summarize_held(pooled_beta, counts),
                    "regional_beta_binomial": summarize_held(regional_beta, counts),
                })
    return results


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="staged four-location panel")
    parser.add_argument("--july-june", action="store_true",
                        help="hold each complete July–June season in turn; held_year is the starting year")
    args = parser.parse_args()
    try:
        weekly_pin = load_manifest()["unresolved"]["climate"]["weekly_panel_sha256"]
        weeks = released_pcr_weeks(args.bundle, weekly_pin)
        results = compare_concentrations(weeks, july_june=args.july_june)
    except (ArithmeticError, OSError, ValueError, KeyError, TypeError, RuntimeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    receipt = {
        "weekly_sha256": weekly_pin,
        "screen": "baseline",
        "train_years": TRAIN_YEARS,
        "concentration_grid": SHAPES.tolist(),
        "numpy": np.__version__,
        "scipy": scipy.__version__,
        "held_scores": results,
    }
    if args.july_june:
        receipt["partition"] = "complete_july_june_seasons"
    print(json.dumps(receipt, indent=2, sort_keys=True, allow_nan=False))


if __name__ == "__main__":
    main()
