#!/usr/bin/env python3
"""Reconcile INSPQ RSV assay counts to PHAC labels on one common winter."""

import argparse
import csv
from datetime import date, timedelta
from hashlib import sha256
from pathlib import Path
import re
import subprocess
import sys

from check_surveillance_sources import mmwr_week_code


DATA = Path(__file__).resolve().parents[1] / "data"
SOURCE_LEDGER = DATA / "canada-rvdss-quebec-assay-sources.csv"
IMAGE_ROWS = DATA / "canada-rvdss-quebec-assay-image-rows.csv"
PHAC_LEDGER = DATA / "pilots" / "canada-rvdss-early" / "sources.csv"
FIRST = date(2015, 10, 10)
WEEKS = tuple(FIRST + timedelta(weeks=offset) for offset in range(29))
MONTHS = ("JANVIER", "FÉVRIER", "MARS", "AVRIL", "MAI", "JUIN", "JUILLET", "AOÛT",
          "SEPTEMBRE", "OCTOBRE", "NOVEMBRE", "DÉCEMBRE")
GEOGRAPHIES = (
    ("Région Nord-Est", "01 02 09 10 11 17 18"),
    ("Québec-Chaudière-Appalaches", "03 12"),
    ("Centre-du-Québec", "04 05 14"),
    ("Montréal-Laval", "06 13"),
    ("Ouest du Québec", "07 08 15"),
    ("Montérégie", "16"),
    ("Province of Québec", ""),
)
RSV_COUNTS = re.compile(r"([0-9]+)/([0-9]+)")
FIELDS = (
    "week_end", "phac_label", "quebec_health_region_codes", "culture_positive", "culture_tests",
    "antigen_positive", "antigen_tests", "naat_positive", "naat_tests", "inspq_positive", "inspq_tests",
    "phac_positive", "phac_tests", "count_pair_matches",
)


def csv_rows(path):
    with path.open(encoding="utf-8", newline="") as stream:
        return list(csv.DictReader(stream, strict=True))


def parse_counts(cell):
    if cell == "-":
        return None, None
    match = RSV_COUNTS.fullmatch(cell)
    if match is None:
        raise ValueError(f"invalid INSPQ count pair {cell!r}")
    positives, tests = map(int, match.groups())
    if positives > tests:
        raise ValueError(f"INSPQ detections exceed tests in {cell!r}")
    return positives, tests


def sum_counts(pairs):
    return tuple(sum(value for value in column if value is not None) for column in zip(*pairs))


def checked_inspq_counts(method_cells, total_cells):
    if len(method_cells) != 21 or len(total_cells) != 7 or "-" in total_cells:
        raise ValueError("expected seven INSPQ groups with three assays and one numeric total each")
    by_assay = [parse_counts(cell) for cell in method_cells]
    totals = [parse_counts(cell) for cell in total_cells]
    groups = [by_assay[index:index + 3] for index in range(0, 21, 3)]
    if [sum_counts(group) for group in groups] != totals:
        raise ValueError("INSPQ assay counts disagree with a printed group total")
    province_by_assay = [sum_counts([pair]) for pair in groups[-1]]
    if (sum_counts(totals[:-1]) != totals[-1]
            or [sum_counts(pairs) for pairs in zip(*groups[:-1])] != province_by_assay):
        raise ValueError("INSPQ group counts disagree with the printed province counts")
    return groups, totals


def text_cells(path, week):
    text = subprocess.check_output(
        ["pdftotext", "-layout", "-f", "1", "-l", "1", str(path), "-"], text=True, encoding="utf-8"
    )
    lines = [line.strip() for line in text.splitlines()]
    heading = f"se terminant le {week.day:02d} {MONTHS[week.month - 1]} {week.year}"
    rss = "RSS " + " ".join(codes.replace(" ", ", ") for _, codes in GEOGRAPHIES[:-1])
    assay_header = "Virus" + " C Ag TAAN" * 7
    compact = {" ".join(line.split()) for line in lines}
    if (not any(heading in line for line in compact) or rss not in compact or assay_header not in compact
            or not any("région d'origine des laboratoires sentinelles" in line for line in compact)):
        raise ValueError(f"{path.name}: unexpected INSPQ reporting date, regions or assays")
    total_index, = (index for index, line in enumerate(lines) if line.startswith("syncytial "))
    method_cells = lines[total_index - 2].split()
    if method_cells[0] != "virus" or lines[total_index - 1] != "respiratoire":
        raise ValueError(f"{path.name}: unexpected INSPQ RSV row layout")
    return method_cells[1:], lines[total_index].split()[1:]


def phac_counts(directory, record, week):
    from check_canada_rvdss_early_regions import html_table

    path = directory / record["filename"]
    ending, code, table = html_table(path, path.read_bytes(), record["table1_sha256"])
    if ending != week or code != "20" + mmwr_week_code(week):
        raise ValueError(f"{path.name}: PHAC Table 1 date or report code mismatch")
    return phac_table_counts(table, path.name)


def phac_table_counts(table, source):
    headings = [cell.casefold().replace(".", "") for cell in table[0]]
    test_index = headings.index("rsv test")
    positive_index = headings.index("rsv pos")
    counts = {}
    names = {name for name, _ in GEOGRAPHIES}
    for row in table[1:]:
        if not row or row[0] not in names:
            continue
        name = row[0]
        if name in counts or any(not row[index].isdecimal() for index in (positive_index, test_index)):
            raise ValueError(f"{source}: duplicate or unavailable PHAC counts for {name}")
        counts[name] = int(row[positive_index]), int(row[test_index])
    if counts.keys() != names:
        raise ValueError(f"{source}: missing PHAC reporting geography")
    return counts


def read_inspq_reports(inspq_directory, *, weeks=WEEKS, source_ledger=SOURCE_LEDGER, image_rows=IMAGE_ROWS):
    sources = csv_rows(source_ledger)
    if tuple(date.fromisoformat(record["week_end"]) for record in sources) != weeks:
        raise ValueError(f"INSPQ source ledger does not cover the {len(weeks)} expected Saturdays")
    transcriptions = csv_rows(image_rows)
    images = {row["week_end"]: row for row in transcriptions}
    if (len(images) != len(transcriptions)
            or images.keys() != {row["week_end"] for row in sources if row["table_mode"] == "image"}):
        raise ValueError("INSPQ image transcription dates do not match the source ledger")
    for week, receipt in zip(weeks, sources, strict=True):
        key = week.isoformat()
        pdf = inspq_directory / receipt["filename"]
        if sha256(pdf.read_bytes()).hexdigest() != receipt["sha256"]:
            raise ValueError(f"{pdf.name}: INSPQ source SHA-256 mismatch")
        if key in images:
            method_cells = images[key]["assay_counts"].split()
            total_cells = images[key]["printed_totals"].split()
        elif receipt["table_mode"] == "text":
            method_cells, total_cells = text_cells(pdf, week)
        else:
            raise ValueError(f"{pdf.name}: unexpected INSPQ table mode {receipt['table_mode']!r}")
        methods, totals = checked_inspq_counts(method_cells, total_cells)
        yield week, pdf, receipt["table_mode"], methods, totals


def reconcile(inspq_directory, phac_directory, *, weeks=WEEKS, source_ledger=SOURCE_LEDGER, image_rows=IMAGE_ROWS):
    phac_sources = {row["week_end"]: row for row in csv_rows(PHAC_LEDGER)}
    output = []
    for week, _, _, methods, totals in read_inspq_reports(
        inspq_directory, weeks=weeks, source_ledger=source_ledger, image_rows=image_rows,
    ):
        phac = phac_counts(phac_directory, phac_sources[week.isoformat()], week)
        for (name, codes), assays, total in zip(GEOGRAPHIES, methods, totals):
            output.append((week, name, codes, *(value for pair in assays for value in pair),
                           *total, *phac[name], int(phac[name] == total)))
    return output


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("inspq", type=Path, help="official INSPQ weekly PDFs from the source ledger")
    parser.add_argument("phac", type=Path, help="original PHAC weekly HTML files named by the early source ledger")
    args = parser.parse_args()
    try:
        rows = reconcile(args.inspq, args.phac)
    except (OSError, ValueError, KeyError, IndexError, ImportError, csv.Error, subprocess.SubprocessError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
