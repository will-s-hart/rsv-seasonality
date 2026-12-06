#!/usr/bin/env python3
"""Show the calendar support of PCR reporting screens in HHS Regions 1 and 5."""

import argparse
import csv
from pathlib import Path
import sys

from check_surveillance_sources import week_dates
from check_weekly_cutoffs import RETROSPECTIVE_CUTOFFS, compare_interval, define_periods
from summarize_nrevss_assays import MIN_TESTS, load_pinned_groups


REGIONS = (1, 5)
FIELDS = (
    "hhs_region", "source_week_code", "week_start", "week_end", "strict_period",
    "strict_status", "reported_tests", "source_outlier", "keep_unflagged",
    *(f"keep_min_{minimum}_tests" for minimum in MIN_TESTS),
    *(f"keep_unflagged_min_{minimum}_tests" for minimum in MIN_TESTS[1:]),
)


def screen_rows(groups, codes):
    start = RETROSPECTIVE_CUTOFFS[0]
    periods, ends = define_periods(*RETROSPECTIVE_CUTOFFS)
    for region in REGIONS:
        for reported_end, (_, tests, outlier) in sorted(groups["PCR", region].items()):
            week_start, week_end = week_dates(reported_end)
            code = codes[week_end]
            assignment = compare_interval(
                2000 + int(code[:2]), week_start, week_end, periods, start, ends,
            )
            assigned = assignment["strict_status"] == "assigned"
            yield (
                region, code, week_start, week_end, assignment["strict_period"],
                assignment["strict_status"], tests, outlier,
                int(assigned and tests > 0 and outlier == 0),
                *(int(assigned and tests >= minimum) for minimum in MIN_TESTS),
                *(int(assigned and outlier == 0 and tests >= minimum) for minimum in MIN_TESTS[1:]),
            )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("csv", type=Path, help="original nrevss.csv matching the repository SHA-256 pin")
    args = parser.parse_args()
    try:
        groups, codes = load_pinned_groups(args.csv)
        rows = list(screen_rows(groups, codes))
    except (OSError, ValueError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
