#!/usr/bin/env python3
"""Trace Quebec 2016–17 RSV revisions across the original PHAC issues."""

import argparse
import csv
from datetime import date, timedelta
from hashlib import sha256
import json
from pathlib import Path

from lxml import html

from audit_canada_rvdss_2016_17_figure_vintages import FIGURE_HEADERS, FIGURE_TITLE, detection_bounds
from audit_canada_rvdss_quebec_2016_17_province import SEASON
from audit_canada_rvdss_quebec_cumulative import GROUPS, PROVINCE, check_group_totals
from check_canada_rvdss_early_regions import html_table, normalized
from check_canada_rvdss_ontario_vintages import cumulative_rows
from check_canada_rvdss_quebec_assays import DATA, PHAC_LEDGER, csv_rows, phac_table_counts, sum_counts
from check_surveillance_sources import mmwr_week_code


REVISION_PINS = DATA / "canada-rvdss-quebec-2016-17-federal-revision-sources.csv"
SEASON_START = SEASON[0] - timedelta(days=6)
FIGURE_TITLES = (FIGURE_TITLE, FIGURE_TITLE.replace("RSV", "Respiratory syncytial virus (RSV)"))


def quebec_figure(document, contents_pin, path, weeks):
    table, = (
        table for table in document.xpath("//table[./caption]")
        if normalized(table.xpath("string(./caption)")) in FIGURE_TITLES
    )
    content = html.tostring(table, encoding="utf-8", with_tail=False)
    if sha256(content).hexdigest() != contents_pin:
        raise ValueError(f"{path.name}: RSV figure table SHA-256 mismatch")
    headers = [normalized(cell.text_content()) for cell in table.xpath("./thead/tr/th")]
    if headers[:3] == ["Week", "Week end", "Can Tests"]:
        headers[1:3] = ["Week End", "Canada Tests"]
    if tuple(headers) != FIGURE_HEADERS:
        raise ValueError(f"{path.name}: unexpected RSV figure columns")
    tests_column = headers.index("QC Tests")
    rows = []
    for week, row in zip(weeks, table.xpath("./tbody/tr"), strict=True):
        cells = [normalized(cell.text_content()) for cell in row.xpath("./td")]
        if len(cells) != len(headers) or int(cells[0]) != int(mmwr_week_code(week)[2:]):
            raise ValueError(f"{path.name}: RSV figure rows disagree with the complete issue calendar")
        tests_text, percent = cells[tests_column:tests_column + 2]
        if not tests_text.isdecimal():
            raise ValueError(f"{path.name}: missing Quebec figure denominator for {week}")
        tests = int(tests_text)
        low, high = detection_bounds(tests, percent)
        rows.append({
            "week_end": week.isoformat(),
            "printed_week_end": date.fromisoformat(cells[1]).isoformat(),
            "tests": tests,
            "printed_positivity_percent": percent,
            "detections_min": low,
            "detections_max": high,
        })
    return rows


def count_pairs(rows, week, table):
    # Nine cumulative editions print this bilingual province label.
    canonical = [[PROVINCE, *row[1:]] if row and row[0] == "Province of/de Québec" else row for row in rows]
    pairs = phac_table_counts(canonical, f"{week} {table}")
    check_group_totals(week, table, pairs)
    return pairs


def audit(directory):
    weekly_pins = {row["week_end"]: row for row in csv_rows(PHAC_LEDGER)}
    pins = csv_rows(REVISION_PINS)
    if [row["week_end"] for row in pins] != [week.isoformat() for week in SEASON]:
        raise ValueError("PHAC revision pins must cover all 52 native weeks")
    previous = dict.fromkeys((*GROUPS, PROVINCE), (0, 0))
    issues = []
    for index, (week, pin) in enumerate(zip(SEASON, pins, strict=True)):
        original = weekly_pins[pin["week_end"]]
        path = directory / original["filename"]
        contents = path.read_bytes()
        ending, code, raw_weekly = html_table(path, contents, original["table1_sha256"])
        if ending != week or code != "20" + mmwr_week_code(week):
            raise ValueError(f"{path.name}: Table 1 date or report code mismatch")
        weekly = count_pairs(raw_weekly, week, "Table 1")
        raw_cumulative = cumulative_rows(path, contents, pin["table2_sha256"], week, season_start=SEASON_START)
        cumulative = count_pairs(raw_cumulative, week, "Table 2")
        net = {}
        for group in (*GROUPS, PROVINCE):
            new_pos, new_tests = cumulative[group]
            old_pos, old_tests = previous[group]
            week_pos, week_tests = weekly[group]
            net[group] = {"detections": new_pos - old_pos - week_pos, "tests": new_tests - old_tests - week_tests}
        document = html.fromstring(contents, parser=html.HTMLParser(encoding="utf-8"))
        figure = quebec_figure(document, pin["figure_sha256"], path, SEASON[:index + 1])
        complete = all(row["detections_min"] is not None for row in figure)
        issues.append({
            "issue_week_end": week.isoformat(),
            "table1_detections": weekly[PROVINCE][0],
            "table1_tests": weekly[PROVINCE][1],
            "table2_detections": cumulative[PROVINCE][0],
            "table2_tests": cumulative[PROVINCE][1],
            "net_beyond_table1": net,
            "figure_sum_tests": sum(row["tests"] for row in figure),
            "figure_sum_detection_bounds": (
                sum_counts((row["detections_min"], row["detections_max"]) for row in figure) if complete else None
            ),
            "figure_weeks": figure,
        })
        previous = cumulative
    return issues


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("phac", type=Path, help="52 original PHAC HTML issues named in the source ledger")
    args = parser.parse_args()
    try:
        issues = audit(args.phac)
    except (OSError, ValueError, KeyError, IndexError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps({"issues": issues}, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
