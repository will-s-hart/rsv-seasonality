#!/usr/bin/env python3
"""Bound reported INSPQ RSV RT-PCR counts by sentinel-laboratory region."""

import argparse
from collections import defaultdict
import csv
from pathlib import Path
import subprocess
import sys

from check_canada_rvdss_quebec_assays import GEOGRAPHIES, read_inspq_reports
from check_canada_rvdss_quebec_regions import reconcile


FIELDS = (
    "week_end", "rss", "group_rss", "region_all_assay_tests", "group_naat_status", "group_naat_tests",
    "region_naat_tests_min", "region_naat_tests_max",
    "region_naat_positive_min", "region_naat_positive_max",
)


def marginal_bounds(region_count, group_count, naat_count):
    """Extremes when the other regions can supply up to their full count."""
    return max(0, naat_count - (group_count - region_count)), min(naat_count, region_count)


def audit(inspq_directory):
    region_counts = defaultdict(dict)
    for week, region, positive, tests, _, _ in reconcile(inspq_directory):
        region_counts[week][region] = positive, tests

    for week, _, _, methods, totals in read_inspq_reports(inspq_directory):
        bounds = {}
        # The final geography is the province total. Its rows are already
        # represented by the six disjoint laboratory groups.
        for (_, codes), assays, (group_positive, group_tests) in zip(
            GEOGRAPHIES[:-1], methods[:-1], totals[:-1], strict=True
        ):
            naat_positive, naat_tests = assays[2]
            status = "printed_dash" if naat_tests is None else "numeric"
            # The verified method counts sum to the group's printed total, so
            # a dash contributes zero within the reported accounting.
            naat_positive, naat_tests = naat_positive or 0, naat_tests or 0
            for region in codes.split():
                positive, tests = region_counts[week][region]
                pos_min, pos_max = marginal_bounds(positive, group_positive, naat_positive)
                neg_min, neg_max = marginal_bounds(
                    tests - positive, group_tests - group_positive, naat_tests - naat_positive
                )
                bounds[region] = (
                    week, region, codes, tests, status, naat_tests,
                    pos_min + neg_min, pos_max + neg_max, pos_min, pos_max,
                )
        yield from (bounds[region] for region in sorted(bounds))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("inspq", type=Path, help="official INSPQ weekly PDFs from the Quebec assay source ledger")
    args = parser.parse_args()
    try:
        rows = list(audit(args.inspq))
    except (OSError, ValueError, KeyError, csv.Error, subprocess.SubprocessError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
