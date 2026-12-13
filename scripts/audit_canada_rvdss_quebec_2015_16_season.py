#!/usr/bin/env python3
"""Reconcile Quebec's 52 original 2015–16 assay issues to federal Table 1."""

import argparse
import csv
from datetime import date, timedelta
from pathlib import Path
import subprocess
import sys

from check_canada_rvdss_quebec_assays import (
    DATA, FIELDS, GEOGRAPHIES, WEEKS, reconcile,
)
from compare_canada_rvdss_winter_timing import AGGREGATE_SHA, EARLY_COUNTS, pinned_rows


SEASON_START = date(2015, 9, 5)
SEASON = tuple(SEASON_START + timedelta(weeks=offset) for offset in range(52))
SHOULDER = tuple(week for week in SEASON if week not in WEEKS)
SOURCE_LEDGER = DATA / "canada-rvdss-quebec-2015-16-shoulder-sources.csv"
IMAGE_ROWS = DATA / "canada-rvdss-quebec-2015-16-shoulder-image-rows.csv"


def audit(inspq, phac):
    original_fields = {"week_end", "geography", "tests", "detections", "count_status"}
    original = {
        row["week_end"]: (int(row["detections"]), int(row["tests"]))
        for row in pinned_rows(EARLY_COUNTS, original_fields, AGGREGATE_SHA)
        if row["geography"] == "Quebec" and row["count_status"] == "reported"
    }
    received = reconcile(inspq, phac)
    received.extend(reconcile(
        inspq, phac, weeks=SHOULDER, source_ledger=SOURCE_LEDGER, image_rows=IMAGE_ROWS,
    ))
    by_date = {(row[0], row[1]): row for row in received}
    if len(by_date) != len(received) or set(by_date) != {
        (week, name) for week in SEASON for name, _ in GEOGRAPHIES
    }:
        raise ValueError("unexpected week or reporting group in the seasonal reconciliation")
    for week in SEASON:
        province = by_date[week, "Province of Québec"]
        if tuple(province[-3:-1]) != original[week.isoformat()]:
            raise ValueError(f"{week}: federal provincial pair differs from the pinned archive")
        period = "winter" if week in WEEKS else ("before_winter" if week < WEEKS[0] else "after_winter")
        for name, _ in GEOGRAPHIES:
            yield period, *by_date[week, name]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("inspq", type=Path, help="52 INSPQ PDFs listed in the winter and shoulder ledgers")
    parser.add_argument("phac", type=Path, help="52 PHAC HTML issues listed in the early source ledger")
    args = parser.parse_args()
    try:
        rows = list(audit(args.inspq, args.phac))
    except (OSError, ValueError, KeyError, IndexError, ImportError, csv.Error, subprocess.SubprocessError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(("period", *FIELDS))
    writer.writerows(rows)


if __name__ == "__main__":
    main()
