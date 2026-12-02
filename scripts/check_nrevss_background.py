#!/usr/bin/env python3
"""Replay simple negative-PCR test volume models on the pinned NREVSS panel."""

import argparse
import csv
from datetime import date, timedelta
from pathlib import Path
import sys

import numpy as np

from summarize_nrevss_assays import load_pinned_groups


REGIONS = (1, 2, 5)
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


def predictions(days, negatives, train, *, trend):
    years = days / 365.2425
    phase = 2 * np.pi * years
    columns = [np.ones(len(days)), np.sin(phase), np.cos(phase)]
    if trend:
        columns.append(years)
    design = np.column_stack(columns)
    log_negatives = np.log(negatives[train])
    coefficients, _, rank, _ = np.linalg.lstsq(design[train], log_negatives, rcond=None)
    if rank != len(columns):
        raise ValueError("training data cannot identify the background-testing coefficients")
    fitted = design @ coefficients
    # Reuse the training residuals to adjust the return from log to count scale.
    scale = np.mean(np.exp(log_negatives - fitted[train]))
    return scale * np.exp(fitted)


def summaries(groups, codes):
    for support in SUPPORTS:
        for region in REGIONS:
            years, days, negatives = select_rows(groups["PCR", region], codes, support).T
            train = years <= 2016
            for model, trend in (("annual_harmonic", False), ("annual_harmonic_and_trend", True)):
                expected = predictions(days, negatives, train, trend=trend)
                for year in (2017, 2018, 2019):
                    check = years == year
                    observed = negatives[check]
                    predicted = expected[check]
                    yield (
                        support, region, model, year, int(train.sum()), int(check.sum()),
                        int(observed.sum()), f"{predicted.sum():.3f}",
                        f"{observed.sum() / predicted.sum():.6f}",
                        f"{np.median(np.abs(np.log(observed / predicted))):.6f}",
                    )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("csv", type=Path, help="original nrevss.csv matching the repository SHA-256 pin")
    args = parser.parse_args()
    try:
        groups, codes = load_pinned_groups(args.csv)
        rows = list(summaries(groups, codes))
    except (OSError, ValueError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
