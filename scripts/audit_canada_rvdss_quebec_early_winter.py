#!/usr/bin/env python3
"""Verify Quebec winter source coverage and reported influenza laboratory participation."""

import argparse
import csv
from datetime import date, timedelta
from pathlib import Path
import subprocess
import sys

from audit_canada_rvdss_quebec_specimen_weeks import LABS, SUMMARY, audit as audit_later_winter, date_text
from check_canada_rvdss_quebec_2014_15 import RECEIPT as MIDDLE_SOURCES
from check_canada_rvdss_quebec_assays import DATA, csv_rows, parse_counts
from check_japan_preliminary_sentinel_sites import verified_bytes
from compare_canada_rvdss_training_winters import LIBRARY_COUNTS, LIBRARY_SHA, WINDOW_STARTS
from compare_canada_rvdss_winter_timing import AGGREGATE_SHA, EARLY_COUNTS, pinned_rows


EARLY_SOURCES = DATA / "canada-rvdss-quebec-2013-14-sources.csv"
PARTICIPATION_IMAGES = DATA / "canada-rvdss-quebec-influenza-participation-image-rows.csv"
NETWORK_ACTIVITY = DATA / "canada-rvdss-quebec-network-activity.csv"
FIELDS = (
    "week_start", "week_end", "source_pdf", "participation_source",
    "reported_influenza_labs", "listed_influenza_sentinels",
    "early_inspq_rsv_detections", "early_inspq_rsv_tests",
    "early_phac_rsv_detections", "early_phac_rsv_tests", "early_pair_status",
)


def pdf_text(path, page, mode):
    return subprocess.check_output(
        ["pdftotext", mode, "-f", page, "-l", page, str(path), "-"],
        encoding="utf-8",
    )


def verify_network_activity(directory):
    for row in csv_rows(NETWORK_ACTIVITY):
        path = directory / row["filename"]
        verified_bytes(path, row["sha256"])
        content = " ".join(pdf_text(path, row["pdf_page"], "-raw").split())
        reported = f'{row["reported_sentinel_labs"]} laboratoires sentinelles du réseau hospitalier québécois'
        regions = f'{row["reported_health_regions"]} des {row["all_health_regions"]} RSS du Québec'
        statements = (
            reported, regions, "sur une base hebdomadaire", "nombre de tests positifs",
            "volume d’échantillons analysés", "respiratoires de l’ASPC",
        )
        if not all(statement in content for statement in statements):
            raise ValueError(f"{path.name}: annual network description or reporting scope differs")


def early_federal_pairs(dates):
    fields = {"week_start", "week_end", "geography", "tests", "detections", "count_status"}
    pairs = {}
    for path, digest in ((EARLY_COUNTS, AGGREGATE_SHA), (LIBRARY_COUNTS, LIBRARY_SHA)):
        for row in pinned_rows(path, fields, digest):
            end = date.fromisoformat(row["week_end"])
            if row["geography"] != "Quebec" or end not in dates:
                continue
            if (end in pairs or row["count_status"] != "reported"
                    or date.fromisoformat(row["week_start"]) != end - timedelta(days=6)):
                raise ValueError(f"{end}: duplicate, unavailable or misdated original federal pair")
            pairs[end] = parse_counts(f'{row["detections"]}/{row["tests"]}')
    return pairs


def weekly_participation(path, day, mode, images):
    if mode == "image":
        row = images.pop(day.isoformat())
        reports = int(row["reported_influenza_labs"]), int(row["listed_influenza_sentinels"])
    elif mode == "text":
        content = " ".join(pdf_text(path, "2", "-layout").split())
        lab_matches = LABS.findall(content)
        date_matches = SUMMARY.findall(content)
        if len(lab_matches) != 1 or len(date_matches) != 1 or date_matches[0][1] != date_text(day):
            raise ValueError(f"{path.name}: missing influenza participation or wrong printed native Saturday")
        reports = tuple(map(int, lab_matches[0]))
    else:
        raise ValueError(f"{path.name}: unknown participation extraction mode")
    if not 0 < reports[0] <= reports[1]:
        raise ValueError(f"{path.name}: invalid influenza participation")
    return reports


def reconcile(directory):
    verify_network_activity(directory)
    image_rows = csv_rows(PARTICIPATION_IMAGES)
    images = {row["week_end"]: row for row in image_rows}
    if len(images) != len(image_rows):
        raise ValueError("duplicate participation transcription date")

    first, second, third = WINDOW_STARTS
    days = tuple(first + timedelta(weeks=i) for i in range(29))
    federal = early_federal_pairs(set(days))
    early = csv_rows(EARLY_SOURCES)
    if tuple(date.fromisoformat(row["week_end"]) for row in early) != days:
        raise ValueError("2013–14 source ledger does not match the native winter calendar")
    for day, row in zip(days, early, strict=True):
        path = directory / row["filename"]
        verified_bytes(path, row["sha256"])
        reports = weekly_participation(path, day, "image", images)
        pair = parse_counts(f'{row["rsv_detections"]}/{row["rsv_tests"]}')
        if pair[1] <= 0:
            raise ValueError(f"{path.name}: early provincial RSV denominator must be positive")
        other = federal.get(day, (None, None))
        status = {
            (None, None): "federal_issue_unavailable",
            (0, 0): "federal_zero_pair",
        }.get(other, "match" if pair == other else "different")
        yield (day - timedelta(days=6), day, path.name, "image", *reports, *pair, *other, status)

    middle = csv_rows(MIDDLE_SOURCES)
    if tuple(date.fromisoformat(row["week_end"]) for row in middle) != tuple(
        second + timedelta(weeks=i) for i in range(29)
    ):
        raise ValueError("2014–15 source ledger does not match the native winter calendar")
    empty_pairs = (None,) * 5
    for row in middle:
        day = date.fromisoformat(row["week_end"])
        path = directory / row["filename"]
        mode = row["table_mode"]
        reports = (None, None)
        if mode != "unavailable":
            verified_bytes(path, row["sha256"])
            reports = weekly_participation(path, day, mode, images)
        yield (day - timedelta(days=6), day, path.name, mode, *reports, *empty_pairs)
    if images:
        raise ValueError("unused early participation image transcriptions")

    for i, row in enumerate(audit_later_winter(directory)):
        if date.fromisoformat(row["week_end"]) != third + timedelta(weeks=i):
            raise ValueError("2015–16 source ledger does not match the native winter calendar")
        influenza = row["influenza"]
        yield (row["week_start"], row["week_end"], row["source_pdf"], row["source_mode"],
               influenza["labs_reporting"], influenza["labs_listed"], *empty_pairs)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("inspq", type=Path, help="directory containing the pinned weekly PDFs and activity reports")
    args = parser.parse_args()
    try:
        rows = list(reconcile(args.inspq))
    except (OSError, ValueError, KeyError, csv.Error, subprocess.SubprocessError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
