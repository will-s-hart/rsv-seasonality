#!/usr/bin/env python3
"""Reconcile Canadian RSV denominator support on complete native weeks."""

import argparse
import csv
from datetime import timedelta
from pathlib import Path
import sys

from audit_canada_rvdss_week_support import WEEKS, read_aggregate_pairs
from check_weekly_cutoffs import RETROSPECTIVE_CUTOFFS, compare_interval, define_periods
from compare_canada_rvdss_training_winters import COHORTS, cohort_observations


WEEKLY_FIELDS = (
    "week_start", "week_end", "strict_period", "province", "aggregate_archive",
    "aggregate_status", "aggregate_tests", "fixed_cohort_status", "fixed_cohort_tests",
    "common_provincial_week", "common_fixed_cohort_week",
)
SUMMARY_FIELDS = (
    "strict_period", "province", "complete_calendar_weeks", "eligible_provincial_weeks",
    "eligible_fixed_cohort_weeks", "common_provincial_weeks", "common_fixed_cohort_weeks",
    "eligible_provincial_tests", "eligible_fixed_cohort_tests",
    "provincial_tests_on_common_provincial_weeks", "provincial_tests_on_common_fixed_cohort_weeks",
    "fixed_cohort_tests_on_common_fixed_cohort_weeks",
)


def weekly_rows(early_cohorts, crosswalk):
    archives, support, pairs = read_aggregate_pairs()
    periods, ends = define_periods(*RETROSPECTIVE_CUTOFFS)
    starts = {day: day - timedelta(days=6) for day in WEEKS}
    roles = {
        day: compare_interval(day.year, start, day, periods, RETROSPECTIVE_CUTOFFS[0], ends)["strict_period"]
        for day, start in starts.items()
    }
    assigned = {day for day, role in roles.items() if role is not None}
    cohorts = cohort_observations(early_cohorts, crosswalk, assigned)
    for province, stream in COHORTS.items():
        for day, (cohort_positives, cohort_tests) in cohorts[stream].items():
            if support.get((day, province)) != "eligible":
                raise ValueError(f"{province} on {day}: fixed cohort lacks an eligible provincial pair")
            positives, tests = pairs[day, province]
            if not 0 <= positives - cohort_positives <= tests - cohort_tests:
                raise ValueError(f"{province} on {day}: fixed cohort exceeds provincial positive or negative counts")

    for day, role in roles.items():
        common_provincial = role is not None and all(
            support.get((day, province)) == "eligible" for province in COHORTS
        )
        common_fixed = common_provincial and all(day in cohorts[stream] for stream in COHORTS.values())
        for province, stream in COHORTS.items():
            archive = archives.get(day, "missing_report")
            cohort = cohorts[stream].get(day)
            if role is None:
                cohort_status = "unassigned_interval"
            elif cohort is not None:
                cohort_status = "eligible"
            elif archive == "missing_report":
                cohort_status = "missing_report"
            else:
                cohort_status = "incomplete_cohort"
            yield dict(zip(WEEKLY_FIELDS, (
                starts[day], day, role or "unassigned", province, archive,
                support.get((day, province), "missing_report"), pairs.get((day, province), (None, None))[1],
                cohort_status, None if cohort is None else cohort[1], common_provincial, common_fixed,
            )))


def summary_rows(rows):
    for period in ("train", "tune", "holdout"):
        for province in COHORTS:
            dates = [row for row in rows if row["strict_period"] == period and row["province"] == province]
            provincial = [row for row in dates if row["aggregate_status"] == "eligible"]
            cohorts = [row for row in dates if row["fixed_cohort_status"] == "eligible"]
            common_provincial = [row for row in dates if row["common_provincial_week"]]
            common_fixed = [row for row in dates if row["common_fixed_cohort_week"]]
            yield dict(zip(SUMMARY_FIELDS, (
                period, province, len(dates), len(provincial), len(cohorts),
                len(common_provincial), len(common_fixed),
                sum(row["aggregate_tests"] for row in provincial),
                sum(row["fixed_cohort_tests"] for row in cohorts),
                sum(row["aggregate_tests"] for row in common_provincial),
                sum(row["aggregate_tests"] for row in common_fixed),
                sum(row["fixed_cohort_tests"] for row in common_fixed),
            )))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("early_cohorts", type=Path, help="pinned earlier contributor receipt")
    parser.add_argument("crosswalk", type=Path, help="pinned later PHAC/API pair export")
    parser.add_argument("--summary", action="store_true", help="summarize support by period and province")
    args = parser.parse_args()
    try:
        weekly = list(weekly_rows(args.early_cohorts, args.crosswalk))
        rows, fields = (list(summary_rows(weekly)), SUMMARY_FIELDS) if args.summary else (weekly, WEEKLY_FIELDS)
    except (OSError, ValueError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.DictWriter(sys.stdout, fieldnames=fields, lineterminator="\n")
    writer.writeheader()
    writer.writerows(rows)


if __name__ == "__main__":
    main()
