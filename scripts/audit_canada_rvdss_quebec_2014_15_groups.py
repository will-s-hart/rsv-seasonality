#!/usr/bin/env python3
"""Verify Quebec reporting-group assay counts on the 2014–15 winter calendar."""

import argparse
import csv
from datetime import date
from pathlib import Path
import subprocess
import sys

from audit_canada_rvdss_early_cohorts import contributor_pairs
import check_canada_rvdss_early_regions as early
import check_canada_rvdss_library_archive as library
from check_canada_rvdss_quebec_2014_15 import EMPTY_PAIR, RECEIPT, WEEKS, federal_pairs, provincial_pairs
from check_canada_rvdss_quebec_assays import DATA, FIELDS, GEOGRAPHIES, checked_inspq_counts, csv_rows
from check_japan_preliminary_sentinel_sites import verified_bytes
from check_surveillance_sources import mmwr_week_code


TRANSCRIPTIONS = DATA / "canada-rvdss-quebec-2014-15-assay-group-rows.csv"
PROVINCE = GEOGRAPHIES[-1][0]
NAMES = {name: name for name, _ in GEOGRAPHIES}
NAMES.update({"Province of/de Québec": PROVINCE, "Québec": PROVINCE})
OUTPUT_FIELDS = (*FIELDS, "inspq_status", "phac_status")


def federal_reports(pdf_directory, library_directory):
    reports = {}
    for receipt in csv_rows(early.SUBSET / "sources.csv"):
        week = date.fromisoformat(receipt["week_end"])
        if week not in WEEKS or receipt["source_status"] != "verified":
            continue
        path = pdf_directory / receipt["filename"]
        verified_bytes(path, receipt["sha256"])
        printed, code, rows = early.pdf_table(path)
        if printed != week or code != "20" + mmwr_week_code(week) or week in reports:
            raise ValueError(f"{path.name}: unexpected federal date, code or duplicate issue")
        reports[week] = contributor_pairs(rows, NAMES, week)

    for receipt in csv_rows(library.SUBSET / "sources.csv"):
        week = date.fromisoformat(receipt["week_end"])
        if week not in WEEKS or receipt["status"] != "verified":
            continue
        path = library_directory / receipt["table_filename"]
        printed, rows = library.read_table(path.read_bytes())
        if printed != week or library.table_digest(rows) != receipt["table_cells_sha256"] or week in reports:
            raise ValueError(f"{path.name}: unexpected federal date, cell digest or duplicate issue")
        reports[week] = contributor_pairs(rows, NAMES, week)

    expected = federal_pairs()
    if reports.keys() != expected.keys():
        raise ValueError("original federal dates differ from the provincial archive")
    for week, pairs in reports.items():
        if pairs.keys() != {name for name, _ in GEOGRAPHIES} or pairs[PROVINCE][::-1] != expected[week]:
            raise ValueError(f"{week}: federal reporting groups or province pair differs")
    return reports


def reconcile(inspq_directory, federal_pdf_directory, federal_library_directory):
    sources = csv_rows(RECEIPT)
    if tuple(date.fromisoformat(row["week_end"]) for row in sources) != WEEKS:
        raise ValueError("provincial issues differ from the native 29-week calendar")
    transcriptions = csv_rows(TRANSCRIPTIONS)
    expected_dates = [row["week_end"] for row in sources if row["table_mode"] != "unavailable"]
    if [row["week_end"] for row in transcriptions] != expected_dates:
        raise ValueError("group transcriptions differ from the available provincial issues")
    by_week = {row["week_end"]: row for row in transcriptions}
    federal = federal_reports(federal_pdf_directory, federal_library_directory)
    for week, receipt in zip(WEEKS, sources, strict=True):
        province = provincial_pairs(inspq_directory, receipt)
        mode = receipt["table_mode"]
        if mode == "unavailable":
            assays = [(EMPTY_PAIR,) * 3] * len(GEOGRAPHIES)
            totals = [EMPTY_PAIR] * len(GEOGRAPHIES)
        else:
            row = by_week[receipt["week_end"]]
            assays, totals = checked_inspq_counts(row["assay_counts"].split(), row["printed_totals"].split())
            if (*assays[-1], totals[-1]) != province:
                raise ValueError(f"{week}: the group transcription differs from the pinned province assay pairs")
        for (name, codes), methods, total in zip(GEOGRAPHIES, assays, totals, strict=True):
            tests, positives = federal.get(week, {}).get(name, EMPTY_PAIR)
            phac_pair = positives, tests
            has_both = phac_pair != EMPTY_PAIR and total != EMPTY_PAIR
            yield (week, name, codes, *(count for pair in methods for count in pair), *total, *phac_pair,
                   int(phac_pair == total) if has_both else None, mode,
                   "unavailable" if week not in federal else "reported")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("inspq", type=Path, help="28 original 2014–15 INSPQ PDFs in the province receipt")
    parser.add_argument("federal_pdf", type=Path, help="original PHAC PDFs named in the early source ledger")
    parser.add_argument("federal_library", type=Path, help="original Library and Archives Canada HTML capture")
    args = parser.parse_args()
    try:
        rows = list(reconcile(args.inspq, args.federal_pdf, args.federal_library))
    except (OSError, ValueError, KeyError, IndexError, csv.Error, subprocess.SubprocessError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(OUTPUT_FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
