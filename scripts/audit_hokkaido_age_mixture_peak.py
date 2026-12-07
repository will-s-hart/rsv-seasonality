#!/usr/bin/env python3
"""Find which Hokkaido training weeks can peak when notification age weights vary."""

import argparse
from collections import defaultdict
import csv
from fractions import Fraction
from pathlib import Path
import sys

from check_hokkaido_training_age_mix import compare_training


FIELDS = ("source_year", "peak_week", "minimum_under_two_weight", "maximum_under_two_weight",
          "observed_under_two_weight", "pooled_under_two_weight", "peak_at_observed_weight",
          "peak_at_pooled_weight")


def peak_range(line, lines):
    """Intersect the weight intervals where the selected week's rate is maximal."""
    low, high = Fraction(0), Fraction(1)
    for other in lines:
        level = line[0] - other[0]
        slope = line[1] - other[1]
        if slope > 0:
            low = max(low, -level / slope)
        elif slope < 0:
            high = min(high, -level / slope)
        elif level < 0:
            return None
    return (low, high) if low <= high else None


def audit(regional_dir, final_dir):
    years = defaultdict(list)
    for week, _, _, _, sites, _, infant_a, infant_b, one, older in compare_training(regional_dir, final_dir):
        years[week[:4]].append((week, sites, infant_a + infant_b + one, older))
    totals = {year: (sum(row[2] for row in rows), sum(row[3] for row in rows)) for year, rows in years.items()}
    if any(young <= 0 or old <= 0 for young, old in totals.values()):
        raise ValueError("both notification age groups need positive source-year totals")
    pooled = Fraction(sum(young for young, _ in totals.values()), sum(map(sum, totals.values())))
    for year, rows in sorted(years.items()):
        young_total, older_total = totals[year]
        observed = Fraction(young_total, young_total + older_total)
        lines = []
        for _, sites, young, older in rows:
            if sites <= 0:
                raise ValueError(f"{year}: positive site exposures are required")
            level = Fraction(older, older_total * sites)
            slope = Fraction(young, young_total * sites) - level
            lines.append((level, slope))
        for (week, *_), line in zip(rows, lines, strict=True):
            interval = peak_range(line, lines)
            if interval is not None:
                low, high = interval
                yield year, week, low, high, observed, pooled, low <= observed <= high, low <= pooled <= high


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("regional_dir", type=Path, help="four pinned Hokkaido age CSV files")
    parser.add_argument("final_dir", type=Path, help="pinned final NESID workbooks")
    args = parser.parse_args()
    try:
        rows = list(audit(args.regional_dir, args.final_dir))
    except (OSError, ValueError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
