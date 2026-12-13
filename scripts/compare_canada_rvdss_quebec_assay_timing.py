#!/usr/bin/env python3
"""Compare Quebec's same-edition provincial RT-PCR and all-assay winter peaks."""

import argparse
import csv
from datetime import date, timedelta
from pathlib import Path
import subprocess
import sys

import audit_canada_rvdss_quebec_2013_14_assays as winter_2013
import audit_canada_rvdss_quebec_2016_17_assays as winter_2016
import check_canada_rvdss_quebec_2014_15 as winter_2014
from check_canada_rvdss_quebec_assays import DATA, WEEKS, csv_rows, read_inspq_reports, sum_counts
from compare_canada_rvdss_training_winters import LIBRARY_COUNTS, LIBRARY_SHA, WEEK, all_peaks
from compare_canada_rvdss_winter_timing import AGGREGATE_SHA, EARLY_COUNTS, pinned_rows, store_pair


CALENDARS = (winter_2013.WEEKS, winter_2014.WEEKS, WEEKS, winter_2016.WEEKS)
STREAMS = ("rt_pcr", "all_assays")
FIELDS = (
    "winter", "winter_first", "winter_last", "support", "eligible_weeks", "excluded_saturdays",
    "stream", "positives_on_support", "tests_on_support", "window_weeks", "eligible_centres",
    "peak_centre", "peak_positives", "peak_tests",
)


def provincial_weeks(directory):
    """Read provincial pairs from each issue, verifying its PDF against the ledger."""
    early_sources = DATA / "canada-rvdss-quebec-2013-14-sources.csv"
    yield {week: (assays[-1][2], totals[-1])
           for week, assays, totals in winter_2013.provincial_reports(directory, early_sources)}

    receipts = csv_rows(winter_2014.RECEIPT)
    if tuple(date.fromisoformat(row["week_end"]) for row in receipts) != winter_2014.WEEKS:
        raise ValueError("INSPQ 2014–15 receipt differs from the native winter calendar")
    second = {}
    for week, receipt in zip(winter_2014.WEEKS, receipts, strict=True):
        _, _, pcr, all_assays = winter_2014.provincial_pairs(directory, receipt)
        second[week] = pcr, all_assays
    yield second

    yield {week: (assays[-1][2], totals[-1])
           for week, _, _, assays, totals in read_inspq_reports(directory)}
    yield {week: (assays[-1][2], totals[-1])
           for week, _, _, assays, totals in read_inspq_reports(
               directory, weeks=winter_2016.WEEKS, source_ledger=winter_2016.SOURCE_LEDGER,
               image_rows=winter_2016.IMAGE_ROWS)}


def federal_weeks(dates):
    """Read original federal same-week all-assay pairs for the support checks."""
    fields = {"week_end", "week_start", "geography", "tests", "detections", "count_status"}
    published = set()
    counts = {}
    for path, digest in ((EARLY_COUNTS, AGGREGATE_SHA), (LIBRARY_COUNTS, LIBRARY_SHA)):
        for row in pinned_rows(path, fields, digest):
            week = date.fromisoformat(row["week_end"])
            if row["geography"] != "Quebec" or week not in dates:
                continue
            if week in published or date.fromisoformat(row["week_start"]) != week - timedelta(days=6):
                raise ValueError(f"{week}: duplicate or invalid PHAC interval")
            published.add(week)
            if row["count_status"] == "reported" and (row["detections"], row["tests"]) != ("0", "0"):
                store_pair(counts, week, row["detections"], row["tests"], True)
    return counts


def compare_window(calendar, provincial, federal):
    """Compare both provincial streams on each of three common supports."""
    dates = set(calendar)
    local = {day for day, pairs in provincial.items() if all(pair[1] and pair[1] > 0 for pair in pairs)}
    shared = local.intersection(federal)
    exact = {day for day in shared if provincial[day][1] == federal[day]}
    first, last = calendar[0], calendar[-1]
    for name, support in (("shared_original", shared), ("exact_federal_match", exact), ("inspq_only", local)):
        centres = {day for day in support if day - WEEK in support and day + WEEK in support}
        if not centres:
            raise ValueError(f"{first} on {name}: no complete three-week pool")
        excluded = "|".join(day.isoformat() for day in sorted(dates - support))
        for index, stream in enumerate(STREAMS):
            weeks = {day: provincial[day][index] for day in support}
            positives, tests = sum_counts(weeks.values())
            for candidates, offsets in ((support, (0,)), (centres, (-1, 0, 1))):
                for peak in all_peaks(weeks, candidates, offsets).split("|"):
                    centre = date.fromisoformat(peak)
                    peak_pair = sum_counts(weeks[centre + offset * WEEK] for offset in offsets)
                    yield (f"{first.year}-{last.year}", first, last, name, len(support), excluded, stream,
                           positives, tests, len(offsets), len(candidates), centre, *peak_pair)


def compare(directory):
    federal = federal_weeks(set().union(*CALENDARS))
    for calendar, provincial in zip(CALENDARS, provincial_weeks(directory), strict=True):
        yield from compare_window(calendar, provincial, federal)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("inspq", type=Path, help="official INSPQ PDFs named by the four winter ledgers")
    args = parser.parse_args()
    try:
        rows = list(compare(args.inspq))
    except (OSError, ValueError, KeyError, IndexError, csv.Error, subprocess.SubprocessError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
