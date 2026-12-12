#!/usr/bin/env python3
"""Compare 2016–17 PHAC RSV figure editions with original weekly Table 1 pairs."""

import argparse
import csv
from datetime import date
from fractions import Fraction
from hashlib import sha256
from math import ceil, floor
from pathlib import Path
import re
import sys

from lxml import html

from audit_canada_rvdss_quebec_2016_17_assays import WEEKS
from check_canada_rvdss_early_regions import geographic_counts, html_table, normalized
from check_canada_rvdss_quebec_assays import DATA, PHAC_LEDGER, csv_rows
from check_surveillance_sources import mmwr_week_code


SOURCE_LEDGER = DATA / "canada-rvdss-2016-17-figure-sources.csv"
FIGURE_TITLE = "Positive RSV Tests (%) in Canada by Region by Week of Report"
GEOGRAPHIES = (
    ("Canada", "Canada"), ("Atlantic", "At"), ("Quebec", "QC"), ("Ontario", "ON"),
    ("Prairies", "Pr"), ("British Columbia", "BC"), ("Territories", "Terr"),
)
FIGURE_HEADERS = ("Week", "Week End", *(heading for _, code in GEOGRAPHIES
                                      for heading in (f"{code} Tests", "RSV%")))
FIELDS = (
    "issue_week_end", "report_week", "week_end", "figure_week_end", "geography",
    "table1_tests", "table1_detections", "figure_tests", "figure_positivity_percent",
    "figure_detections_min", "figure_detections_max",
)
DECIMAL_PERCENT = re.compile(r"[0-9]+(?:\.[0-9]{1,2})?")


def detection_bounds(tests, printed_percent):
    if not DECIMAL_PERCENT.fullmatch(printed_percent):
        raise ValueError(f"invalid figure percentage {printed_percent!r}")
    percent = Fraction(printed_percent)
    if percent > 100 or (not tests and percent):
        raise ValueError(f"figure percentage {printed_percent!r} conflicts with {tests} tests")
    # Include both half-cent boundaries so the bounds also cover rounding ties.
    proportion = percent / 100
    half_step = Fraction(1, 20_000)
    lower = max(0, ceil(tests * (proportion - half_step)))
    upper = min(tests, floor(tests * (proportion + half_step)))
    return (lower, upper) if lower <= upper else (None, None)


def figure_rows(data, filename, digest, weeks):
    document = html.fromstring(data, parser=html.HTMLParser(encoding="utf-8"))
    table, = document.xpath('//table[@id="g2"]')
    if sha256(html.tostring(table, encoding="utf-8", with_tail=False)).hexdigest() != digest:
        raise ValueError(f"{filename}: RSV figure table SHA-256 mismatch")
    headers = tuple(normalized(cell.text_content()) for cell in table.xpath("./thead/tr/th"))
    if normalized(table.xpath("string(./caption)")) != FIGURE_TITLE or headers != FIGURE_HEADERS:
        raise ValueError(f"{filename}: unexpected RSV figure title or columns")
    week_lookup = {int(mmwr_week_code(week)[2:]): week for week in WEEKS}
    retained = []
    for row in table.xpath("./tbody/tr"):
        cells = [normalized(cell.text_content()) for cell in row.xpath("./td")]
        if len(cells) != len(FIGURE_HEADERS):
            raise ValueError(f"{filename}: unexpected RSV figure row width")
        week_number, printed_end, *counts = cells
        week = week_lookup.get(int(week_number))
        if week is not None:
            retained.append((week, date.fromisoformat(printed_end), counts))
    if [week for week, _, _ in retained] != list(weeks):
        raise ValueError(f"{filename}: unexpected RSV figure week coverage or order")
    return retained


def audit(directory):
    ledgers = {row["week_end"]: row for row in csv_rows(PHAC_LEDGER)}
    figure_ledgers = csv_rows(SOURCE_LEDGER)
    if [row["issue_week_end"] for row in figure_ledgers] != [week.isoformat() for week in WEEKS]:
        raise ValueError("RSV figure ledger must cover the complete 29-issue calendar")
    originals = {}
    for index, (issue, figure_ledger) in enumerate(zip(WEEKS, figure_ledgers, strict=True)):
        receipt = ledgers[issue.isoformat()]
        path = directory / receipt["filename"]
        data = path.read_bytes()
        week_end, code, rows = html_table(path, data, receipt["table1_sha256"])
        if week_end != issue or code != "20" + mmwr_week_code(issue):
            raise ValueError(f"{path.name}: Table 1 date or report code mismatch")
        originals[issue] = geographic_counts(rows)
        for week, printed_end, fields in figure_rows(data, path.name, figure_ledger["figure2_sha256"],
                                                     WEEKS[:index + 1]):
            paired_fields = zip(fields[::2], fields[1::2], strict=True)
            for (geography, _), (tests, percent) in zip(GEOGRAPHIES, paired_fields, strict=True):
                original_tests, original_detections, status = originals[week][geography]
                if status != "reported" or not tests.isdecimal():
                    raise ValueError(f"{path.name}: missing numeric {geography} counts for {week}")
                yield (issue, "20" + mmwr_week_code(week), week, printed_end, geography,
                       original_tests, original_detections, int(tests), percent,
                       *detection_bounds(int(tests), percent))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("phac", type=Path, help="29 PHAC HTML issues named in the early source ledger")
    args = parser.parse_args()
    try:
        output = list(audit(args.phac))
    except (OSError, ValueError, IndexError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(output)


if __name__ == "__main__":
    main()
