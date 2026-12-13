#!/usr/bin/env python3
"""Compare NB2 shape choices on held pilot training years in Japan."""

import argparse
import csv
from dataclasses import dataclass
from datetime import date
import json
from pathlib import Path

import numpy as np
import scipy
from scipy.optimize import minimize_scalar

from audit_pilot_reporting_dispersion import (
    HARMONICS, SHAPES, TRAIN_YEARS, calendar_design, count_models, fit_calendar, predict,
)
from check_analysis_inputs import load_manifest
from export_pilot_fit_observations import fit_observations


LOCATIONS = ("JP-01", "JP-47")
PROFILE_SHAPE = 15.0


@dataclass(frozen=True)
class CalendarFold:
    training_counts: np.ndarray
    training_mean: np.ndarray
    held_counts: np.ndarray
    held_sites: np.ndarray
    held_mean: np.ndarray


def released_japan_weeks(bundle, weekly_pin):
    rows = fit_observations(bundle, "us", "training", screen="baseline", weekly_pin=weekly_pin)
    weeks = {location: [] for location in LOCATIONS}
    for row in rows:
        location = row["location_id"]
        start, end = (date.fromisoformat(row[field]) for field in ("week_start", "week_end"))
        count, sites = int(row["count"]), int(row["denominator"])
        if (
            sites <= 0 or count < 0 or start.weekday() != 0 or (end - start).days != 6
            or start.year < TRAIN_YEARS[0] or end.year > TRAIN_YEARS[-1]
        ):
            raise ValueError(f"{location} {start}: expected a complete training week with site exposure")
        weeks[location].append((start, count, sites))

    for location, series in weeks.items():
        series.sort()
        if len(series) != 207 or len({row[0] for row in series}) != 207:
            raise ValueError(f"{location}: expected 207 distinct native training weeks")
    return weeks


def fit_fold(series, harmonics, held_year):
    starts, counts, sites = zip(*series)
    counts, sites = np.asarray(counts), np.asarray(sites)
    years, design = calendar_design(starts, harmonics)
    fitted = years != held_year
    training_design, training_counts, training_sites = design[fitted], counts[fitted], sites[fitted]
    coefficients = fit_calendar(training_design, training_counts, training_sites, japan=True)
    training_mean = predict(training_design, training_sites, coefficients, japan=True)
    held_mean = predict(design[~fitted], sites[~fitted], coefficients, japan=True)
    return CalendarFold(training_counts, training_mean, counts[~fitted], sites[~fitted], held_mean)


def fit_shapes(folds):
    def training_log_score(shape):
        return sum(
            count_models(fold.training_mean, None, True, shape)[1].logpmf(fold.training_counts).sum()
            for fold in folds
        )

    grid_scores = np.array([training_log_score(shape) for shape in SHAPES])
    if not np.all(np.isfinite(grid_scores)):
        raise ValueError("shape grid has nonfinite training scores")
    grid_shape = float(SHAPES[np.argmax(grid_scores)])
    log_bounds = np.log([SHAPES[0], SHAPES[-1]])
    refined = minimize_scalar(
        lambda log_shape: -training_log_score(np.exp(log_shape)), bounds=log_bounds, method="bounded",
    )
    if not refined.success or not np.isfinite(refined.fun):
        raise ValueError("bounded shape fit failed")
    bounded_score, bounded_shape = max((
        (-refined.fun, np.exp(refined.x)), (grid_scores[0], SHAPES[0]), (grid_scores[-1], SHAPES[-1]),
    ), key=lambda fit: fit[0])
    if bounded_score + 1e-8 < grid_scores.max():
        raise ValueError("bounded shape fit did not reproduce or improve the grid maximum")
    return {"grid": grid_shape, "continuous": float(bounded_shape)}


def summarize_held(model, counts):
    log_scores = model.logpmf(counts)
    lower, upper = model.ppf(0.025), model.ppf(0.975)
    if not np.all(np.isfinite([log_scores, lower, upper])):
        raise ValueError("held week has a nonfinite log mass or interval")
    return {
        "log_score": float(log_scores.sum()),
        "inside_95_interval": int(np.sum((lower <= counts) & (counts <= upper))),
    }


def compare_shapes(weeks):
    results = []
    for harmonics in HARMONICS:
        for held_year in TRAIN_YEARS:
            folds = {location: fit_fold(weeks[location], harmonics, held_year) for location in LOCATIONS}
            pooled_shapes = fit_shapes(tuple(folds.values()))
            for location, fold in folds.items():
                local_shapes = fit_shapes((fold,))
                means, sites, counts = fold.held_mean, fold.held_sites, fold.held_counts
                reference, fixed_nb2 = count_models(means, sites, True, PROFILE_SHAPE)
                estimated = {}
                for method, pooled in pooled_shapes.items():
                    local = local_shapes[method]
                    _, pooled_nb2 = count_models(means, sites, True, pooled)
                    _, local_nb2 = count_models(means, sites, True, local)
                    estimated[method] = {
                        "pooled_shape": pooled,
                        "location_shape": local,
                        "pooled_nb2": summarize_held(pooled_nb2, counts),
                        "location_nb2": summarize_held(local_nb2, counts),
                    }
                results.append({
                    "location": location,
                    "harmonics": harmonics,
                    "held_year": held_year,
                    "fitted_weeks": len(fold.training_counts),
                    "held_weeks": len(counts),
                    "site_weeks": int(sites.sum()),
                    "reported_cases": int(counts.sum()),
                    "poisson": summarize_held(reference, counts),
                    "fixed_nb2": summarize_held(fixed_nb2, counts),
                    "estimated": estimated,
                })
    return results


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="staged four-location panel")
    args = parser.parse_args()
    try:
        weekly_pin = load_manifest()["unresolved"]["climate"]["weekly_panel_sha256"]
        weeks = released_japan_weeks(args.bundle, weekly_pin)
        results = compare_shapes(weeks)
    except (ArithmeticError, OSError, ValueError, KeyError, TypeError, RuntimeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    receipt = {
        "weekly_sha256": weekly_pin,
        "screen": "baseline",
        "train_years": TRAIN_YEARS,
        "shape_grid": SHAPES.tolist(),
        "fixed_shape": PROFILE_SHAPE,
        "numpy": np.__version__,
        "scipy": scipy.__version__,
        "held_scores": results,
    }
    print(json.dumps(receipt, indent=2, sort_keys=True, allow_nan=False))


if __name__ == "__main__":
    main()
