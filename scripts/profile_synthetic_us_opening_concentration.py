#!/usr/bin/env python3
"""Profile shared PCR concentration on the synthetic US opening trajectories."""

import argparse
import csv
import math
from pathlib import Path
from tempfile import NamedTemporaryFile
from typing import NamedTuple

from synthetic_us_opening_grid_inputs import (
    GROUP_FIELDS, STATE_FIELDS, TRAIN_WEEKS, read_grid, read_grid_controls, read_weeks,
)


CONCENTRATION_MIN = 20.0
CONCENTRATION_MAX = 1_000_000.0
DEFAULT_CONCENTRATION_POINTS = 21
BINOMIAL_TOLERANCE = 1e-6


class LocalFit(NamedTuple):
    trajectory_index: int
    log_odds_multiplier: float
    training_loglikelihood: float


def concentration_grid(points):
    if points < 2:
        raise ValueError("the concentration grid needs at least two points")
    ratio = CONCENTRATION_MAX / CONCENTRATION_MIN
    interior = [CONCENTRATION_MIN * ratio ** (i / (points - 1)) for i in range(1, points - 1)]
    return (None, *sorted({CONCENTRATION_MIN, *interior, 350.0, CONCENTRATION_MAX}))


def select_concentration(location_fits):
    """Choose a common concentration by the sum of local training scores."""
    pooled = {
        concentration: math.fsum(fit.training_loglikelihood for fit in locations.values())
        for concentration, locations in location_fits.items()
    }
    best_finite = max((value for value in pooled if value is not None), key=pooled.__getitem__)
    if pooled[best_finite] > pooled[None] + BINOMIAL_TOLERANCE:
        return best_finite
    return None


def load_candidates(directory, controls_path):
    import numpy as np
    from scipy.special import logit

    weeks = read_weeks(directory / "weeks.csv")
    intercepts, pairs = read_grid_controls(controls_path, directory.name)
    candidates = {}
    for (location, temperature, joint, opening), rows in read_grid(directory / "grid.csv", weeks, intercepts, pairs):
        states, probabilities = np.split(np.asarray(rows, dtype=float), [len(STATE_FIELDS)], axis=1)
        if not np.isfinite(states).all() or not ((0 < probabilities) & (probabilities < 1)).all():
            raise ValueError(f"invalid trajectory values for {location}, {temperature}, {joint}, {opening}")
        counts = np.asarray([row[2:] for row in weeks[location]])
        candidates.setdefault((temperature, joint, opening), {})[location] = (states, logit(probabilities), counts)
    if any(locations.keys() != weeks.keys() for locations in candidates.values()):
        raise ValueError("each candidate and opening must contain both locations with matching labels")
    return candidates


def profile_candidate(locations, concentrations):
    from profile_synthetic_us_opening_grid import count_combinations, fit_grid, score

    train_combinations = {
        location: count_combinations(counts[:TRAIN_WEEKS]) for location, (_, _, counts) in locations.items()
    }
    location_fits = {}
    for concentration in concentrations:
        fits = location_fits[concentration] = {}
        for location, (_, dated_odds, counts) in locations.items():
            offsets, training_scores = fit_grid(dated_odds[:, :TRAIN_WEEKS], counts[:TRAIN_WEEKS], concentration)
            best = training_scores.argmax()
            fits[location] = LocalFit(best, offsets[best], training_scores[best] + train_combinations[location])

    selected = select_concentration(location_fits)
    tune_combinations = {
        location: count_combinations(counts[TRAIN_WEEKS:]) for location, (_, _, counts) in locations.items()
    }
    for concentration, fits in location_fits.items():
        for location, fit in fits.items():
            states, dated_odds, counts = locations[location]
            fitted_odds = dated_odds[fit.trajectory_index, TRAIN_WEEKS:]
            tuning = score(fitted_odds, counts[TRAIN_WEEKS:], fit.log_odds_multiplier, concentration)
            yield (
                location, concentration, concentration == selected, *states[fit.trajectory_index],
                math.exp(fit.log_odds_multiplier), fit.training_loglikelihood, tuning + tune_combinations[location],
            )


def profile_directory(directory, controls_path, points):
    concentrations = concentration_grid(points)
    for (temperature, joint, opening), locations in load_candidates(directory, controls_path).items():
        for location, concentration, selected, *values in profile_candidate(locations, concentrations):
            label = "binomial_limit" if concentration is None else concentration
            yield (location, temperature, joint, opening, label, selected, *values)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path, help="one synthetic seed directory from the Julia grid export")
    parser.add_argument("output", type=Path)
    parser.add_argument("--run-controls", type=Path, help="Julia run.toml, defaulting to the seed directory's parent")
    parser.add_argument("--concentration-points", type=int, default=DEFAULT_CONCENTRATION_POINTS,
                        help="number of log-spaced finite values before adding 350 and the binomial limit")
    args = parser.parse_args()
    controls = args.run_controls or args.directory.parent / "run.toml"
    inputs = (args.directory / "grid.csv", args.directory / "weeks.csv", controls)
    if args.output.resolve() in {source.resolve() for source in inputs}:
        parser.error("the result path must differ from the export files and run controls")
    try:
        rows = list(profile_directory(args.directory, controls, args.concentration_points))
    except (OSError, ValueError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    target = NamedTemporaryFile("w", newline="", dir=args.output.parent, delete=False)
    temporary = Path(target.name)
    try:
        with target:
            writer = csv.writer(target, lineterminator="\n")
            writer.writerow((*GROUP_FIELDS, "concentration", "concentration_selected", *STATE_FIELDS,
                             "reporting_multiplier", "training_loglikelihood", "tuning_loglikelihood"))
            writer.writerows(rows)
        temporary.replace(args.output)
    finally:
        temporary.unlink(missing_ok=True)


if __name__ == "__main__":
    main()
