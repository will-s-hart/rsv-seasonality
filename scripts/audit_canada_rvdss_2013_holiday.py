#!/usr/bin/env python3
"""Check Quebec RSV reporting around the missing 21 December 2013 PHAC issue."""

import argparse
import csv
from datetime import date
from pathlib import Path
import sys

import pdfplumber

from audit_canada_rvdss_2014_holiday import FIELDS as FEDERAL_FIELDS, federal_issue
from audit_canada_rvdss_quebec_2013_14_assays import IMAGE_ROWS, SOURCE_LEDGER_SHA
from check_canada_rvdss_early_regions import SUBSET
from check_canada_rvdss_quebec_assays import DATA, GEOGRAPHIES, checked_inspq_counts, csv_rows
from check_japan_preliminary_sentinel_sites import verified_bytes
from compare_canada_rvdss_winter_timing import pinned_rows


PREVIOUS = date(2013, 12, 14)
MISSING = date(2013, 12, 21)
ZERO_WEEK = date(2013, 12, 28)
FOLLOWUP = date(2014, 1, 4)
WEEKS = (date(2013, 12, 7), PREVIOUS, ZERO_WEEK, FOLLOWUP, date(2014, 1, 11))
SEASON_START = date(2013, 8, 25)
QUEBEC = ("federal_region", "Quebec")
REFERENCES = {ZERO_WEEK: MISSING, FOLLOWUP: ZERO_WEEK}
SOURCE_LEDGER = DATA / "canada-rvdss-quebec-2013-14-sources.csv"
FIELDS = (*FEDERAL_FIELDS[:-2], "inspq_week_end", "inspq_detections", "inspq_tests",
          "graph_week_end", "graph_approximate_tests", "graph_approximate_positivity_percent")
# Plot top and bottom in PDF points and the maxima shown on its two axes.
GRAPH_AXES = {
    "Canada": (100.38, 213.89, 4000, 8),
    "Atlantic": (247.46, 355.46, 150, 8),
    "Quebec": (394.86, 505.78, 1000, 12),
    "Ontario": (540.16, 651.89, 1500, 12),
    "Prairies": (686.11, 795.57, 1500, 8),
    "British Columbia": (831.89, 942.16, 250, 8),
}
GRAPH_START = date(2013, 8, 31)


def provincial_issues(directory):
    ledger_fields = {"week_end", "filename", "sha256", "rsv_detections", "rsv_tests"}
    ledger = pinned_rows(SOURCE_LEDGER, ledger_fields, SOURCE_LEDGER_SHA)
    images = {row["week_end"]: row for row in csv_rows(IMAGE_ROWS)}
    issues = {}
    for receipt in ledger:
        week = date.fromisoformat(receipt["week_end"])
        if week not in (PREVIOUS, MISSING, ZERO_WEEK, FOLLOWUP):
            continue
        verified_bytes(directory / receipt["filename"], receipt["sha256"])
        image = images[receipt["week_end"]]
        _, pairs = checked_inspq_counts(image["assay_counts"].split(), image["printed_totals"].split())
        if pairs[-1] != (int(receipt["rsv_detections"]), int(receipt["rsv_tests"])):
            raise ValueError(f"{week}: page 1 and page 2 INSPQ province receipts differ")
        groups = {
            ("quebec_group", name): pair
            for (name, _), pair in zip(GEOGRAPHIES[:-1], pairs[:-1], strict=True)
        }
        issues[week] = {**groups, QUEBEC: pairs[-1]}
    return issues


def center_x(shape):
    return (shape["x0"] + shape["x1"]) / 2


def graph_receipt(path):
    with pdfplumber.open(path) as document:
        page = document.pages[3]
        labels = page.extract_text()
        if ("Positive RSV Tests (%) in Canada by Region by Week of Report" not in labels
                or labels.count("12-21-13") != len(GRAPH_AXES)):
            raise ValueError(f"{path.name}: unexpected RSV graph dates or title")
        bars = [shape for shape in page.rects
                if shape["stroke"] and shape["non_stroking_color"] == (0.8, 0.925, 1.0)]
        markers = [shape for shape in page.curves
                   if shape["fill"] and shape["non_stroking_color"] == (0.8, 0.0, 0.0)]
    offset = (MISSING - GRAPH_START).days // 7
    results = {}
    for name, (top, bottom, max_tests, max_percent) in GRAPH_AXES.items():
        row = sorted((bar for bar in bars if abs(bar["bottom"] - bottom) < 0.02), key=center_x)
        expected = 17 if name == "Quebec" else 18
        if len(row) != expected:
            raise ValueError(f"{path.name}: unexpected RSV bar count for {name}")
        bar = row[offset]
        marker, = (shape for shape in markers
                   if abs(center_x(shape) - center_x(bar)) < 1 and top - 4 < shape["top"] < bottom + 4)
        marker_y = (marker["top"] + marker["bottom"]) / 2
        height = bottom - top
        results[("federal_region", name)] = (
            round((bottom - bar["top"]) / height * max_tests),
            f"{(bottom - marker_y) / height * max_percent:.2f}",
        )
    return results


def reconcile(federal_directory, inspq_directory):
    receipts = {date.fromisoformat(row["week_end"]): row for row in csv_rows(SUBSET / "sources.csv")}
    if receipts[MISSING]["source_status"] != "http_404":
        raise ValueError(f"{MISSING}: missing federal issue status changed")
    provincial = provincial_issues(inspq_directory)
    previous = None
    for week in WEEKS:
        receipt = receipts[week]
        path = federal_directory / receipt["filename"]
        weekly, cumulative = federal_issue(path, receipt, week, season_start=SEASON_START)
        if week in (PREVIOUS, FOLLOWUP) and any(weekly[key] != pair for key, pair in provincial[week].items()):
            raise ValueError(f"{week}: adjacent federal and INSPQ weekly pairs differ")
        if week == ZERO_WEEK and any(weekly[key] != (0, 0) for key in provincial[week]):
            raise ValueError(f"{week}: federal Quebec weekly zero pairs differ")
        plotted = graph_receipt(path) if week == ZERO_WEEK else {}
        if previous is not None:
            comparison_week = REFERENCES.get(week)
            for key, closing in cumulative.items():
                opening = previous[key]
                current = weekly[key]
                net = tuple(end - start - observed for end, start, observed in zip(closing, opening, current))
                comparator = provincial.get(comparison_week, {}).get(key, (None, None))
                graph = plotted.get(key, (None, None))
                yield (previous_week, week, *key, *opening, *current, *closing, *net,
                       comparison_week if key in provincial.get(comparison_week, {}) else None, *comparator,
                       MISSING if key in plotted else None, *graph)
        previous_week, previous = week, cumulative


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("federal", type=Path, help="five PHAC PDFs named in the early federal source ledger")
    parser.add_argument("inspq", type=Path, help="four INSPQ PDFs named in the 2013–14 source ledger")
    args = parser.parse_args()
    try:
        rows = list(reconcile(args.federal, args.inspq))
    except (OSError, ValueError, KeyError, IndexError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
