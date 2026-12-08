#!/usr/bin/env python3
"""Refit synthetic US opening and reporting parameters on a common trajectory grid."""

import argparse
from collections import defaultdict
import csv
import math
from pathlib import Path

import numpy as np
from scipy.special import betaln, expit, gammaln, logit


GROUP_FIELDS = ("location", "temperature_weight", "joint_weight", "opening_rule")
STATE_FIELDS = ("susceptible_fraction", "prehistory_daily_fraction", "intercept", "tuning_daily_rmse")
FAMILIES = (("binomial", None), ("beta_binomial_350", 350))
ODDS_GRID = np.linspace(math.log(0.1), math.log(20.0), 17)
TRAIN_WEEKS, TUNE_WEEKS = 208, 52


def read_weeks(path):
    groups = defaultdict(list)
    with path.open(newline="") as source:
        for row in csv.DictReader(source):
            positives, tests = int(row["positives"]), int(row["tests"])
            if not tests > 0 or not 0 <= positives <= tests:
                raise ValueError(f"invalid synthetic observation on {row['week_start']}")
            groups[row["location"]].append((row["week_start"], row["split"], positives, tests))
    if len(groups) != 2:
        raise ValueError("expected the two synthetic US locations")
    for location, rows in groups.items():
        dates, splits, _, _ = zip(*rows)
        if list(dates) != sorted(set(dates)) or splits != ("train",) * TRAIN_WEEKS + ("tune",) * TUNE_WEEKS:
            raise ValueError(f"expected 208 training and 52 tuning weeks in order for {location}")
    return groups


def read_grid(path, weeks):
    groups = defaultdict(list)
    with path.open(newline="") as source:
        reader = csv.reader(source)
        labels = GROUP_FIELDS + STATE_FIELDS
        header = tuple(next(reader, ()))
        dates = header[len(labels):]
        if header[:len(labels)] != labels:
            raise ValueError("unexpected trajectory metadata columns")
        if any(tuple(row[0] for row in rows) != dates for rows in weeks.values()):
            raise ValueError("trajectory columns must match the training and tuning week dates")
        metadata_count = len(GROUP_FIELDS)
        for row in reader:
            groups[tuple(row[:metadata_count])].append(row[metadata_count:])
    if len(groups) != 12 or {key[0] for key in groups} != weeks.keys():
        raise ValueError("expected 12 location, candidate and opening groups")
    for group, rows in groups.items():
        result = np.array(rows, dtype=float)
        states, probabilities = np.split(result, [len(STATE_FIELDS)], axis=1)
        if (probabilities.shape[1] != len(dates) or not np.isfinite(states).all()
                or not ((0 < probabilities) & (probabilities < 1)).all()):
            raise ValueError(f"invalid trajectory values for {group}")
        yield group, states, logit(probabilities)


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


def profile_directory(directory):
    weeks = read_weeks(directory / "weeks.csv")
    for group, states, dated_odds in read_grid(directory / "grid.csv", weeks):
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
    args = parser.parse_args()
    if args.output.resolve() in {(args.directory / source).resolve() for source in ("grid.csv", "weeks.csv")}:
        parser.error("the result path must differ from both inputs")
    rows = list(profile_directory(args.directory))
    with args.output.open("w", newline="") as target:
        writer = csv.writer(target, lineterminator="\n")
        writer.writerow((*GROUP_FIELDS, "observation_family", *STATE_FIELDS, "reporting_multiplier",
                         "training_loglikelihood", "tuning_loglikelihood"))
        writer.writerows(rows)


if __name__ == "__main__":
    main()
