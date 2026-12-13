#!/usr/bin/env python3
"""Match the scanned Quebec 2013–14 RSV assay tables to original federal reports."""

import argparse
import csv
from datetime import date, timedelta
from pathlib import Path
import subprocess
import sys

from check_canada_rvdss_quebec_assays import DATA, FIELDS, GEOGRAPHIES, checked_inspq_counts, csv_rows
from check_japan_preliminary_sentinel_sites import verified_bytes
from check_surveillance_sources import mmwr_week_code
from compare_canada_rvdss_training_winters import WINDOW_STARTS
from compare_canada_rvdss_winter_timing import pinned_rows


WEEKS = tuple(WINDOW_STARTS[0] + timedelta(weeks=index) for index in range(29))
MISSING_FEDERAL_WEEK = date(2013, 12, 21)
SOURCE_LEDGER_SHA = "2c77abcffd8afd4c1bc48e0dc2f9cfffc2298a102fcb254209cb37b7236f74cf"
IMAGE_ROWS = DATA / "canada-rvdss-quebec-2013-14-assay-image-rows.csv"
PROVINCE = GEOGRAPHIES[-1][0]
NAMES = {name: name for name, _ in GEOGRAPHIES}
NAMES.update({"Province of/de Québec": PROVINCE, "Québec": PROVINCE})
OUTPUT_FIELDS = (*FIELDS, "phac_pair_status")


def federal_reports(pdf_directory, library_directory):
    from audit_canada_rvdss_early_cohorts import CONTROL_WEEK, contributor_pairs
    import check_canada_rvdss_early_regions as early
    import check_canada_rvdss_library_archive as library

    reports = {}
    for receipt in csv_rows(early.SUBSET / "sources.csv"):
        week = date.fromisoformat(receipt["week_end"])
        if week not in WEEKS or receipt["source_status"] != "verified":
            continue
        path = pdf_directory / receipt["filename"]
        verified_bytes(path, receipt["sha256"])
        printed, code, rows = early.pdf_table(path)
        if (printed.isoformat() != receipt["table_week_end"]
                or code != "20" + mmwr_week_code(week) or week in reports):
            raise ValueError(f"{path.name}: federal PDF date, code or uniqueness differs")
        reports[week] = contributor_pairs(rows, NAMES, week)

    for receipt in csv_rows(library.SUBSET / "sources.csv"):
        week = date.fromisoformat(receipt["week_end"])
        status = receipt["status"]
        if week not in WEEKS or status == "index_omits_week":
            continue
        path = library_directory / receipt["table_filename"]
        printed, rows = library.read_table(path.read_bytes())
        if printed != week or library.table_digest(rows) != receipt["table_cells_sha256"]:
            raise ValueError(f"{path.name}: federal archive date or Table 1 digest differs")
        pairs = contributor_pairs(rows, NAMES, week)
        if status == "date_control" and week == CONTROL_WEEK and pairs == reports[week]:
            continue
        if status != "verified" or week in reports:
            raise ValueError(f"{path.name}: overlapping issues or unequal date-control pairs")
        reports[week] = pairs

    if reports.keys() != set(WEEKS) - {MISSING_FEDERAL_WEEK}:
        raise ValueError("original federal reports differ from the reconciled winter calendar")
    if any(pairs.keys() != {name for name, _ in GEOGRAPHIES} for pairs in reports.values()):
        raise ValueError("an original federal report lacks a Quebec row")
    return reports


def provincial_reports(inspq_directory, source_ledger):
    fields = {"week_end", "filename", "sha256", "rsv_detections", "rsv_tests"}
    sources = pinned_rows(source_ledger, fields, SOURCE_LEDGER_SHA)
    images = csv_rows(IMAGE_ROWS)
    if any(tuple(date.fromisoformat(row["week_end"]) for row in rows) != WEEKS
           for rows in (sources, images)):
        raise ValueError("INSPQ PDF and image receipts differ from the native winter calendar")

    for week, receipt, image in zip(WEEKS, sources, images, strict=True):
        verified_bytes(inspq_directory / receipt["filename"], receipt["sha256"])
        assays, totals = checked_inspq_counts(image["assay_counts"].split(), image["printed_totals"].split())
        if totals[-1] != (int(receipt["rsv_detections"]), int(receipt["rsv_tests"])):
            raise ValueError(f"{week}: page 1 and page 2 provincial pairs differ")
        yield week, assays, totals


def reconcile(inspq_directory, source_ledger, federal_pdf_directory, federal_library_directory):
    federal = federal_reports(federal_pdf_directory, federal_library_directory)
    for week, assays, totals in provincial_reports(inspq_directory, source_ledger):
        for (name, codes), methods, total in zip(GEOGRAPHIES, assays, totals, strict=True):
            tests, detections = federal.get(week, {}).get(name, (None, None))
            pair = detections, tests
            status = {
                (None, None): "federal_issue_unavailable",
                (0, 0): "federal_zero_pair",
            }.get(pair, "match" if pair == total else "different")
            matches = None if tests is None else int(pair == total)
            yield (week, name, codes, *(value for method in methods for value in method),
                   *total, *pair, matches, status)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("inspq", type=Path, help="29 INSPQ PDFs from the pinned source ledger")
    parser.add_argument("source_ledger", type=Path, help="exact INSPQ source CSV recorded in the report")
    parser.add_argument("federal_pdf", type=Path, help="original PHAC PDFs under their receipt filenames")
    parser.add_argument("federal_library", type=Path, help="Library and Archives Canada Table 1 captures")
    args = parser.parse_args()
    try:
        rows = list(reconcile(args.inspq, args.source_ledger, args.federal_pdf, args.federal_library))
    except (OSError, ValueError, KeyError, IndexError, csv.Error, subprocess.SubprocessError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(OUTPUT_FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
