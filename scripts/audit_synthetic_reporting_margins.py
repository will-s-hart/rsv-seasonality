#!/usr/bin/env python3
"""Verify training-score margins on the pinned finite-concentration synthetic grid."""

import argparse
import csv
from collections import defaultdict
from dataclasses import dataclass
from hashlib import sha256
from itertools import product
from math import fsum, log1p
from pathlib import Path
import sys
import tomllib

from profile_synthetic_us_opening_concentration import (
    BINOMIAL_TOLERANCE, DEFAULT_CONCENTRATION_POINTS, concentration_grid,
)
from synthetic_us_opening_grid_inputs import LOCATIONS, OPENING_STATES, TRAIN_WEEKS, read_weeks


SEEDS = ('20261202', '20261203', '20261204', '20261205')
CONTROLS_SHA = 'f7752a066ec8980320a895ce7c1d6bf370424c70ba4ada05b649c3040e297327'
INPUTS_SHA = '3c284f2202b108f37438eb9a7ba7afc3f7676d5e06ede175c53dc7208d97b514'
FITS_SHA = '1cad49ead029acf0be89852a3c8f749e2e052519f3d146a10002b23eff1ffefd'
ROUNDING_RELATIVE_ERROR = 5e-10
CONCENTRATIONS = concentration_grid(DEFAULT_CONCENTRATION_POINTS)
FIXED_CONCENTRATIONS = {'binomial': None, 'fixed_350': 350.0}


@dataclass
class LocationScore:
    recorded: float
    direct: float
    reverse: float
    compensated: float
    rounding_bound: float
    probabilities: tuple
    multiplier: str
    counts: tuple


def check_digest(paths, expected):
    digest = sha256()
    for path in paths:
        with path.open('rb') as source:
            while block := source.read(1024 * 1024):
                digest.update(block)
    if digest.hexdigest() != expected:
        raise ValueError(f'input digest mismatch, expected {expected}, got {digest.hexdigest()}')


def fit_concentration(label):
    return None if label == 'binomial_limit' else float(label)


def grid_key(row):
    return (
        row['location'], row['opening_rule'],
        float(row['temperature_weight']), float(row['joint_weight']),
        float(row['susceptible_fraction']), float(row['prehistory_daily_fraction']), float(row['intercept']),
    )


def read_fit_grid(grid_file, required, weeks):
    values = {}
    with grid_file.open(newline='') as source:
        rows = csv.reader(source)
        header = next(rows)
        dates = tuple(header[8:])
        if any(dates != tuple(week[0] for week in records) for records in weeks.values()):
            raise ValueError(f'{grid_file}: trajectory and observation date columns differ')
        for row in rows:
            key = (row[0], row[3], float(row[1]), float(row[2]), *map(float, row[4:7]))
            if key in required:
                if key in values:
                    raise ValueError(f'{grid_file}: duplicate fitted trajectory {key}')
                values[key] = tuple(row[8:8 + TRAIN_WEEKS])
    if values.keys() != required:
        raise ValueError(f'{grid_file}: missing fitted trajectories')
    return values


def halved_last_place_bound(probability, tests):
    # Exported %.10g probabilities satisfy |delta p| <= p * 5e-10
    # when the bound is expressed relative to the printed value.
    relative = ROUNDING_RELATIVE_ERROR
    change_in_logit = -log1p(-relative) - log1p(-relative * probability / (1 - probability))
    return tests * change_in_logit


def replay_fit(row, probabilities, counts, concentration):
    import numpy as np
    from scipy.special import betaln, gammaln

    positives, tests = np.asarray(counts).T
    base = np.asarray(probabilities, dtype=float)
    odds = float(row['reporting_multiplier']) * base / (1 - base)
    probability = odds / (1 + odds)
    complement = 1 / (1 + odds)
    if concentration is None:
        terms = positives * np.log(probability) + (tests - positives) * np.log(complement)
    else:
        alpha, beta = concentration * probability, concentration * complement
        terms = betaln(alpha + positives, beta + tests - positives) - betaln(alpha, beta)
    common = fsum(gammaln(tests + 1) - gammaln(positives + 1) - gammaln(tests - positives + 1))
    bound = fsum(halved_last_place_bound(p, n) for p, (_, n) in zip(base, counts))
    return LocationScore(
        float(row['training_loglikelihood']) - common,
        float(np.sum(terms)), float(np.sum(terms[::-1])), fsum(terms), bound,
        probabilities, row['reporting_multiplier'], counts,
    )


def high_precision_sum(locations, concentration):
    from mpmath import mp

    terms = []
    c = None if concentration is None else mp.mpf(concentration)
    for score in locations.values():
        multiplier = mp.mpf(score.multiplier)
        for raw, (positives, tests) in zip(score.probabilities, score.counts):
            base = mp.mpf(raw)
            odds = multiplier * base / (1 - base)
            p, q = odds / (1 + odds), 1 / (1 + odds)
            if c is None:
                terms.append(positives * mp.log(p) + (tests - positives) * mp.log(q))
            else:
                a, b = c * p, c * q
                terms.append(mp.loggamma(a + positives) - mp.loggamma(a)
                             + mp.loggamma(b + tests - positives) - mp.loggamma(b)
                             + mp.loggamma(c) - mp.loggamma(c + tests))
    return mp.fsum(terms)


def label_pairs(controls, seed):
    labels = {}
    for index, pair in enumerate(controls['seed_weight_pairs'][seed]):
        key = tuple(float(format(value, '.10g')) for value in pair)
        labels[key] = f'weak {(index - 10) * 0.025:+.3f}' if index < 21 else str(key)
    return labels


def read_scores(sample_path, fit_path, controls, seed):
    with fit_path.open(newline='') as source:
        fits = list(csv.DictReader(source))
    weeks = read_weeks(sample_path / 'weeks.csv')
    counts = {loc: tuple(week[2:] for week in records[:TRAIN_WEEKS]) for loc, records in weeks.items()}
    trajectories = read_fit_grid(sample_path / 'grid.csv', {grid_key(row) for row in fits}, weeks)
    scores = defaultdict(dict)
    marked = defaultdict(set)
    labels = label_pairs(controls, seed)

    for row in fits:
        key = grid_key(row)
        loc, opening, temp, joint, *_ = key
        pair = (temp, joint)
        concentration = fit_concentration(row['concentration'])
        record = scores[opening, pair, concentration]
        if loc in record:
            raise ValueError(f'{fit_path}: duplicate reporting fit {key} at {concentration}')
        record[loc] = replay_fit(row, trajectories[key], counts[loc], concentration)
        if row['concentration_selected'] == 'True':
            marked[opening, pair].add((loc, concentration))

    expected = set(product(OPENING_STATES, labels, CONCENTRATIONS))
    if scores.keys() != expected or any(set(value) != set(LOCATIONS) for value in scores.values()):
        raise ValueError(f'{fit_path}: incomplete candidate, concentration or location coverage')
    return scores, marked, labels


def choose_concentration(profile):
    best = max((key for key in profile if key is not None), key=profile.__getitem__)
    if profile[best] > profile[None] + BINOMIAL_TOLERANCE:
        return best
    return None


def rule_profiles(scores, pairs, opening, field):
    pooled = {}
    selected = {}
    for pair in pairs:
        local = {concentration: locations for (rule, weights, concentration), locations in scores.items()
                 if rule == opening and weights == pair}
        profile = {concentration: fsum(getattr(score, field) for score in locations.values())
                   for concentration, locations in local.items()}
        selected[pair] = choose_concentration(profile)
        pooled[pair] = profile
    return {
        'binomial': {pair: profile[None] for pair, profile in pooled.items()},
        'fixed_350': {pair: profile[350.0] for pair, profile in pooled.items()},
        'fitted': {pair: profile[selected[pair]] for pair, profile in pooled.items()},
    }, selected


def pooled_interval(locations):
    center = fsum(score.compensated for score in locations.values())
    bound = fsum(score.rounding_bound for score in locations.values())
    return center - bound, center + bound


def score_interval(scores, opening, pair, rule):
    concentrations = CONCENTRATIONS if rule == 'fitted' else (FIXED_CONCENTRATIONS[rule],)
    intervals = [pooled_interval(scores[opening, pair, concentration]) for concentration in concentrations]
    # The policy returns either the pooled maximum or the exact binomial
    # score when they differ by at most the existing selection tolerance.
    tolerance = BINOMIAL_TOLERANCE if rule == 'fitted' else 0
    return max(value[0] for value in intervals) - tolerance, max(value[1] for value in intervals)


def concentration_gap(scores, opening, pair, selected):
    intervals = {c: pooled_interval(scores[opening, pair, c]) for c in CONCENTRATIONS}
    winner_lower, _ = intervals[selected]
    if selected is None:
        # The binomial rule still wins if a finite competitor improves its exact
        # score by at most the selection tolerance.
        challenger = max(upper for c, (_, upper) in intervals.items() if c is not None)
        return winner_lower + BINOMIAL_TOLERANCE - challenger
    challenger = max(upper + (BINOMIAL_TOLERANCE if c is None else 0)
                     for c, (_, upper) in intervals.items() if c != selected)
    return winner_lower - challenger


def summarize_seed(sample_path, fit_path, controls, seed, precision):
    from mpmath import mp

    scores, marked, labels = read_scores(sample_path, fit_path, controls, seed)
    for opening in OPENING_STATES:
        profiles, selected = rule_profiles(scores, labels, opening, 'compensated')
        alternatives = [rule_profiles(scores, labels, opening, field)
                        for field in ('recorded', 'direct', 'reverse')]
        for pair in labels:
            if marked[opening, pair] != {(loc, selected[pair]) for loc in LOCATIONS}:
                raise ValueError(f'{seed} {opening} {labels[pair]}: concentration does not reproduce')
        max_local_error = max(abs(score.recorded - score.compensated)
                              for (rule, _, _), locations in scores.items() if rule == opening
                              for score in locations.values())
        if max_local_error > 1e-7:
            raise ValueError(f'{seed} {opening}: local score discrepancy exceeds 1e-7 log units')

        for rule, profile in profiles.items():
            ranks = sorted(profile, key=profile.__getitem__, reverse=True)
            winner, runner = ranks[:2]
            margin = profile[winner] - profile[runner]
            recorded, direct, reverse = [item[0][rule] for item in alternatives]
            reordered = any(sorted(comparison, key=comparison.__getitem__, reverse=True)[:2] != ranks[:2]
                            for comparison in (recorded, direct, reverse))
            lead_c = selected[winner] if rule == 'fitted' else FIXED_CONCENTRATIONS[rule]
            runner_c = selected[runner] if rule == 'fitted' else FIXED_CONCENTRATIONS[rule]
            with mp.workdps(precision):
                high = float(high_precision_sum(scores[opening, winner, lead_c], lead_c)
                             - high_precision_sum(scores[opening, runner, runner_c], runner_c))
            winner_lower, _ = score_interval(scores, opening, winner, rule)
            challenger_upper = max(score_interval(scores, opening, pair, rule)[1]
                                   for pair in ranks[1:])
            gap = concentration_gap(scores, opening, winner, lead_c) if rule == 'fitted' else None
            yield (
                seed, opening, rule, labels[winner], labels[runner],
                'binomial_limit' if lead_c is None else f'{lead_c:.12g}',
                f'{recorded[winner] - recorded[runner]:.12g}', f'{high:.12g}',
                f'{abs(high - margin):.3g}',
                f'{max(abs((s[winner] - s[runner]) - margin) for s in (direct, reverse)):.3g}',
                f'{winner_lower - challenger_upper:.12g}', f'{gap:.12g}' if gap is not None else '',
                str(reordered).lower(),
            )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('samples', type=Path, help='four finite-concentration sample directories and run.toml')
    parser.add_argument('fits', type=Path, help='four finite-concentration fit CSVs')
    parser.add_argument('--precision', type=int, default=50, help='decimal digits for the independent score calculation')
    args = parser.parse_args()
    if args.precision < 30:
        parser.error('precision must be at least 30 decimal digits')
    controls_path = args.samples / 'run.toml'
    paths = {seed: args.fits / f'{seed}.csv' for seed in SEEDS}
    try:
        check_digest([controls_path], CONTROLS_SHA)
        check_digest([args.samples / seed / name for seed in SEEDS for name in ('weeks.csv', 'grid.csv')], INPUTS_SHA)
        check_digest(paths.values(), FITS_SHA)
        with controls_path.open('rb') as source:
            controls = tomllib.load(source)
        rows = [row for seed in SEEDS for row in
                summarize_seed(args.samples / seed, paths[seed], controls, seed, args.precision)]
    except (OSError, ValueError, KeyError) as error:
        parser.exit(1, f'{parser.prog}: {error}\n')
    writer = csv.writer(sys.stdout, lineterminator='\n')
    writer.writerow((
        'seed', 'opening_rule', 'reporting_rule', 'winner', 'runner_up', 'winner_concentration',
        'recorded_margin', 'high_precision_margin', 'score_difference', 'summation_order_difference',
        'rounding_margin_lower_bound', 'concentration_margin_lower_bound', 'leader_order_changed',
    ))
    writer.writerows(rows)


if __name__ == '__main__':
    main()
