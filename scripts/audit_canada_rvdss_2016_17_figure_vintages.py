#!/usr/bin/env python3
"""Compare PHAC RSV figure editions with original weekly Table 1 pairs."""

import argparse
import csv
from datetime import datetime
from fractions import Fraction
from hashlib import sha256
from math import ceil, floor
from pathlib import Path
import re
import sys

from lxml import html

from audit_canada_rvdss_quebec_2016_17_assays import WEEKS as WEEKS_2016_17
from check_canada_rvdss_early_regions import geographic_counts, html_table, normalized
from check_canada_rvdss_quebec_assays import DATA, PHAC_LEDGER, WEEKS as WEEKS_2015_16, csv_rows
from check_surveillance_sources import mmwr_week_code


WINTERS = {"2015-16": WEEKS_2015_16, "2016-17": WEEKS_2016_17}
DATE_FORMATS = {"ymd": "%Y-%m-%d", "dmy": "%d-%m-%Y", "mdy": "%m-%d-%Y"}
FIGURE_TITLE = "Positive RSV Tests (%) in Canada by Region by Week of Report"
GEOGRAPHIES = (
    ("Canada", "Canada"), ("Atlantic", "At"), ("Quebec", "QC"), ("Ontario", "ON"),
    ("Prairies", "Pr"), ("British Columbia", "BC"), ("Territories", "Terr"),
)
FIGURE_HEADERS = ("Week", "Week End", *(heading for _, code in GEOGRAPHIES
                                      for heading in (f"{code} Tests", "RSV%")))
FIGURE_LAYOUT = {
    "en": (FIGURE_TITLE, FIGURE_HEADERS),
    "fr": (
        "Détection du virus respiratoire syncytial au Canada, tests positifs (%) par région et par semaine de déclaration",
        ("Semaine", "Fin de la semaine", *FIGURE_HEADERS[2:]),
    ),
}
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


def figure_rows(data, filename, digest, weeks, *, date_format, language="en"):
    document = html.fromstring(data, parser=html.HTMLParser(encoding="utf-8"))
    table, = document.xpath('//table[@id="g2"]')
    if sha256(html.tostring(table, encoding="utf-8", with_tail=False)).hexdigest() != digest:
        raise ValueError(f"{filename}: RSV figure table SHA-256 mismatch")
    headers = tuple(normalized(cell.text_content()) for cell in table.xpath("./thead/tr/th"))
    expected_title, expected_headers = FIGURE_LAYOUT[language]
    if normalized(table.xpath("string(./caption)")) != expected_title or headers not in (
        expected_headers, expected_headers[:-2],
    ):
        raise ValueError(f"{filename}: unexpected RSV figure title or columns")
    geographies = GEOGRAPHIES if headers == expected_headers else GEOGRAPHIES[:-1]
    week_lookup = {int(mmwr_week_code(week)[2:]): week for week in weeks}
    retained = []
    for row in table.xpath("./tbody/tr"):
        cells = [normalized(cell.text_content()) for cell in row.xpath("./td")]
        if len(cells) != len(headers):
            raise ValueError(f"{filename}: unexpected RSV figure row width")
        week_number, printed_end, *counts = cells
        week = week_lookup.get(int(week_number))
        if week is not None:
            retained.append((week, datetime.strptime(printed_end, date_format).date(), counts))
    if [week for week, _, _ in retained] != list(weeks):
        raise ValueError(f"{filename}: unexpected RSV figure week coverage or order")
    return geographies, retained


def audit(directory, *, winter="2016-17"):
    weeks = WINTERS[winter]
    ledgers = {row["week_end"]: row for row in csv_rows(PHAC_LEDGER)}
    figure_ledgers = csv_rows(DATA / f"canada-rvdss-{winter}-figure-sources.csv")
    if [row["issue_week_end"] for row in figure_ledgers] != [week.isoformat() for week in weeks]:
        raise ValueError("RSV figure ledger must cover the complete 29-issue calendar")
    originals = {}
    for index, (issue, figure_ledger) in enumerate(zip(weeks, figure_ledgers, strict=True)):
        receipt = ledgers[issue.isoformat()]
        path = directory / receipt["filename"]
        data = path.read_bytes()
        week_end, code, rows = html_table(path, data, receipt["table1_sha256"])
        if week_end != issue or code != "20" + mmwr_week_code(issue):
            raise ValueError(f"{path.name}: Table 1 date or report code mismatch")
        originals[issue] = geographic_counts(rows)
        figure_dates = DATE_FORMATS[figure_ledger.get("figure_date_order", "ymd")]
        geographies, figure = figure_rows(
            data, path.name, figure_ledger["figure2_sha256"], weeks[:index + 1], date_format=figure_dates,
        )
        for week, printed_end, fields in figure:
            paired_fields = zip(fields[::2], fields[1::2], strict=True)
            for (geography, _), (tests, percent) in zip(geographies, paired_fields, strict=True):
                original_tests, original_detections, status = originals[week][geography]
                if status not in {"reported", "counts_unavailable"} or not tests.isdecimal():
                    raise ValueError(f"{path.name}: missing numeric {geography} counts for {week}")
                yield (issue, "20" + mmwr_week_code(week), week, printed_end, geography,
                       original_tests, original_detections, int(tests), percent,
                       *detection_bounds(int(tests), percent))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("phac", type=Path, help="29 PHAC HTML issues named in the early source ledger")
    parser.add_argument("--winter", choices=WINTERS, default="2016-17")
    args = parser.parse_args()
    try:
        output = list(audit(args.phac, winter=args.winter))
    except (OSError, ValueError, IndexError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(output)


if __name__ == "__main__":
    main()
