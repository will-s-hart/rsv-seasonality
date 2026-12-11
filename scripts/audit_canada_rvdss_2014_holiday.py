#!/usr/bin/env python3
"""Reconcile federal cumulative changes around Canada's missing 27 December 2014 RSV issue."""

import argparse
import csv
from datetime import date
from pathlib import Path
import subprocess
import sys

import pdfplumber

from audit_canada_rvdss_early_cohorts import contributor_pairs
from audit_canada_rvdss_ontario_bulletins import dates
from audit_canada_rvdss_quebec_2014_15_groups import NAMES, PROVINCE
from check_canada_rvdss_early_regions import SUBSET, geographic_counts, pdf_table
from check_canada_rvdss_quebec_2014_15 import RECEIPT, provincial_pairs
from check_canada_rvdss_quebec_assays import GEOGRAPHIES, checked_inspq_counts, csv_rows, sum_counts
from check_japan_preliminary_sentinel_sites import verified_bytes
from check_surveillance_sources import mmwr_week_code


WEEKS = (date(2014, 12, 13), date(2014, 12, 20), date(2015, 1, 3), date(2015, 1, 10))
MISSING = date(2014, 12, 27)
FOLLOWUP = date(2015, 1, 3)
SEASON_START = date(2014, 8, 24)
FIELDS = (
    "previous_issue_week_end", "current_issue_week_end", "reporting_level", "geography",
    "previous_cumulative_detections", "previous_cumulative_tests",
    "current_weekly_detections", "current_weekly_tests",
    "current_cumulative_detections", "current_cumulative_tests",
    "net_detections_beyond_current_week", "net_tests_beyond_current_week",
    "inspq_dec27_detections", "inspq_dec27_tests",
)


def count_pairs(table, week):
    regions = {name: (positive, tests) for name, (tests, positive, _) in geographic_counts(table).items()}
    groups = {name: (positive, tests) for name, (tests, positive) in contributor_pairs(table, NAMES, week).items()}
    if (regions.keys() != {"Atlantic", "Quebec", "Ontario", "Prairies", "British Columbia", "Canada"}
            or groups.keys() != {name for name, _ in GEOGRAPHIES}
            or any(tests is None or positive is None for positive, tests in (*regions.values(), *groups.values()))):
        raise ValueError(f"{week}: unexpected federal reporting geography or count availability")
    if (sum_counts(pair for name, pair in regions.items() if name != "Canada") != regions["Canada"]
            or sum_counts(pair for name, pair in groups.items() if name != PROVINCE) != groups[PROVINCE]
            or regions["Quebec"] != groups[PROVINCE]):
        raise ValueError(f"{week}: published RSV totals do not reconcile")
    return {
        **{("federal_region", name): pair for name, pair in regions.items()},
        **{("quebec_group", name): pair for name, pair in groups.items() if name != PROVINCE},
    }


def federal_issue(path, receipt, week, *, season_start=SEASON_START):
    verified_bytes(path, receipt["sha256"])
    ending, code, weekly = pdf_table(path)
    if ending != week or code != "20" + mmwr_week_code(week):
        raise ValueError(f"{path.name}: unexpected federal weekly heading")
    with pdfplumber.open(path) as document:
        page = document.pages[1]
        title, heading, *_ = page.extract_text().splitlines()
        cumulative, = page.extract_tables()
    if title != "Table 2/Tableau 2" or dates(heading) != (season_start, week):
        raise ValueError(f"{path.name}: unexpected federal cumulative heading")
    return count_pairs(weekly, week), count_pairs(cumulative, week)


def provincial_issue(directory):
    receipt, = (row for row in csv_rows(RECEIPT) if row["week_end"] == MISSING.isoformat())
    path = directory / receipt["filename"]
    published_province = provincial_pairs(directory, receipt)
    page = subprocess.check_output(
        ["pdftotext", "-f", "1", "-l", "1", "-layout", str(path), "-"], encoding="utf-8",
    )
    if "Semaine 14-52 se terminant le 27 DÉCEMBRE 2014" not in page:
        raise ValueError(f"{path.name}: unexpected provincial week")
    lines = [line.split() for line in page.splitlines() if line.strip()]
    row_index, = (i for i, line in enumerate(lines) if line[0] == "syncytial")
    methods, totals = checked_inspq_counts(lines[row_index - 2][1:], lines[row_index][1:])
    if (*methods[-1], totals[-1]) != published_province:
        raise ValueError(f"{path.name}: extracted groups do not match the published province receipt")
    groups = {
        ("quebec_group", name): pair
        for (name, _), pair in zip(GEOGRAPHIES[:-1], totals[:-1], strict=True)
    }
    return {**groups, ("federal_region", "Quebec"): totals[-1]}


def reconcile(federal_directory, inspq_directory):
    receipts = {row["week_end"]: row for row in csv_rows(SUBSET / "sources.csv")}
    if receipts[MISSING.isoformat()]["source_status"] != "http_404":
        raise ValueError(f"{MISSING}: missing federal issue status changed")
    provincial = provincial_issue(inspq_directory)
    previous = None
    for week in WEEKS:
        receipt = receipts[week.isoformat()]
        weekly, cumulative = federal_issue(federal_directory / receipt["filename"], receipt, week)
        if previous is not None:
            for level, name in cumulative:
                key = level, name
                opening = previous[key]
                current = weekly[key]
                closing = cumulative[key]
                net = tuple(end - start - observed for end, start, observed in zip(closing, opening, current))
                comparator = provincial.get(key, (None, None)) if week == FOLLOWUP else (None, None)
                yield previous_week, week, level, name, *opening, *current, *closing, *net, *comparator
        previous_week, previous = week, cumulative


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("federal", type=Path, help="four PHAC PDFs named in the early federal source ledger")
    parser.add_argument("inspq", type=Path, help="the original 2014-52.pdf published by INSPQ")
    args = parser.parse_args()
    try:
        rows = list(reconcile(args.federal, args.inspq))
    except (OSError, ValueError, KeyError, IndexError, csv.Error, subprocess.SubprocessError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
