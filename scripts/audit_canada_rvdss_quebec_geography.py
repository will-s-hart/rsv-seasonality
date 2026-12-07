#!/usr/bin/env python3
"""Compare published Quebec influenza positives by lab and residence geography."""

import argparse
import csv
from pathlib import Path
import re
import subprocess
import sys

from check_canada_rvdss_quebec_assays import DATA, csv_rows, read_inspq_reports
from check_canada_rvdss_quebec_regions import REGION_CODES


IMAGE_ROWS = DATA / "canada-rvdss-quebec-influenza-geography-image-rows.csv"
VIRUSES = ("A", "B")
RESIDENCE_CODES = (*REGION_CODES, "Hors-Québec", "Inconnu")
LAB_ROW = re.compile(
    r"(?:.*\((0[1-9]|1[0-8])\)|(Total))\s+"
    r"(\d+)/\d+\s+\([^()]*\)\s+(\d+)/\d+\s+\([^()]*\)\s+\d+/\d+\s+\([^()]*\)"
)
RESIDENCE_ROW = re.compile(
    r"(?:.*\((0[1-9]|1[0-8])\)|(Hors-Québec|Inconnu|Total))\s+"
    r"(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)"
)


def read_page(path, page, heading, pattern, codes):
    content = subprocess.check_output(
        ["pdftotext", "-layout", "-f", str(page), "-l", str(page), str(path), "-"],
        text=True,
        encoding="utf-8",
    )
    if heading not in " ".join(content.split()):
        raise ValueError(f"{path.name}: unexpected geography heading on page {page}")
    rows = {}
    for line in content.splitlines():
        match = pattern.fullmatch(line.strip())
        if match is None:
            continue
        code, label, *values = match.groups()
        key = code or label
        if key in rows:
            raise ValueError(f"{path.name}: duplicate geography on page {page}")
        counts = [int(value) for value in values]
        if page == 2:
            rows[key] = counts
        else:
            rows[key] = (counts[3], counts[7])
    if tuple(rows) != (*codes, "Total"):
        raise ValueError(f"{path.name}: unexpected geography codes on page {page}")
    return rows


def text_counts(pdf):
    lab = read_page(pdf, 2, "région des laboratoires sentinelles", LAB_ROW, REGION_CODES)
    residence = read_page(pdf, 3, "région de résidence des cas positifs", RESIDENCE_ROW, RESIDENCE_CODES)
    for index in range(len(VIRUSES)):
        yield (
            [lab[region][index] for region in REGION_CODES],
            lab["Total"][index],
            [residence[region][index] for region in RESIDENCE_CODES],
            residence["Total"][index],
        )


def image_counts(transcriptions, week):
    for virus in VIRUSES:
        row = transcriptions.pop((week, virus))
        yield (
            list(map(int, row["lab_regions_01_to_18"].split())),
            int(row["lab_total"]),
            list(map(int, row["resident_regions_01_to_18_then_outside_unknown"].split())),
            int(row["resident_total"]),
        )


def audit(directory):
    records = csv_rows(IMAGE_ROWS)
    transcriptions = {(row["week_end"], row["virus"]): row for row in records}
    if len(records) != len(transcriptions):
        raise ValueError("duplicate influenza geography image rows")
    for week, pdf, mode, _, _ in read_inspq_reports(directory):
        counts = image_counts(transcriptions, week.isoformat()) if mode == "image" else text_counts(pdf)
        for virus, (lab, lab_total, residence, residence_total) in zip(VIRUSES, counts, strict=True):
            if (len(lab) != len(REGION_CODES) or len(residence) != len(RESIDENCE_CODES)
                    or sum(lab) != lab_total or sum(residence) != residence_total):
                raise ValueError(f"{pdf.name}: {virus} geography does not sum to its printed total")
            yield from (
                (week, virus, region, observed_lab, observed_residence, pdf.name, mode)
                for region, observed_lab, observed_residence in zip(
                    RESIDENCE_CODES, [*lab, 0, 0], residence, strict=True
                )
            )
    if transcriptions:
        raise ValueError("unused influenza geography image rows")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("inspq", type=Path, help="official INSPQ weekly PDFs from the Quebec assay source ledger")
    args = parser.parse_args()
    try:
        rows = list(audit(args.inspq))
    except (OSError, ValueError, KeyError, csv.Error, subprocess.SubprocessError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(("week_end", "influenza_type", "region", "lab_positives", "resident_positives", "source_pdf", "source_mode"))
    writer.writerows(rows)


if __name__ == "__main__":
    main()
