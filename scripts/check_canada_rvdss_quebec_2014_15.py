#!/usr/bin/env python3
"""Check Quebec's transcribed 2014–15 RSV assay margins against original PHAC pairs."""

import argparse
import csv
from datetime import date, timedelta
from hashlib import sha256
from pathlib import Path
import sys

from check_canada_rvdss_quebec_assays import DATA, csv_rows, parse_counts, sum_counts
from compare_canada_rvdss_training_winters import LIBRARY_COUNTS, LIBRARY_SHA, WINDOW_STARTS
from compare_canada_rvdss_winter_timing import AGGREGATE_SHA, EARLY_COUNTS, pinned_rows, store_pair


RECEIPT = DATA / "canada-rvdss-quebec-2014-15-assay-receipt.csv"
WEEKS = tuple(WINDOW_STARTS[1] + timedelta(weeks=i) for i in range(29))
METHODS = ("culture", "antigen", "naat", "all_assays")
FIELDS = (
    "week_end", "inspq_table_mode", "culture_positive", "culture_tests", "antigen_positive",
    "antigen_tests", "naat_positive", "naat_tests", "inspq_positive", "inspq_tests", "phac_positive",
    "phac_tests", "paired_count_match",
)
EMPTY_PAIR = (None, None)


def federal_pairs():
    fields = {"week_start", "week_end", "geography", "tests", "detections", "count_status"}
    federal = {}
    for path, digest in ((EARLY_COUNTS, AGGREGATE_SHA), (LIBRARY_COUNTS, LIBRARY_SHA)):
        for row in pinned_rows(path, fields, digest):
            week = date.fromisoformat(row["week_end"])
            if row["geography"] != "Quebec" or week not in WEEKS:
                continue
            if row["count_status"] != "reported" or date.fromisoformat(row["week_start"]) != week - timedelta(days=6):
                raise ValueError(f"{week}: expected a reported pair on the original PHAC interval")
            store_pair(federal, week, row["detections"], row["tests"], True)
    return federal


def provincial_pairs(directory, receipt):
    mode = receipt["table_mode"]
    filename = receipt["filename"]
    if mode == "unavailable":
        if any(receipt[key] for key in ("sha256", *METHODS)):
            raise ValueError(f"{filename}: unavailable issue has a digest or counts")
        return (EMPTY_PAIR,) * len(METHODS)
    if mode not in {"text", "image"}:
        raise ValueError(f"{filename}: unknown PDF extraction mode")
    data = (directory / filename).read_bytes()
    if not data.startswith(b"%PDF") or sha256(data).hexdigest() != receipt["sha256"]:
        raise ValueError(f"{filename}: INSPQ PDF or source SHA-256 mismatch")
    pairs = tuple(parse_counts(receipt[key]) for key in METHODS)
    if EMPTY_PAIR in pairs or sum_counts(pairs[:-1]) != pairs[-1] or pairs[-1][1] <= 0:
        raise ValueError(f"{filename}: assay pairs fail to match a positive printed denominator")
    return pairs


def reconcile(directory):
    receipts = csv_rows(RECEIPT)
    if tuple(date.fromisoformat(row["week_end"]) for row in receipts) != WEEKS:
        raise ValueError("INSPQ receipt does not cover the complete 29-week calendar")
    federal = federal_pairs()
    for week, receipt in zip(WEEKS, receipts):
        provincial = provincial_pairs(directory, receipt)
        phac_pair = federal.get(week, EMPTY_PAIR)
        has_both = provincial[-1] != EMPTY_PAIR and phac_pair != EMPTY_PAIR
        yield (week, receipt["table_mode"], *(count for pair in provincial for count in pair),
               *phac_pair, int(provincial[-1] == phac_pair) if has_both else None)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("inspq", type=Path, help="verified 2014–15 weekly PDF files named in the receipt")
    args = parser.parse_args()
    try:
        rows = list(reconcile(args.inspq))
    except (OSError, ValueError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
