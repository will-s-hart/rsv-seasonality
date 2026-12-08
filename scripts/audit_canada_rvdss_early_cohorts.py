#!/usr/bin/env python3
"""Audit earlier original PHAC coverage for the existing Ontario and Quebec cohorts."""

import argparse
import csv
from datetime import date, timedelta
from hashlib import sha256
from pathlib import Path
import re
import sys

import audit_canada_rvdss_week_support as support
import check_canada_rvdss_early_regions as early
import check_canada_rvdss_lab_crosswalk as crosswalk
import check_canada_rvdss_library_archive as library
from check_surveillance_sources import mmwr_week_code


SNAPSHOT_RECEIPT = crosswalk.LABELS.with_name("canada-rvdss-lab-sources.csv")
CONTROL_WEEK = date(2014, 4, 5)
FIELDS = ("week_start", "week_end", "strict_period", "source", "province", "contributor",
          "count_status", "tests", "detections")


def selected_cohorts(snapshot_directory):
    aliases, provinces = crosswalk.label_map()
    # Both copies of 201414 corroborate these earlier spellings and count pairs.
    aliases.update({"C.P.H.L. - Toronto": "cphl toronto", "Kingston": "kingston phl",
                    "Thunder Bay": "thunder bay phl"})
    snapshot = crosswalk.snapshot_pairs(snapshot_directory, SNAPSHOT_RECEIPT, provinces)
    training = [week for week in crosswalk.WEEKS if week <= crosswalk.TRAIN_END]
    selected = {province: [] for province in support.COHORT_SIZE}
    for label, province in sorted(provinces.items()):
        if province in selected and all(crosswalk.eligible(snapshot.get((week, label), ("", (None, None)))[1])
                                        for week in training):
            selected[province].append(label)
    if {province: len(labels) for province, labels in selected.items()} != support.COHORT_SIZE:
        raise ValueError("selected labels differ from the Ontario and Quebec fixed cohort sizes")
    selected_labels = {label for group in selected.values() for label in group}
    return {spelling: label for spelling, label in aliases.items() if label in selected_labels}, selected


def contributor_pairs(rows, aliases, week):
    headings = [re.sub(r"[.\s]+", "", early.normalized(cell).casefold()) for cell in rows[0]]
    columns = headings.index("rsvtest"), headings.index("rsvpos")
    pairs = {}
    for row in rows[1:]:
        if not row:
            continue
        label = aliases.get(early.normalized(row[0]))
        if label is None:
            continue
        if label in pairs:
            raise ValueError(f"{week}: duplicate printed contributor {label!r}")
        counts = tuple(early.normalized(row[column]) for column in columns)
        if counts[0] == counts[1] and counts[0] in {"N/A", "NA", "Not Available"}:
            pairs[label] = None, None
        elif all(value.isdecimal() for value in counts):
            pairs[label] = tuple(map(int, counts))
        else:
            raise ValueError(f"{week}: unrecognized published pair for {label!r}: {counts}")
    return pairs


def archive_reports(pdf_directory, library_directory, aliases):
    reports = {}
    for receipt in crosswalk.csv_rows(early.SUBSET / "sources.csv"):
        week = date.fromisoformat(receipt["week_end"])
        if week >= crosswalk.FIRST or receipt["source_status"] != "verified":
            continue
        path = pdf_directory / receipt["filename"]
        if sha256(path.read_bytes()).hexdigest() != receipt["sha256"]:
            raise ValueError(f"{path.name}: source SHA-256 mismatch")
        printed, code, rows = early.pdf_table(path)
        expected_date = date.fromisoformat(receipt["table_week_end"])
        if printed != expected_date or code != "20" + mmwr_week_code(week):
            raise ValueError(f"{path.name}: printed date or native report code mismatch")
        reports[week] = "phac_pdf", contributor_pairs(rows, aliases, week)
    checked_control = False
    for receipt in crosswalk.csv_rows(library.SUBSET / "sources.csv"):
        week = date.fromisoformat(receipt["week_end"])
        status = receipt["status"]
        if status == "index_omits_week":
            continue
        path = library_directory / receipt["table_filename"]
        ending, rows = library.read_table(path.read_bytes())
        if ending != week or library.table_digest(rows) != receipt["table_cells_sha256"]:
            raise ValueError(f"{path.name}: Table 1 date or cell SHA-256 mismatch")
        pairs = contributor_pairs(rows, aliases, week)
        if status == "date_control" and week == CONTROL_WEEK and pairs == reports[week][1]:
            checked_control = True
            continue
        if status != "verified" or week in reports:
            raise ValueError(f"{week}: overlapping archives or inconsistent date control")
        reports[week] = "lac_html", pairs
    expected = {week for week in support.WEEKS if week < crosswalk.FIRST} - support.MISSING_REPORTS
    if not checked_control or set(reports) != expected:
        raise ValueError("early source dates differ from the reconciled PHAC calendar")
    return reports


def count_status(source, pair):
    if source == "missing_report":
        return "missing_report"
    if pair is None:
        return "row_absent"
    tests, detections = pair
    if tests is None:
        return "counts_unavailable"
    if detections > tests:
        return "detections_exceed_tests"
    return "eligible" if tests else "zero_tests"


def audit(pdf_directory, library_directory, snapshot_directory):
    aliases, cohorts = selected_cohorts(snapshot_directory)
    reports = archive_reports(pdf_directory, library_directory, aliases)
    periods, period_ends = support.define_periods(*support.RETROSPECTIVE_CUTOFFS)
    for week in support.WEEKS:
        if week >= crosswalk.FIRST:
            break
        start = week - timedelta(days=6)
        assignment = support.compare_interval(week.year, start, week, periods,
                                              support.RETROSPECTIVE_CUTOFFS[0], period_ends)
        source, pairs = reports.get(week, ("missing_report", {}))
        for province, labels in cohorts.items():
            for label in labels:
                pair = pairs.get(label)
                yield (start, week, assignment["strict_period"] or "unassigned", source, province, label,
                       count_status(source, pair), *(pair or (None, None)))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("pdf_reports", type=Path, help="pinned early PHAC Table 1 PDFs")
    parser.add_argument("library_reports", type=Path, help="captured Library and Archives Canada Table 1 pages")
    parser.add_argument("delphi_snapshot", type=Path, help="pinned Delphi V5 lab CSV directory")
    args = parser.parse_args()
    try:
        rows = list(audit(args.pdf_reports, args.library_reports, args.delphi_snapshot))
    except (OSError, ValueError, KeyError, IndexError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
