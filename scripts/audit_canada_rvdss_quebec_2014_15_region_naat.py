#!/usr/bin/env python3
"""Reconcile and bound Quebec RSV assay counts by lab region in winter 2014–15."""

import argparse
import csv
from datetime import date
from pathlib import Path
import re
import subprocess
import sys
from xml.etree import ElementTree

from audit_canada_rvdss_quebec_2014_15_groups import TRANSCRIPTIONS
from audit_canada_rvdss_quebec_region_naat import marginal_bounds
from check_canada_rvdss_quebec_2014_15 import RECEIPT, WEEKS, provincial_pairs
from check_canada_rvdss_quebec_assays import DATA, GEOGRAPHIES, checked_inspq_counts, csv_rows, parse_counts, sum_counts
from check_canada_rvdss_quebec_regions import REGION_CODES


IMAGE_ROWS = DATA / "canada-rvdss-quebec-2014-15-region-image-rows.csv"
REGION_LABEL = re.compile(r"\((0[1-9]|1[0-8])\)")
COUNT_PAIR = re.compile(r"[0-9]+/[0-9]+")
FIELDS = (
    "week_end", "rss", "source_pdf", "source_mode", "region_all_assay_positive", "region_all_assay_tests",
    "group_naat_status", "region_naat_positive_min", "region_naat_positive_max",
    "region_naat_tests_min", "region_naat_tests_max",
)


def text_regions(pdf):
    output = subprocess.check_output(["pdftotext", "-bbox", "-f", "2", "-l", "2", str(pdf), "-"])
    words = [
        (word.text, float(word.attrib["xMin"]), float(word.attrib["yMin"]))
        for word in ElementTree.fromstring(output).findall(".//{*}word")
    ]
    headings = [y for word, _, y in words if word == "(information"]
    if len(headings) != 1:
        raise ValueError(f"{pdf.name}: expected one heading for the next section on page 2")
    table = [(word, x, y) for word, x, y in words if y < headings[0]]
    labels = sorted((y, match[1]) for word, _, y in table if (match := REGION_LABEL.fullmatch(word)))
    pairs = sorted((x, y, word) for word, x, y in table if COUNT_PAIR.fullmatch(word))

    # Some labels and percentages wrap in the printed table. Identify the three
    # disjoint count columns by position, then read the rightmost one top to bottom.
    column_size = len(REGION_CODES) + 1
    if (tuple(code for _, code in labels) != REGION_CODES or len(pairs) != 3 * column_size
            or not all(pairs[i - 1][0] < pairs[i][0] for i in (column_size, 2 * column_size))):
        raise ValueError(f"{pdf.name}: unexpected page 2 laboratory regions or aligned count columns")
    return [word for _, _, word in sorted(pairs[-column_size:], key=lambda pair: pair[1])]


def week_bounds(pdf, pairs, methods, totals):
    regions = dict(zip(REGION_CODES, map(parse_counts, pairs[:-1]), strict=True))
    province = parse_counts(pairs[-1])
    if province != sum_counts(regions.values()) or province != totals[-1]:
        raise ValueError(f"{pdf.name}: page 2 province counts do not reconcile to both pages")
    output = {}
    for (_, codes), assays, (group_positive, group_tests) in zip(GEOGRAPHIES[:-1], methods[:-1], totals[:-1], strict=True):
        group_regions = codes.split()
        if sum_counts(regions[code] for code in group_regions) != (group_positive, group_tests):
            raise ValueError(f"{pdf.name}: page 2 region counts do not reconcile to the group for RSS {codes}")
        naat_positive, naat_tests = assays[2]
        status = "printed_dash" if naat_tests is None else "numeric"
        naat_positive, naat_tests = naat_positive or 0, naat_tests or 0
        for code in group_regions:
            positive, tests = regions[code]
            pos_min, pos_max = marginal_bounds(positive, group_positive, naat_positive)
            neg_min, neg_max = marginal_bounds(tests - positive, group_tests - group_positive, naat_tests - naat_positive)
            output[code] = positive, tests, status, pos_min, pos_max, pos_min + neg_min, pos_max + neg_max
    return output


def audit(directory):
    sources = csv_rows(RECEIPT)
    if tuple(date.fromisoformat(row["week_end"]) for row in sources) != WEEKS:
        raise ValueError("provincial issues differ from the native 29-week calendar")
    groups = csv_rows(TRANSCRIPTIONS)
    if [row["week_end"] for row in groups] != [row["week_end"] for row in sources if row["table_mode"] != "unavailable"]:
        raise ValueError("page 1 group transcriptions differ from the available issues")
    scans = csv_rows(IMAGE_ROWS)
    if [row["week_end"] for row in scans] != [row["week_end"] for row in sources if row["table_mode"] == "image"]:
        raise ValueError("page 2 regional transcriptions differ from the image issues")

    by_week = {row["week_end"]: row for row in groups}
    images = {row["week_end"]: row for row in scans}
    for receipt in sources:
        key, filename, mode = receipt["week_end"], receipt["filename"], receipt["table_mode"]
        province = provincial_pairs(directory, receipt)
        if mode == "unavailable":
            yield from ((key, code, filename, mode, *([None] * 7)) for code in REGION_CODES)
            continue
        regional_file = directory / filename
        row = by_week[key]
        methods, totals = checked_inspq_counts(row["assay_counts"].split(), row["printed_totals"].split())
        if (*methods[-1], totals[-1]) != province:
            raise ValueError(f"{filename}: the group transcription differs from the pinned province pairs")
        scan = images.get(key)
        pairs = [*scan["rss_pairs"].split(), scan["printed_total"]] if scan else text_regions(regional_file)
        if len(pairs) != len(REGION_CODES) + 1 or any(not COUNT_PAIR.fullmatch(pair) for pair in pairs):
            raise ValueError(f"{filename}: expected 18 numeric regional pairs and their printed total")
        bounds = week_bounds(regional_file, pairs, methods, totals)
        yield from ((key, code, filename, mode, *bounds[code]) for code in REGION_CODES)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("inspq", type=Path, help="the 28 verified original INSPQ weekly PDFs")
    args = parser.parse_args()
    try:
        rows = list(audit(args.inspq))
    except (OSError, ValueError, KeyError, IndexError, csv.Error, subprocess.SubprocessError, ElementTree.ParseError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
