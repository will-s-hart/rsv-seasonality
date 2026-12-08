#!/usr/bin/env python3
"""Record Quebec's influenza collection timing and published influenza/RSV test coverage."""

import argparse
import csv
from datetime import timedelta
import json
from pathlib import Path
import re
import subprocess

from audit_canada_rvdss_quebec_geography import IMAGE_ROWS as GEOGRAPHY_IMAGES
from check_canada_rvdss_quebec_assays import DATA, MONTHS, csv_rows, parse_counts, read_inspq_reports
from check_canada_rvdss_quebec_regions import REGION_IMAGES as RSV_IMAGES, REGION_CODES


SPECIMEN_IMAGES = DATA / "canada-rvdss-quebec-specimen-image-rows.csv"
REGIONAL_ROW = re.compile(
    r"(?:.*\((0[1-9]|1[0-8])\)|(Total))\s+"
    + r"(\d+/\d+)\s+\([^()]*\)\s*" * 3
)
LABS = re.compile(r"TOTAL \((\d+) laboratoires sur les (\d+) laboratoires sentinelles\)")
SUMMARY = re.compile(
    r"(\d+/\d+) résultat\(s\) positif\(s\) \([^)]*\) répertorié\(s\) pendant la "
    r"semaine \d{2}-\d{2} se terminant le (\d{2} \w+ \d{4})\."
)
COLLECTION = re.compile(
    r"Pour le\(s\) cas positif\(s\), (?:aucun prélèvement fait|(\d+) prélèvement\(s\) fait\(s\)) "
    r"avant le (\d{2} \w+)\s*, les autres cas \(n=(\d+)\) ont été prélevés dans la semaine du (\d{2} \w+ \d{4})\."
)


def date_text(day):
    return f"{day.day:02d} {MONTHS[day.month - 1].lower()} {day.year}"


def text_counts(path, start, end):
    content = subprocess.check_output(
        ["pdftotext", "-layout", "-f", "2", "-l", "2", str(path), "-"],
        text=True, encoding="utf-8",
    )
    compact = " ".join(content.split())
    if "région des laboratoires sentinelles" not in compact:
        raise ValueError(f"{path.name}: missing laboratory-region heading")
    rows = []
    for line in content.splitlines():
        match = REGIONAL_ROW.fullmatch(line.strip())
        if match is not None:
            code, total, *counts = match.groups()
            rows.append((code or total, [parse_counts(count) for count in counts]))
    if tuple(code for code, _ in rows) != (*REGION_CODES, "Total"):
        raise ValueError(f"{path.name}: unexpected laboratory-region rows")
    labs, = LABS.findall(compact)
    report, = SUMMARY.findall(compact)
    collection, = COLLECTION.findall(compact)
    prior = int(collection[0] or 0)
    same_week = int(collection[2])
    if (report[1] != date_text(end) or collection[1] != date_text(start).rsplit(" ", 1)[0]
            or collection[3] != date_text(start)):
        raise ValueError(f"{path.name}: reporting or specimen week dates disagree")
    return list(zip(*(pairs for _, pairs in rows), strict=True)), *map(int, labs), *parse_counts(report[0]), prior, same_week


def image_counts(specimen, flu, rsv):
    flu_pairs = []
    for virus in ("A", "B"):
        counts = flu[virus]
        positives = [*map(int, counts["lab_regions_01_to_18"].split()), int(counts["lab_total"])]
        denominators = map(int, specimen[f"influenza_{virus.lower()}_region_tests_and_total"].split())
        flu_pairs.append(list(zip(positives, denominators, strict=True)))
    rsv_pairs = [parse_counts(pair) for pair in (*rsv["rss_pairs"].split(), rsv["printed_total"])]
    fields = ("labs_reporting", "labs_listed", "reported_positives", "reported_tests",
              "earlier_collections", "same_week_collections")
    return [*flu_pairs, rsv_pairs], *(int(specimen[field]) for field in fields)


def audit(directory):
    specimens = {row["week_end"]: row for row in csv_rows(SPECIMEN_IMAGES)}
    influenza = {(row["week_end"], row["virus"]): row for row in csv_rows(GEOGRAPHY_IMAGES)}
    rsv = {row["week_end"]: row for row in csv_rows(RSV_IMAGES)}
    for week, pdf, mode, _, totals in read_inspq_reports(directory):
        start = week - timedelta(days=6)
        key = week.isoformat()
        if mode == "image":
            flu = {virus: influenza.pop((key, virus)) for virus in ("A", "B")}
            checked = image_counts(specimens.pop(key), flu, rsv.pop(key))
        else:
            checked = text_counts(pdf, start, week)
        columns, reporting, listed, reported_positive, reported_tests, earlier, same_week = checked
        if (any(len(pairs) != len(REGION_CODES) + 1 or any(p > n for p, n in pairs)
                or tuple(map(sum, zip(*pairs[:-1], strict=True))) != pairs[-1] for pairs in columns)
                or columns[-1][-1] != totals[-1]
                or earlier + same_week != reported_positive
                or sum(pairs[-1][0] for pairs in columns[:2]) != reported_positive
                or not 0 < reporting <= listed or reported_positive > reported_tests):
            raise ValueError(f"{pdf.name}: page 2 totals, collection counts, or lab participation disagree")
        yield {
            "week_start": start.isoformat(), "week_end": key,
            "source_pdf": pdf.name, "source_mode": mode,
            "influenza": {
                "labs_reporting": reporting, "labs_listed": listed,
                "reported_positive_results": reported_positive, "reported_tests": reported_tests,
                "earlier_collections": earlier, "same_week_collections": same_week,
            },
            "tests_by_lab_region": {
                region: dict(zip(("influenza_a", "influenza_b", "rsv"), (pair[1] for pair in pairs), strict=True))
                for region, pairs in zip((*REGION_CODES, "Total"), zip(*columns, strict=True), strict=True)
            },
        }
    if specimens or influenza or rsv:
        raise ValueError("unused INSPQ image rows")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("inspq", type=Path, help="pinned official INSPQ weekly report directory")
    args = parser.parse_args()
    try:
        rows = list(audit(args.inspq))
    except (OSError, ValueError, KeyError, csv.Error, subprocess.SubprocessError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(rows, ensure_ascii=False, separators=(",", ":")))


if __name__ == "__main__":
    main()
