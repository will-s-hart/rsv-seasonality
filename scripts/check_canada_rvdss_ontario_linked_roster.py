#!/usr/bin/env python3
"""Count federal Ontario contributor labels during the linked-cohort overlap."""

import argparse
from collections import Counter
import csv
from datetime import date, timedelta
from hashlib import sha256
import json
from pathlib import Path

import check_canada_rvdss_early_regions as early
import check_canada_rvdss_library_archive as library
from check_canada_rvdss_lab_crosswalk import csv_rows, label_map
from check_surveillance_sources import mmwr_week_code


FIRST, LAST = date(2013, 1, 12), date(2014, 5, 31)
THESIS_SHA256 = "f8c03ae052a3ff33baa3594dbd18f6facd9d4530446a989b3d2f01ba51ed68f1"
HISTORICAL_ALIASES = {
    "C.P.H.L. - Toronto": "cphl toronto", "Kingston": "kingston phl", "Sault Ste. Marie": "sault ste marie phl",
    "Thunder Bay": "thunder bay phl", "Timmins": "timmins phl",
}
QUEBEC_TOTAL = {"Québec", "Province of Québec", "Province of/de Québec"}
ONTARIO_TOTAL = {"Ontario", "Province of Ontario", "Province of/de l'Ontario"}


def read_reports(pdf_dir, library_dir):
    reports = {}
    for receipt in csv_rows(early.SUBSET / "sources.csv"):
        end = date.fromisoformat(receipt["week_end"])
        if not FIRST <= end <= LAST or receipt["source_status"] != "verified":
            continue
        path = pdf_dir / receipt["filename"]
        if sha256(path.read_bytes()).hexdigest() != receipt["sha256"]:
            raise ValueError(f"{path.name}: source SHA-256 mismatch")
        source_date, code, rows = early.pdf_table(path)
        if source_date.isoformat() != receipt["table_week_end"] or code != "20" + mmwr_week_code(end):
            raise ValueError(f"{path.name}: unexpected source date or week code")
        reports[end] = rows

    pdf_count = len(reports)
    for receipt in csv_rows(library.SUBSET / "sources.csv"):
        end = date.fromisoformat(receipt["week_end"])
        if not FIRST <= end <= LAST or receipt["status"] == "index_omits_week":
            continue
        path = library_dir / receipt["table_filename"]
        contents = path.read_bytes()
        if sha256(contents).hexdigest() != receipt["table_sha256"]:
            raise ValueError(f"{path.name}: source SHA-256 mismatch")
        source_date, rows = library.read_table(contents)
        if source_date != end or library.table_digest(rows) != receipt["table_cells_sha256"]:
            raise ValueError(f"{path.name}: unexpected date or Table 1 digest")
        reports.setdefault(end, rows)
    return reports, pdf_count


def summarize_roster(reports, aliases):
    labels, tested = Counter(), Counter()
    source_labels = {}
    for day, rows in sorted(reports.items()):
        headings = ["".join((cell or "").casefold().replace(".", "").split()) for cell in rows[0]]
        test_column = headings.index("rsvtest")
        names = [early.normalized(row[0] or "") for row in rows]
        quebec, = [i for i, name in enumerate(names) if name in QUEBEC_TOTAL]
        ontario, = [i for i, name in enumerate(names) if name in ONTARIO_TOTAL]
        roster = set()
        for i in range(quebec + 1, ontario):
            raw = names[i]
            canonical = aliases.get(raw, raw)
            if not raw or canonical in roster:
                raise ValueError(f"{day}: empty or duplicate Ontario contributor label")
            roster.add(canonical)
            labels[canonical] += 1
            source_labels.setdefault(canonical, set()).add(raw)
            value = early.normalized(rows[i][test_column] or "")
            tested[canonical] += value.isdecimal() and int(value) > 0
    return [{"contributor": key, "printed_source_labels": sorted(source_labels[key]),
             "listed_weeks": labels[key], "positive_test_weeks": tested[key]} for key in sorted(labels)]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("thesis", type=Path, help="Buchan's Ontario source-methods thesis")
    parser.add_argument("phac_pdfs", type=Path, help="original PHAC Table 1 reports")
    parser.add_argument("phac_library", type=Path, help="pinned Library and Archives Canada Table 1 captures")
    args = parser.parse_args()
    try:
        if sha256(args.thesis.read_bytes()).hexdigest() != THESIS_SHA256:
            raise ValueError("Ontario cohort thesis SHA-256 mismatch")
        reports, pdf_count = read_reports(args.phac_pdfs, args.phac_library)
        aliases, _ = label_map()
        aliases.update(HISTORICAL_ALIASES)
        expected = {FIRST + timedelta(days=offset) for offset in range(0, (LAST - FIRST).days + 1, 7)}
        result = {"thesis_sha256": THESIS_SHA256, "expected_weeks": len(expected), "direct_pdfs": pdf_count,
                  "additional_archived_tables": len(reports) - pdf_count,
                  "missing_weeks": [day.isoformat() for day in sorted(expected - reports.keys())],
                  "ontario_rows": summarize_roster(reports, aliases)}
    except (OSError, ValueError, KeyError, IndexError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(result, indent=2, ensure_ascii=False))


if __name__ == "__main__":
    main()
