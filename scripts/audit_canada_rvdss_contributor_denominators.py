#!/usr/bin/env python3
"""Attribute matched Canadian RSV test denominators to the selected reporting labels."""

import argparse
from collections import Counter, defaultdict
import csv
from pathlib import Path
import sys

from audit_canada_rvdss_paired_denominators import weekly_rows
from compare_canada_rvdss_training_winters import PROVINCES, cohort_contributor_observations


FIELDS = (
    "strict_period", "province", "contributor", "common_fixed_cohort_weeks",
    "provincial_tests", "fixed_cohort_tests", "contributor_tests",
)


def contributor_summary(early_cohorts, crosswalk):
    common = [row for row in weekly_rows(early_cohorts, crosswalk) if row["common_fixed_cohort_week"]]
    contributors = cohort_contributor_observations(early_cohorts, crosswalk, {row["week_end"] for row in common})
    by_period = defaultdict(list)
    for row in common:
        by_period[row["strict_period"], row["province"]].append(row)

    for period in ("train", "tune", "holdout"):
        for province in PROVINCES:
            weeks = by_period[period, province]
            if not weeks:
                raise ValueError(f"{province} {period}: no common eligible weeks")
            tests = Counter()
            for row in weeks:
                day = row["week_end"]
                week_tests = {label: pair[1] for label, pair in contributors[province, day].items()}
                if sum(week_tests.values()) != row["fixed_cohort_tests"]:
                    raise ValueError(f"{province} on {day}: contributor tests do not sum to fixed-cohort tests")
                tests.update(week_tests)
            aggregate = sum(row["aggregate_tests"] for row in weeks)
            fixed_cohort = tests.total()
            for label, total in sorted(tests.items()):
                yield period, province, label, len(weeks), aggregate, fixed_cohort, total


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("early_cohorts", type=Path, help="pinned earlier contributor receipt")
    parser.add_argument("crosswalk", type=Path, help="pinned later PHAC/API pair export")
    args = parser.parse_args()
    try:
        rows = list(contributor_summary(args.early_cohorts, args.crosswalk))
    except (OSError, ValueError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
