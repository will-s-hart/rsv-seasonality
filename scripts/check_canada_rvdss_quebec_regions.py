#!/usr/bin/env python3
"""Check the individual Quebec sentinel-laboratory regions against group totals."""

import argparse
import csv
from pathlib import Path
import re
import subprocess
import sys

from check_canada_rvdss_quebec_assays import (
    DATA, GEOGRAPHIES, SOURCE_LEDGER, csv_rows, parse_counts, read_inspq_reports, sum_counts,
)


REGION_IMAGES = DATA / "canada-rvdss-quebec-region-image-rows.csv"
REGION_CODES = tuple(f"{number:02d}" for number in range(1, 19))
INFLUENZA_COLUMNS = r"(?:[0-9]+/[0-9]+\s+\([^()]*\)\s+){2}"
RSV_COLUMN = r"([0-9]+/[0-9]+)\s+\([^()]*\)"
REGION_ROW = re.compile(r".+\((0[1-9]|1[0-8])\)\s+" + INFLUENZA_COLUMNS + RSV_COLUMN)
TOTAL_ROW = re.compile(r"Total\s+" + INFLUENZA_COLUMNS + RSV_COLUMN)
FIELDS = ("week_end", "rss", "positive", "tests", "source_pdf", "source_mode")


def text_region_cells(path):
    text = subprocess.check_output(
        ["pdftotext", "-layout", "-f", "2", "-l", "2", str(path), "-"], text=True, encoding="utf-8"
    )
    if "région des laboratoires sentinelles" not in " ".join(text.split()):
        raise ValueError(f"{path.name}: missing sentinel-laboratory geography heading")
    lines = [line.strip() for line in text.splitlines()]
    matches = [match.groups() for line in lines if (match := REGION_ROW.fullmatch(line))]
    if tuple(code for code, _ in matches) != REGION_CODES:
        raise ValueError(f"{path.name}: expected the 18 individual RSS rows in source order")
    printed_total, = (match[1] for line in lines if (match := TOTAL_ROW.fullmatch(line)))
    return [pair for _, pair in matches], printed_total


def reconcile(inspq_directory):
    transcriptions = csv_rows(REGION_IMAGES)
    images = {row["week_end"]: row for row in transcriptions}
    image_weeks = {row["week_end"] for row in csv_rows(SOURCE_LEDGER) if row["table_mode"] == "image"}
    if len(images) != len(transcriptions) or images.keys() != image_weeks:
        raise ValueError("INSPQ regional image transcription dates do not match the source ledger")

    output = []
    for week, pdf, source_mode, _, group_totals in read_inspq_reports(inspq_directory):
        if source_mode == "image":
            image = images[week.isoformat()]
            cells, printed_total = image["rss_pairs"].split(), image["printed_total"]
        else:
            cells, printed_total = text_region_cells(pdf)
        if "-" in cells:
            raise ValueError(f"{pdf.name}: expected numeric RSV pairs including printed zero pairs")
        regions = dict(zip(REGION_CODES, map(parse_counts, cells), strict=True))
        province = sum_counts(regions.values())
        if province != parse_counts(printed_total):
            raise ValueError(f"{pdf.name}: individual RSS pairs do not sum to the page 2 province pair")
        grouped = [sum_counts(regions[code] for code in codes.split()) for _, codes in GEOGRAPHIES[:-1]]
        if [*grouped, province] != group_totals:
            raise ValueError(f"{pdf.name}: page 2 regional sums do not match the page 1 groups and province")
        output.extend((week, code, *pair, pdf.name, source_mode) for code, pair in regions.items())
    return output


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("inspq", type=Path, help="official INSPQ weekly PDFs from the Quebec assay source ledger")
    args = parser.parse_args()
    try:
        rows = reconcile(args.inspq)
    except (OSError, ValueError, KeyError, csv.Error, subprocess.SubprocessError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
