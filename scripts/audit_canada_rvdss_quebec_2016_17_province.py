#!/usr/bin/env python3
"""Reconcile the full 2016–17 Quebec provincial RSV assay series."""

import argparse
import csv
from datetime import date, timedelta
from hashlib import sha256
from pathlib import Path
import subprocess
import sys

from audit_canada_rvdss_quebec_2016_17_assays import IMAGE_ROWS, SOURCE_LEDGER, WEEKS
from check_canada_rvdss_quebec_assays import (
    DATA, FIELDS, GEOGRAPHIES, PHAC_LEDGER, checked_inspq_counts, csv_rows,
    parse_counts, phac_counts, reconcile, sum_counts, text_cells,
)
from check_weekly_cutoffs import RETROSPECTIVE_CUTOFFS, compare_interval, define_periods


SEASON = tuple(date(2016, 9, 3) + timedelta(weeks=offset) for offset in range(52))
SHOULDER = tuple(week for week in SEASON if week not in WEEKS)
SHOULDER_SOURCES = DATA / "canada-rvdss-quebec-2016-17-shoulder-province-sources.csv"
PROVINCE = GEOGRAPHIES[-1][0]
OUTPUT_FIELDS = ("week_start", "week_end", "window", "strict_period", *FIELDS[3:])


def shoulder_rows(inspq, phac):
    receipts = csv_rows(SHOULDER_SOURCES)
    if tuple(date.fromisoformat(row["week_end"]) for row in receipts) != SHOULDER:
        raise ValueError("INSPQ shoulder ledger does not cover the expected 23 Saturdays")
    phac_sources = {row["week_end"]: row for row in csv_rows(PHAC_LEDGER)}

    for week, receipt in zip(SHOULDER, receipts, strict=True):
        path = inspq / receipt["filename"]
        if sha256(path.read_bytes()).hexdigest() != receipt["sha256"]:
            raise ValueError(f"{path.name}: INSPQ source SHA-256 mismatch")
        if receipt["table_mode"] == "text":
            groups, totals = checked_inspq_counts(*text_cells(path, week))
            assays, total = groups[-1], totals[-1]
        elif receipt["table_mode"] == "image":
            assays = [parse_counts(cell) for cell in receipt["assay_counts"].split()]
            total = parse_counts(receipt["printed_total"])
            if len(assays) != 3 or total[0] is None or sum_counts(assays) != total:
                raise ValueError(f"{path.name}: invalid printed provincial assay totals")
        else:
            raise ValueError(f"{path.name}: unexpected INSPQ table mode")
        federal = phac_counts(phac, phac_sources[week.isoformat()], week)[PROVINCE]
        method_values = tuple(value for pair in assays for value in pair)
        yield week, (*method_values, *total, *federal, int(total == federal))


def audit(inspq, phac):
    winter = reconcile(inspq, phac, weeks=WEEKS, source_ledger=SOURCE_LEDGER, image_rows=IMAGE_ROWS)
    provincial = {week: counts for week, label, _, *counts in winter if label == PROVINCE}
    provincial.update(shoulder_rows(inspq, phac))
    if set(provincial) != set(SEASON):
        raise ValueError("INSPQ audit did not recover all 52 provincial pairs")

    periods, ends = define_periods(*RETROSPECTIVE_CUTOFFS)
    for week in SEASON:
        start = week - timedelta(days=6)
        window = "winter"
        if week not in WEEKS:
            window = "before_winter" if week < WEEKS[0] else "after_winter"
        period = compare_interval(week.year, start, week, periods, RETROSPECTIVE_CUTOFFS[0], ends)["strict_period"]
        yield start, week, window, period, *provincial[week]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("inspq", type=Path, help="52 INSPQ PDFs from the winter and shoulder ledgers")
    parser.add_argument("phac", type=Path, help="52 PHAC HTML issues from the early source ledger")
    args = parser.parse_args()
    try:
        rows = list(audit(args.inspq, args.phac))
    except (OSError, ValueError, KeyError, IndexError, ImportError, csv.Error, subprocess.SubprocessError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(OUTPUT_FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
