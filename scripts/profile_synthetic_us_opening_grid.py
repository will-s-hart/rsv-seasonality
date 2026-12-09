#!/usr/bin/env python3
"""Refit synthetic US opening and reporting parameters on a common trajectory grid."""

import argparse
import csv
import math
from pathlib import Path

import numpy as np
from scipy.special import betaln, expit, gammaln, logit

from synthetic_us_opening_grid_inputs import (
    GROUP_FIELDS, STATE_FIELDS, TRAIN_WEEKS, read_grid, read_grid_controls, read_weeks,
)


FAMILIES = (("binomial", None), ("beta_binomial_350", 350))
ODDS_GRID = np.linspace(math.log(0.1), math.log(20.0), 17)


def score(log_odds, counts, log_multiplier, concentration):
    positives, tests = counts.T
    z = log_odds + np.asarray(log_multiplier)[..., None]
    if concentration is None:
        log_mass = -positives * np.logaddexp(0, -z) - (tests - positives) * np.logaddexp(0, z)
    else:
        alpha, beta = concentration * expit(z), concentration * expit(-z)
        log_mass = betaln(alpha + positives, beta + tests - positives) - betaln(alpha, beta)
    return np.sum(log_mass, axis=-1)


def fit_grid(dated_odds, counts, concentration):
    """Find a reporting multiplier for each opening and intercept grid point."""
    coarse_scores = np.array([score(dated_odds, counts, offset, concentration) for offset in ODDS_GRID])
    choice = coarse_scores.argmax(axis=0)
    left = ODDS_GRID[np.maximum(choice - 1, 0)]
    right = ODDS_GRID[np.minimum(choice + 1, len(ODDS_GRID) - 1)]
    section = (math.sqrt(5) - 1) / 2
    for _ in range(24):
        lower = right - section * (right - left)
        upper = left + section * (right - left)
        move_right = score(dated_odds, counts, lower, concentration) < score(dated_odds, counts, upper, concentration)
        left, right = np.where(move_right, lower, left), np.where(move_right, right, upper)
    offsets = (left + right) / 2
    refined_scores = score(dated_odds, counts, offsets, concentration)
    original_scores = coarse_scores[choice, np.arange(len(choice))]
    improved = refined_scores > original_scores
    return np.where(improved, offsets, ODDS_GRID[choice]), np.where(improved, refined_scores, original_scores)


def count_combinations(counts):
    positives, tests = counts.T
    return (gammaln(tests + 1) - gammaln(positives + 1) - gammaln(tests - positives + 1)).sum()


def profile_directory(directory, controls_path=None):
    weeks = read_weeks(directory / "weeks.csv")
    intercepts, pairs = read_grid_controls(controls_path or directory.parent / "run.toml", directory.name)
    for group, rows in read_grid(directory / "grid.csv", weeks, intercepts, pairs):
        states, probabilities = np.split(np.array(rows, dtype=float), [len(STATE_FIELDS)], axis=1)
        if not np.isfinite(states).all() or not ((0 < probabilities) & (probabilities < 1)).all():
            raise ValueError(f"invalid trajectory values for {group}")
        dated_odds = logit(probabilities)
        counts = np.array([row[2:] for row in weeks[group[0]]])
        training, tuning = counts[:TRAIN_WEEKS], counts[TRAIN_WEEKS:]
        for family, concentration in FAMILIES:
            offsets, scores = fit_grid(dated_odds[:, :TRAIN_WEEKS], training, concentration)
            best = scores.argmax()
            tune = score(dated_odds[best, TRAIN_WEEKS:], tuning, offsets[best], concentration)
            yield (*group, family, *states[best], math.exp(offsets[best]),
                   scores[best] + count_combinations(training), tune + count_combinations(tuning))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path, help="one synthetic seed directory from the Julia grid export")
    parser.add_argument("output", type=Path)
    parser.add_argument("--run-controls", type=Path, help="Julia run.toml, defaulting to the seed directory's parent")
    args = parser.parse_args()
    controls = args.run_controls or args.directory.parent / "run.toml"
    inputs = (args.directory / "grid.csv", args.directory / "weeks.csv", controls)
    if args.output.resolve() in {source.resolve() for source in inputs}:
        parser.error("the result path must differ from the export files and run controls")
    try:
        rows = list(profile_directory(args.directory, controls))
    except (OSError, ValueError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    with args.output.open("w", newline="") as target:
        writer = csv.writer(target, lineterminator="\n")
        writer.writerow((*GROUP_FIELDS, "observation_family", *STATE_FIELDS, "reporting_multiplier",
                         "training_loglikelihood", "tuning_loglikelihood"))
        writer.writerows(rows)


if __name__ == "__main__":
    main()
