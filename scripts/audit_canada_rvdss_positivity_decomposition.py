#!/usr/bin/env python3
"""Decompose matched Canadian reported positivity changes by contributor label."""

import argparse
from collections import defaultdict
import csv
from fractions import Fraction
from itertools import combinations
from pathlib import Path
import sys

from audit_canada_rvdss_paired_denominators import weekly_rows
from audit_canada_rvdss_week_support import read_aggregate_pairs
from compare_canada_rvdss_training_winters import PROVINCES, cohort_contributor_observations


PERIODS = ("train", "tune", "holdout")
REMAINDER = ("provincial_remainder", "")
TOTAL = ("provincial_total", "")
FIELDS = (
    "from_period", "to_period", "province", "group", "reporting_label",
    "from_common_weeks", "to_common_weeks", "from_positives", "from_tests", "to_positives", "to_tests",
    "test_share_effect", "within_group_positivity_effect", "pooled_positivity_contribution_change",
)


def weekly_groups(provincial, selected):
    remainder_positive = provincial[0] - sum(positives for positives, _ in selected.values())
    remainder_tests = provincial[1] - sum(tests for _, tests in selected.values())
    if not 0 <= remainder_positive <= remainder_tests:
        raise ValueError("selected labels exceed the provincial positive or negative count")
    return {
        **{("reporting_label", label): counts for label, counts in selected.items()},
        REMAINDER: (remainder_positive, remainder_tests),
        TOTAL: provincial,
    }


def pool_groups(weeks):
    groups = weeks[0].keys()
    if any(week.keys() != groups for week in weeks):
        raise ValueError("matched weeks do not use the same contributor labels")
    return {
        group: (sum(week[group][0] for week in weeks), sum(week[group][1] for week in weeks))
        for group in groups
    }


def decompose(from_counts, to_counts):
    if from_counts.keys() != to_counts.keys():
        raise ValueError("periods do not use the same contributor labels")
    from_tests = from_counts[TOTAL][1]
    to_tests = to_counts[TOTAL][1]
    terms = {}
    for group in sorted(from_counts.keys() - {TOTAL}):
        from_positive, from_group_tests = from_counts[group]
        to_positive, to_group_tests = to_counts[group]
        if min(from_group_tests, to_group_tests) <= 0:
            raise ValueError(f"{group}: need tests in both periods for a symmetric decomposition")
        from_share = Fraction(from_group_tests, from_tests)
        to_share = Fraction(to_group_tests, to_tests)
        from_rate = Fraction(from_positive, from_group_tests)
        to_rate = Fraction(to_positive, to_group_tests)
        share_effect = (to_share - from_share) * (from_rate + to_rate) / 2
        rate_effect = (to_rate - from_rate) * (from_share + to_share) / 2
        contribution_change = to_share * to_rate - from_share * from_rate
        terms[group] = share_effect, rate_effect, contribution_change

    share, rate, contributions = map(sum, zip(*terms.values(), strict=True))
    observed = Fraction(*to_counts[TOTAL]) - Fraction(*from_counts[TOTAL])
    if share + rate != observed or contributions != observed:
        raise ValueError("label and remainder terms do not recover the pooled provincial change")
    terms[TOTAL] = share, rate, observed
    return terms


def decomposition_rows(early_cohorts, crosswalk):
    matched = [row for row in weekly_rows(early_cohorts, crosswalk) if row["common_fixed_cohort_week"]]
    labels = cohort_contributor_observations(early_cohorts, crosswalk, {row["week_end"] for row in matched})
    _, _, provinces = read_aggregate_pairs()
    by_period = defaultdict(list)
    for row in matched:
        day, province = row["week_end"], row["province"]
        try:
            groups = weekly_groups(provinces[day, province], labels[province, day])
        except ValueError as error:
            raise ValueError(f"{province} on {day}: {error}") from error
        by_period[province, row["strict_period"]].append(groups)
    pooled = {key: pool_groups(weeks) for key, weeks in by_period.items()}

    for from_period, to_period in combinations(PERIODS, 2):
        for province in PROVINCES:
            from_key, to_key = (province, from_period), (province, to_period)
            from_counts, to_counts = pooled[from_key], pooled[to_key]
            for (group, label), effects in decompose(from_counts, to_counts).items():
                yield (
                    from_period, to_period, province, group, label,
                    len(by_period[from_key]), len(by_period[to_key]),
                    *from_counts[group, label], *to_counts[group, label], *effects,
                )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("early_cohorts", type=Path, help="pinned earlier contributor receipt")
    parser.add_argument("crosswalk", type=Path, help="pinned later PHAC/API pair export")
    args = parser.parse_args()
    try:
        rows = list(decomposition_rows(args.early_cohorts, args.crosswalk))
    except (OSError, ValueError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
