#!/usr/bin/env python3
"""Reconcile Minnesota's early cumulative RSV-NET rates with the weekly count path."""

import argparse
from collections import Counter
import csv
import json
import math
from pathlib import Path

from check_analysis_inputs import verify_sha256
from check_rsvnet_minnesota_rate_denominators import (
    ADULTS, AGE_PARTITIONS, CUMULATIVE, POPULATION_FILES, RATE_SHA256, WEEKLY,
    count_interval, partition_interval, read_populations, read_rates,
)


JULY_YEAR = {"2016-17": 2017, "2017-18": 2018}
VINTAGE, _, POPULATION_FILENAME, POPULATION_SHA256 = POPULATION_FILES[-1]


def recover_weekly_counts(bounds):
    counts = {}

    def visit(age):
        children = AGE_PARTITIONS.get(age)
        lower, upper = bounds[age]
        if children:
            count = sum(visit(child) for child in children)
        elif lower == upper:
            count = lower
        else:
            raise ValueError(f"{age}: expected a unique weekly count in the smallest age groups")
        if not lower <= count <= upper:
            raise ValueError(f"{age}: weekly sum is incompatible with its published rate")
        counts[age] = count
        return count

    visit(ADULTS)
    return counts


def population_interval(count, tenths):
    """Integer populations compatible with the count and displayed rate."""
    scaled_count = 2_000_000 * count
    lower = max(1, -(-scaled_count // (2 * tenths + 1)))
    upper = scaled_count // (2 * tenths - 1) if tenths else math.inf
    return lower, upper


def age_range_json(bounds):
    return {age: [lower, None if upper == math.inf else upper] for age, (lower, upper) in bounds.items()}


def reconcile_season(season, days, rates, population):
    totals = Counter()
    disagreements = []
    weekly_bounds = dict.fromkeys(population, (1, math.inf))
    both_bounds = weekly_bounds.copy()
    for day in days:
        weekly_intervals = {
            age: count_interval(rates[season, day, age, WEEKLY], size) for age, size in population.items()
        }
        weekly = recover_weekly_counts(weekly_intervals)
        totals.update(weekly)
        for age, size in population.items():
            printed_weekly = rates[season, day, age, WEEKLY]
            printed_cumulative = rates[season, day, age, CUMULATIVE]
            cumulative_count = totals[age]
            cumulative_lo, cumulative_hi = count_interval(printed_cumulative, size)
            if not cumulative_lo <= cumulative_count <= cumulative_hi:
                disagreements.append({
                    "week_ending": day.isoformat(), "age_category": age, "july_population": size,
                    "weekly_count_inferred": weekly[age], "cumulative_count_from_weekly": cumulative_count,
                    "published_cumulative_rate_tenths": printed_cumulative,
                    "cumulative_count_interval": [cumulative_lo, cumulative_hi] if cumulative_lo <= cumulative_hi
                    else None,
                })
            low, high = population_interval(weekly[age], printed_weekly)
            old_low, old_high = weekly_bounds[age]
            weekly_bounds[age] = max(old_low, low), min(old_high, high)
            cumulative_low, cumulative_high = population_interval(cumulative_count, printed_cumulative)
            old_low, old_high = both_bounds[age]
            both_bounds[age] = max(old_low, low, cumulative_low), min(old_high, high, cumulative_high)

    adult_lo, adult_hi = partition_interval(both_bounds, ADULTS)
    return {
        "july_population_by_age": population,
        "weeks": len(days),
        "weekly_count_cells": len(days) * len(population),
        "cumulative_cells_agreeing": len(days) * len(population) - len(disagreements),
        "cumulative_rate_disagreements": disagreements,
        "final_inferred_counts_by_age": dict(totals),
        "conditional_weekly_population_intervals": age_range_json(weekly_bounds),
        "conditional_weekly_and_cumulative_population_intervals": age_range_json(both_bounds),
        "conditional_adult_population_with_age_partitions": [adult_lo, None if adult_hi == math.inf else adult_hi]
        if adult_lo <= adult_hi else None,
    }


def audit(rate_path, population_path):
    days, rates = read_rates(rate_path)
    verify_sha256(population_path, POPULATION_SHA256)
    populations = read_populations(population_path, VINTAGE, tuple(JULY_YEAR.values()))
    return {
        "rates_sha256": RATE_SHA256,
        "population_zip_sha256": POPULATION_SHA256,
        "population_vintage": VINTAGE,
        "seasons": {
            season: {"july_year": JULY_YEAR[season],
                     **reconcile_season(season, weeks, rates, populations[JULY_YEAR[season]])}
            for season, weeks in days.items()
        },
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("rates", type=Path, help="pre-2018 Minnesota adult rates CSV pinned by the denominator audit")
    parser.add_argument("population_zip", type=Path, help=f"pinned {POPULATION_FILENAME}")
    args = parser.parse_args()
    try:
        receipt = audit(args.rates, args.population_zip)
    except (OSError, ValueError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(receipt, indent=2, sort_keys=True, allow_nan=False))


if __name__ == "__main__":
    main()
