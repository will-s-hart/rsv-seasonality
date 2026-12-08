#!/usr/bin/env python3
"""Fit reporting models to each exported synthetic US opening-state profile."""

import argparse
import csv
import math
from pathlib import Path

from profile_synthetic_pcr_reporting import CANDIDATE_FIELDS, profile_reporting, read_candidates


OPENING_RULES = ("reference_fixed", "reference", "native_fixed", "native_fit")
GROUP_FIELDS = ("seed", "opening_rule", "path", "displacement")


def read_opening_fits(path, groups, locations):
    fits = {}
    with path.open(newline="") as source:
        for row in csv.DictReader(source):
            group = tuple(row[field] for field in GROUP_FIELDS)
            location = row["location"]
            weights = row["temperature_weight"], row["joint_weight"]
            rmse = float(row["tuning_daily_rmse"])
            reporting = float(row["reporting_multiplier"])
            key = group, location
            if key in fits or not all(math.isfinite(value) for value in (*map(float, weights), rmse, reporting)):
                raise ValueError(f"duplicate or invalid opening fit: {key}")
            if rmse < 0 or reporting <= 0:
                raise ValueError(f"invalid response error or reporting multiplier: {key}")
            fits[key] = weights, rmse, reporting
    if fits.keys() != {(group, location) for group in groups for location in locations}:
        raise ValueError("the opening fits and weekly predictions must cover the same groups and locations")
    return fits


def write_opening_profile(weekly_csv, fits_csv, output):
    if output.resolve() in {weekly_csv.resolve(), fits_csv.resolve()}:
        raise ValueError("the output path must differ from both inputs")

    predictions = read_candidates(weekly_csv, GROUP_FIELDS)
    locations = sorted({key[0] for key in next(iter(predictions.values()))})
    candidates = {(seed, path, displacement) for seed, _, path, displacement in predictions}
    if predictions.keys() != {(seed, rule, path, displacement)
                              for seed, path, displacement in candidates for rule in OPENING_RULES}:
        raise ValueError("each candidate must have all four opening profiles")
    fits = read_opening_fits(fits_csv, predictions, locations)
    weights_by_candidate = {}
    for (group, _), (weights, _, _) in fits.items():
        seed, _, path, displacement = group
        if weights_by_candidate.setdefault((seed, path, displacement), weights) != weights:
            raise ValueError(f"candidate weights differ between opening fits: {group}")

    with output.open("w", newline="") as target:
        writer = csv.writer(target, lineterminator="\n")
        writer.writerow(("seed", "opening_rule", *CANDIDATE_FIELDS, "reporting_model", "concentration",
                         "training_loglikelihood", "tuning_loglikelihood", "tuning_daily_response_rmse",
                         *(f"odds_adjustment_{location}" for location in locations),
                         *(f"total_odds_multiplier_{location}" for location in locations)))
        for group, weeks in predictions.items():
            seed, rule, path, displacement = group
            weights = weights_by_candidate[seed, path, displacement]
            _, errors, original_multipliers = zip(*(fits[group, location] for location in locations))
            rmse = math.sqrt(math.fsum(error ** 2 for error in errors) / len(errors))
            for family, concentration, train, tune, *adjustments in profile_reporting(weeks):
                totals = (initial * adjustment for initial, adjustment
                          in zip(original_multipliers, adjustments, strict=True))
                writer.writerow((seed, rule, path, displacement, *weights, family, concentration, train, tune,
                                 rmse, *adjustments, *totals))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("weekly_csv", type=Path, help="weekly-SEED.csv from synthetic_us_opening_profile.jl")
    parser.add_argument("fits_csv", type=Path, help="fits-SEED.csv from the same replay")
    parser.add_argument("output", type=Path, help="output CSV path")
    args = parser.parse_args()
    write_opening_profile(args.weekly_csv, args.fits_csv, args.output)
