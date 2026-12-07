#!/usr/bin/env python3
"""Check negative-PCR forecasts and background proxies on the pinned NREVSS panel."""

import argparse
import csv
from datetime import date, timedelta
from math import log1p
from pathlib import Path
from statistics import median
import sys

import numpy as np

from check_surveillance_sources import nrevss_week_ends, week_dates
from check_weekly_cutoffs import RETROSPECTIVE_CUTOFFS
from summarize_nrevss_assays import MIN_TESTS, load_pinned_groups


REGIONS = (1, 2, 5)
PRIMARY_REGIONS = (1, 5)
OPENING = date(2013, 1, 1)
PERIODS = (
    (OPENING, date(2016, 12, 31)),
    (date(2017, 1, 1), date(2017, 12, 31)),
    (date(2018, 1, 1), date(2019, 12, 31)),
)
SUPPORTS = ("source_year", "complete_interval", "complete_interval_unflagged")
FIELDS = (
    "support", "hhs_region", "model", "evaluation_year", "training_weeks", "evaluation_weeks",
    "observed_negatives", "predicted_negatives", "observed_to_predicted", "median_absolute_log_ratio",
)
LEVEL_DAMPING = {"latest_level": 0.0, "damped_recent_drift": 0.5, "recent_drift": 1.0}
PROXY_FIELDS = (
    "support", "hhs_region", "min_tests", "training_weeks", "zero_negative_weeks",
    "median_log_odds_decrease", "maximum_log_odds_decrease", "maximum_week_end",
    "finite_weeks_at_least_0_1",
)


def select_rows(observations, codes, support):
    rows = []
    for end, (positive, tested, flag) in sorted(observations.items()):
        year = 2000 + int(codes[end][:2])
        start = end - timedelta(days=6)
        if support != "source_year" and not any(a <= start and end <= b for a, b in PERIODS):
            continue
        if support == "complete_interval_unflagged" and flag:
            continue
        negative = tested - positive
        if negative <= 0:
            raise ValueError(f"{end}: log-volume models require strictly positive reported negatives")
        rows.append((year, (end - timedelta(days=3) - OPENING).days, negative))
    return np.array(rows)


def fit_log_counts(design, negatives, train):
    log_negatives = np.log(negatives[train])
    coefficients, _, rank, _ = np.linalg.lstsq(design[train], log_negatives, rcond=None)
    if rank != design.shape[1]:
        raise ValueError("training data cannot identify the background-testing coefficients")
    # Reuse training residuals to adjust the return from log to count scale.
    scale = np.mean(np.exp(log_negatives - design[train] @ coefficients))
    return coefficients, scale


def annual_harmonic(days):
    years = days / 365.2425
    phase = 2 * np.pi * years
    return np.column_stack((np.sin(phase), np.cos(phase)))


def predictions(days, negatives, train, *, trend):
    columns = [np.ones(len(days)), annual_harmonic(days)]
    if trend:
        columns.append(days / 365.2425)
    design = np.column_stack(columns)
    coefficients, scale = fit_log_counts(design, negatives, train)
    return scale * np.exp(design @ coefficients)


def latest_level_predictions(years, days, negatives, train):
    year_ids = years.astype(int)
    train_years = np.unique(year_ids[train])
    harmonic = annual_harmonic(days)
    design = np.column_stack((harmonic, year_ids[:, None] == train_years))
    coefficients, scale = fit_log_counts(design, negatives, train)
    seasonal_forecast = harmonic @ coefficients[:harmonic.shape[1]]
    latest_level = coefficients[-1]
    last_change = latest_level - coefficients[-2]
    horizons = year_ids[~train] - train_years[-1]

    for model, damping in LEVEL_DAMPING.items():
        retained_drift = np.cumsum(damping ** np.arange(1, horizons.max() + 1))
        future_log = seasonal_forecast[~train] + latest_level + last_change * retained_drift[horizons - 1]
        expected = scale * np.exp(design @ coefficients)
        expected[~train] = scale * np.exp(future_log)
        yield model, expected


def forecast_summary(support, region, model, year, train, observed, expected):
    return (
        support, region, model, year, int(train.sum()), len(observed),
        int(observed.sum()), f"{expected.sum():.3f}",
        f"{observed.sum() / expected.sum():.6f}",
        f"{np.median(np.abs(np.log(observed / expected))):.6f}",
    )


def summaries(groups, codes):
    for support in SUPPORTS:
        for region in REGIONS:
            years, days, negatives = select_rows(groups["PCR", region], codes, support).T
            train = years <= 2016
            for model, trend in (("annual_harmonic", False), ("annual_harmonic_and_trend", True)):
                expected = predictions(days, negatives, train, trend=trend)
                for year in (2017, 2018, 2019):
                    check = years == year
                    yield forecast_summary(support, region, model, year, train,
                                           negatives[check], expected[check])


def first_panel_level_summaries(groups, codes):
    for support in SUPPORTS:
        forecasts = []
        tuning_errors = {model: [] for model in LEVEL_DAMPING}
        for region in PRIMARY_REGIONS:
            years, days, negatives = select_rows(groups["PCR", region], codes, support).T
            train, tune = years <= 2016, years == 2017
            candidates = dict(latest_level_predictions(years, days, negatives, train))
            for model, expected in candidates.items():
                tuning_errors[model].append(np.median(np.abs(np.log(negatives[tune] / expected[tune]))))
            benchmarks = {
                "annual_harmonic": predictions(days, negatives, train, trend=False),
                "annual_harmonic_and_trend": predictions(days, negatives, train, trend=True),
            }
            forecasts.append((region, years, negatives, train, benchmarks | candidates))

        # Choose one damping value using the mean of the two regional tuning scores.
        selected = min(tuning_errors, key=lambda model: np.mean(tuning_errors[model]))
        for region, years, negatives, train, models in forecasts:
            for model, expected in models.items():
                for year in (2017, 2018, 2019):
                    check = years == year
                    summary = forecast_summary(support, region, model, year, train,
                                               negatives[check], expected[check])
                    yield (*summary, int(model == selected))


def proxy_summary(observations, dates):
    decreases = {}
    for end in sorted(dates):
        positives, tests, _ = observations[end]
        negatives = tests - positives
        if negatives:
            decreases[end] = log1p(positives / negatives)

    zero_negative_weeks = len(dates) - len(decreases)
    if not decreases:
        return len(dates), zero_negative_weeks, "", "", "", 0
    maximum_end = max(decreases, key=decreases.get)
    return (
        len(dates), zero_negative_weeks, f"{median(decreases.values()):.9f}",
        f"{decreases[maximum_end]:.9f}", maximum_end.isoformat(),
        sum(value >= 0.1 for value in decreases.values()),
    )


def total_as_background_summaries(path):
    first, last = RETROSPECTIVE_CUTOFFS[:2]
    training = [end for end in nrevss_week_ends() if first <= week_dates(end)[0] and end <= last]
    groups, _ = load_pinned_groups(path, week_ends=training)
    pcr = {region: groups["PCR", region] for region in PRIMARY_REGIONS}
    for minimum in MIN_TESTS:
        retained = {
            region: {end for end in training if pcr[region][end][1] >= minimum}
            for region in PRIMARY_REGIONS
        }
        common = set.intersection(*retained.values())
        for region in PRIMARY_REGIONS:
            yield ("individual", region, minimum, *proxy_summary(pcr[region], retained[region]))
            yield ("matched", region, minimum, *proxy_summary(pcr[region], common))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("csv", type=Path, help="original nrevss.csv matching the repository SHA-256 pin")
    modes = parser.add_mutually_exclusive_group()
    modes.add_argument("--first-panel-levels", action="store_true",
                       help="compare recent annual levels for HHS Regions 1 and 5")
    modes.add_argument("--total-as-background", action="store_true",
                       help="compare PCR totals and negatives as backgrounds on complete training weeks")
    args = parser.parse_args()
    try:
        if args.total_as_background:
            fields = PROXY_FIELDS
            rows = list(total_as_background_summaries(args.csv))
        else:
            groups, codes = load_pinned_groups(args.csv)
            if args.first_panel_levels:
                fields = (*FIELDS, "selected_on_2017")
                rows = list(first_panel_level_summaries(groups, codes))
            else:
                fields = FIELDS
                rows = list(summaries(groups, codes))
    except (OSError, ValueError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(fields)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
