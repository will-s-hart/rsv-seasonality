#!/usr/bin/env python3
"""Refit reporting models to the weekly synthetic US readout export."""

import argparse
import csv
import math
from collections import defaultdict
from pathlib import Path
from typing import NamedTuple


CANDIDATE_FIELDS = ("path", "displacement", "temperature_weight", "joint_weight")
ODDS_BOUNDS = (math.log(0.5), math.log(2))
CONCENTRATION_BOUNDS = (math.log(20), math.log(1_000_000))


class Week(NamedTuple):
    positives: int
    tests: int
    probability: float
    log_combinations: float


def read_candidates(path, candidate_fields=CANDIDATE_FIELDS):
    """Require the same observed location-weeks for every candidate."""
    candidates = defaultdict(dict)
    counts = {}
    with path.open(newline="") as source:
        for row in csv.DictReader(source):
            candidate = tuple(row[field] for field in candidate_fields)
            key = (row["location"], row["split"], row["week_start"], row["week_end"])
            positives, tests = int(row["positives"]), int(row["tests"])
            probability = float(row["probability"])
            if not (tests > 0 and 0 <= positives <= tests and 0 < probability < 1):
                raise ValueError(f"invalid synthetic PCR row: {candidate}, {key}")
            observed = (positives, tests)
            if key in candidates[candidate] or counts.setdefault(key, observed) != observed:
                raise ValueError(f"duplicate key or changed counts: {candidate}, {key}")
            log_combinations = (math.lgamma(tests + 1) - math.lgamma(positives + 1)
                                - math.lgamma(tests - positives + 1))
            candidates[candidate][key] = Week(positives, tests, probability, log_combinations)
    if not candidates or any(weeks.keys() != counts.keys() for weeks in candidates.values()):
        raise ValueError("the candidates must have identical, nonempty location-week support")
    return candidates


def score(weeks, log_odds_scale, concentration):
    """Log probability including binomial combinatorial terms."""
    multiplier = math.exp(log_odds_scale)
    log_gamma_concentration = None if concentration is None else math.lgamma(concentration)

    def log_mass(week):
        successes, tests, probability, log_combinations = week
        failures = tests - successes
        scaled = multiplier * probability / (1 - probability + multiplier * probability)
        if concentration is None:
            return log_combinations + successes * math.log(scaled) + failures * math.log1p(-scaled)
        alpha = concentration * scaled
        beta = concentration * (1 - scaled)
        return (log_combinations + (math.lgamma(alpha + successes) - math.lgamma(alpha))
                + (math.lgamma(beta + failures) - math.lgamma(beta))
                + (log_gamma_concentration - math.lgamma(concentration + tests)))

    return math.fsum(map(log_mass, weeks))


def maximize(evaluate, bounds, points):
    """Search a grid and refine the bracket around its best point."""
    lower, upper = bounds
    grid = [lower + (upper - lower) * index / (points - 1) for index in range(points)]
    values = list(map(evaluate, grid))
    best = max(range(points), key=values.__getitem__)
    left, right = grid[max(0, best - 1)], grid[min(points - 1, best + 1)]
    ratio = (math.sqrt(5) - 1) / 2
    x, y = right - ratio * (right - left), left + ratio * (right - left)
    value_x, value_y = evaluate(x), evaluate(y)
    while right - left > 1e-5:
        if value_x < value_y:
            left, x, value_x = x, y, value_y
            y = left + ratio * (right - left)
            value_y = evaluate(y)
        else:
            right, y, value_y = y, x, value_x
            x = right - ratio * (right - left)
            value_x = evaluate(x)
    return max(((grid[best], values[best]), (x, value_x), (y, value_y)), key=lambda pair: pair[1])


def fit_concentration(training, concentration):
    scales = {}
    values = []
    for location, weeks in training.items():
        log_scale, value = maximize(lambda offset: score(weeks, offset, concentration), ODDS_BOUNDS, 7)
        scales[location] = log_scale
        values.append(value)
    return scales, math.fsum(values)


def profile_reporting(weeks):
    locations = sorted({key[0] for key in weeks})
    splits = {name: {location: [] for location in locations} for name in ("train", "tune")}
    for (location, split, _, _), week in sorted(weeks.items()):
        splits[split][location].append(week)
    training, tuning = splits["train"], splits["tune"]
    if not all(training.values()) or not all(tuning.values()):
        raise ValueError("every location must have training and tuning weeks")

    fixed_scales = dict.fromkeys(locations, 0.0)
    fixed_binomial = math.fsum(score(data, 0.0, None) for data in training.values())
    binomial_scales, binomial_score = fit_concentration(training, None)
    fixed_dispersion_scales, fixed_dispersion_score = fit_concentration(training, 350)
    log_concentration, _ = maximize(
        lambda log_value: fit_concentration(training, math.exp(log_value))[1],
        CONCENTRATION_BOUNDS, 17,
    )
    concentration = math.exp(log_concentration)
    fitted_scales, fitted_score = fit_concentration(training, concentration)
    # Compare against the exact binomial limit. Use it for numerical ties with
    # the finite fit, where log-gamma differences lose precision as c grows.
    if fitted_score <= binomial_score + 1e-6:
        concentration, fitted_scales, fitted_score = None, binomial_scales, binomial_score

    for family, concentration, scales, training_score in (
        ("binomial_fixed_odds", None, fixed_scales, fixed_binomial),
        ("binomial_fitted_odds", None, binomial_scales, binomial_score),
        ("beta_binomial_350_fitted_odds", 350, fixed_dispersion_scales, fixed_dispersion_score),
        ("beta_binomial_fitted_dispersion_and_odds", concentration, fitted_scales, fitted_score),
    ):
        tuning_score = math.fsum(score(data, scales[loc], concentration) for loc, data in tuning.items())
        yield (family, concentration if concentration is not None else "binomial_limit",
               training_score, tuning_score, *(math.exp(scales[loc]) for loc in locations))


def write_profile(weekly_csv, output):
    if weekly_csv.resolve() == output.resolve():
        raise ValueError("the output path must differ from the weekly input")
    candidates = read_candidates(weekly_csv)
    locations = sorted({key[0] for key in next(iter(candidates.values()))})
    with output.open("w", newline="") as target:
        writer = csv.writer(target, lineterminator="\n")
        writer.writerow((*CANDIDATE_FIELDS, "reporting_model", "concentration",
                         "training_loglikelihood", "tuning_loglikelihood",
                         *(f"odds_multiplier_{loc}" for loc in locations)))
        for candidate, weeks in candidates.items():
            for row in profile_reporting(weeks):
                writer.writerow((*candidate, *row))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("weekly_csv", type=Path, help="weekly.csv from synthetic_us_readout_profile.jl")
    parser.add_argument("output", type=Path, help="output CSV path")
    args = parser.parse_args()
    write_profile(args.weekly_csv, args.output)
