#!/usr/bin/env python3
"""Rebuild the 2017–2019 RVDSS regional RSV counts from verified PHAC reports."""

import argparse
import csv
from datetime import date, datetime, timedelta
from hashlib import sha256
from pathlib import Path
import re
import subprocess
import sys
import unicodedata

from lxml import html

from check_surveillance_sources import mmwr_week_code


SUBSET = Path(__file__).resolve().parents[1] / "data" / "pilots" / "canada-rvdss"
SOURCES = SUBSET / "sources.csv"
FIRST_END = date(2017, 9, 2)
LAST_END = date(2019, 12, 28)
GEOGRAPHIES = ("Atlantic", "Quebec", "Ontario", "Prairies", "British Columbia", "Territories", "Canada")
SOURCE_LABELS = {
    "atlantic": "Atlantic",
    "province of quebec": "Quebec",
    "province of ontario": "Ontario",
    "prairies": "Prairies",
    "british columbia": "British Columbia",
    "province of british columbia": "British Columbia",
    "territories": "Territories",
    "canada": "Canada",
    "can.a.": "Canada",
}
HEADINGS = ("report_week", "week_start", "week_end", "geography", "tests", "detections")
REPORT = re.compile(r"week ending\s+([A-Za-z]+\s+\d{1,2},\s+\d{4})\s+\(Reporting Week (\d{6})\)", re.I)


def text(element):
    return " ".join(element.text_content().split())


def html_rows(path):
    document = html.fromstring(path.read_bytes(), parser=html.HTMLParser(encoding="utf-8"))
    details, = document.xpath('//details[starts-with(normalize-space(summary), "Table 1")]')
    summary, = details.xpath("./summary")
    table, = details.xpath(".//table")
    heading_rows = [row.xpath("./th") for row in table.xpath("./thead/tr")]
    headings = [text(column).casefold() for column in heading_rows[0]]
    tested = next((headings.index(name) for name in ("rsv tested", "rsv test") if name in headings), None)
    if tested is not None:
        positive = next((headings.index(name) for name in ("rsv positive", "rsv pos.") if name in headings), None)
    else:
        # September 2017 has a two-row heading joined by HTML header IDs.
        tests = {column.get("headers"): text(column).casefold() for column in heading_rows[1]}
        roles = {tests.get(column.get("id")): index for index, column in enumerate(heading_rows[0])
                 if headings[index] == "rsv"}
        tested, positive = roles.get("tested"), roles.get("positive")
    if tested is None or positive is None:
        raise ValueError(f"{path.name}: missing tested or positive column")
    rows = [[text(cell) for cell in row.xpath("./td|./th")] for row in table.xpath("./tbody/tr|./tfoot/tr")]
    return text(summary), rows, tested, positive


def pdf_rows(path):
    content = subprocess.check_output(["pdftotext", "-layout", str(path), "-"], text=True, timeout=30)
    weekly, _, _ = content.partition("Table 2:")
    lines = weekly.splitlines()
    summary, = (line.strip() for line in lines if line.startswith("Table 1:"))
    rows = [re.split(r"\s{2,}", line.strip()) for line in lines if line.strip()]
    return summary, rows, 7, 8


def reporting_week(heading, end):
    match = REPORT.search(heading)
    if not match:
        raise ValueError(f"{end}: missing publication week label")
    day, code = match.groups()
    if datetime.strptime(day, "%B %d, %Y").date() != end or code != "20" + mmwr_week_code(end):
        raise ValueError(f"{end}: publication week label differs from the native Saturday calendar")
    return code


def geographic_counts(rows, test_col, positive_col, end):
    counts = {}
    for row in rows:
        if not row:
            continue
        native = unicodedata.normalize("NFKD", row[0]).encode("ascii", "ignore").decode().casefold()
        place = SOURCE_LABELS.get(native)
        if place is None:
            continue
        if place in counts or len(row) <= max(test_col, positive_col):
            raise ValueError(f"{end}: incomplete or duplicate row for {place}")
        values = row[test_col], row[positive_col]
        if not all(value.isdecimal() for value in values):
            raise ValueError(f"{end}: non-numeric RSV data for {place}: {values}")
        tested, positive = map(int, values)
        if positive > tested:
            raise ValueError(f"{end}: more RSV detections than tests for {place}")
        counts[place] = tested, positive
    if set(counts) != set(GEOGRAPHIES):
        raise ValueError(f"{end}: missing published regions: {set(GEOGRAPHIES) - counts.keys()}")
    if counts["Canada"] != tuple(map(sum, zip(*(counts[place] for place in GEOGRAPHIES[:-1])))):
        raise ValueError(f"{end}: the six regional counts do not sum to Canada")
    return counts


def verify(directory):
    with SOURCES.open(newline="", encoding="utf-8") as stream:
        records = list(csv.DictReader(stream, strict=True))
    expected = [FIRST_END + timedelta(days=n) for n in range(0, (LAST_END - FIRST_END).days + 1, 7)]
    if [date.fromisoformat(r["week_end"]) for r in records] != expected:
        raise ValueError("source manifest must contain every expected Saturday once")
    rows = []
    readers = {"html": html_rows, "pdf": pdf_rows}
    for end, receipt in zip(expected, records):
        kind = receipt["format"]
        reader = readers[kind]
        path = directory / f"{end}.{kind}"
        if sha256(path.read_bytes()).hexdigest() != receipt["sha256"]:
            raise ValueError(f"{path.name}: source SHA-256 mismatch")
        heading, table, test_col, positive_col = reader(path)
        code = reporting_week(heading, end)
        counts = geographic_counts(table, test_col, positive_col, end)
        for place in GEOGRAPHIES:
            rows.append((code, end - timedelta(days=6), end, place, *counts[place]))
    return rows


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path, help="original reports with the date-based filenames")
    args = parser.parse_args()
    try:
        rows = verify(args.directory)
    except (OSError, ValueError, KeyError, IndexError, csv.Error, subprocess.SubprocessError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(HEADINGS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
