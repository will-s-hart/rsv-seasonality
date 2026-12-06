#!/usr/bin/env python3
"""Rebuild early regional RSV counts from pinned PHAC Table 1 reports."""

import argparse
import csv
from datetime import date, datetime, timedelta
from hashlib import sha256
from pathlib import Path
import re
import sys

from lxml import html
import pdfplumber

from check_surveillance_sources import mmwr_week_code


SUBSET = Path(__file__).resolve().parents[1] / "data" / "pilots" / "canada-rvdss-early"
FIRST = date(2013, 1, 5)
LAST = date(2017, 8, 26)
LABELS = {
    "atlantic": "Atlantic",
    "atlantic/atlantique": "Atlantic",
    "province of québec": "Quebec",
    "province of/de québec": "Quebec",
    "province of ontario": "Ontario",
    "province of/de l'ontario": "Ontario",
    "prairies": "Prairies",
    "british columbia": "British Columbia",
    "british columbia/colombie-britannique": "British Columbia",
    "territories": "Territories",
    "canada": "Canada",
}
GEOGRAPHIES = tuple(dict.fromkeys(LABELS.values()))
FIELDS = (
    "report_week", "week_start", "week_end", "geography", "tests", "detections", "count_status",
)
ENDING = re.compile(r"ending\s+([A-Za-z]+\s+\d{1,2})\s*,\s*(\d{4})", re.I)
HTML_WEEK = re.compile(r"week\s+(\d{1,2})\s*(?:[-–,]\s*)?ending", re.I)
PDF_WEEK = re.compile(r"Reporting Week (\d{6})")


def normalized(value):
    return " ".join((value or "").split())


def date_in_heading(heading):
    match = ENDING.search(heading)
    if match is None:
        raise ValueError(f"missing week-ending date in {heading!r}")
    month_day, year = match.groups()
    return datetime.strptime(f"{month_day}, {year}", "%B %d, %Y").date()


def html_table(path, data, table_digest):
    document = html.fromstring(data, parser=html.HTMLParser(encoding="utf-8"))
    details, = document.xpath('//details[starts-with(normalize-space(summary), "Table 1")]')
    table_bytes = html.tostring(details, encoding="utf-8", with_tail=False)
    if sha256(table_bytes).hexdigest() != table_digest:
        raise ValueError(f"{path.name}: archived Table 1 SHA-256 mismatch")
    page_heading = normalized(document.xpath("string(//h1)"))
    table_heading = normalized(details.xpath("string(./summary)"))
    week_ending = date_in_heading(table_heading)
    page_date = date_in_heading(page_heading)
    match = HTML_WEEK.search(page_heading)
    known_page_typo = (page_date, week_ending) == (date(2017, 7, 30), date(2017, 7, 29))
    if match is None or (page_date != week_ending and not known_page_typo):
        raise ValueError(f"{path.name}: inconsistent page and Table 1 headings")
    # January can contain the preceding reporting year's week 53.
    report_year = (week_ending - timedelta(days=3)).year
    report_code = f"{report_year}{int(match.group(1)):02d}"
    table, = details.xpath(".//table")
    rows = [[normalized(cell.text_content()) for cell in row.xpath("./th|./td")]
            for row in table.xpath("./thead/tr|./tbody/tr|./tfoot/tr")]
    return week_ending, report_code, rows


def pdf_table(path):
    with pdfplumber.open(path) as document:
        page = document.pages[0]
        title, heading, *_ = page.extract_text().splitlines()
        match = PDF_WEEK.search(heading)
        if title != "Table 1/Tableau 1" or match is None:
            raise ValueError(f"{path.name}: missing native Table 1 heading")
        rows, = page.extract_tables()
        return date_in_heading(heading), match.group(1), rows


def geographic_counts(rows):
    headings = [normalized(cell).casefold().replace(".", "") for cell in rows[0]]
    test_column = headings.index("rsv test")
    detection_column = headings.index("rsv pos")
    counts = {}
    for row in rows[1:]:
        source_label = normalized(row[0]).casefold().split("/territoires")[0].rstrip("*")
        geography = LABELS.get(source_label)
        if geography is None:
            continue
        if geography in counts:
            raise ValueError(f"duplicate Table 1 row for {geography}")
        tested = normalized(row[test_column])
        positive = normalized(row[detection_column])
        if (tested, positive) == ("N/A", "N/A"):
            counts[geography] = None, None, "counts_unavailable"
            continue
        if not (tested.isdecimal() and positive.isdecimal() and int(positive) <= int(tested)):
            raise ValueError(f"unexpected counts for {geography}: {tested!r}, {positive!r}")
        counts[geography] = int(tested), int(positive), "reported"
    if set(GEOGRAPHIES) - counts.keys() - {"Territories"}:
        raise ValueError("missing Table 1 row other than Territories")
    return counts


def verify(directory, accept_equivalent_html=False):
    with (SUBSET / "sources.csv").open(newline="", encoding="utf-8") as stream:
        records = list(csv.DictReader(stream, strict=True))
    expected_ends = [FIRST + timedelta(days=offset) for offset in range(0, (LAST - FIRST).days + 1, 7)]
    if [date.fromisoformat(row["week_end"]) for row in records] != expected_ends:
        raise ValueError("source manifest must cover the complete Saturday calendar")
    output = []
    for week_end, record in zip(expected_ends, records):
        if record["source_status"] == "http_404":
            if any(record[field] for field in ("filename", "sha256", "table1_sha256", "table_week_end")):
                raise ValueError(f"{week_end}: an unavailable report contains source data")
            continue
        if record["source_status"] != "verified":
            raise ValueError(f"{week_end}: unknown source status")
        path = directory / record["filename"]
        data = path.read_bytes()
        if sha256(data).hexdigest() != record["sha256"] and not (
            accept_equivalent_html and path.suffix == ".html"
        ):
            raise ValueError(f"{path.name}: SHA-256 mismatch")
        if path.suffix == ".html":
            source_date, code, rows = html_table(path, data, record["table1_sha256"])
        elif path.suffix == ".pdf":
            source_date, code, rows = pdf_table(path)
        else:
            raise ValueError(f"{path.name}: expected an archived HTML or PDF report")
        if source_date != date.fromisoformat(record["table_week_end"]) or code != "20" + mmwr_week_code(week_end):
            raise ValueError(f"{path.name}: date or code differs from source provenance")
        if source_date != week_end and (source_date, week_end) != (date(2014, 4, 1), date(2014, 4, 5)):
            raise ValueError(f"{path.name}: unexpected difference in printed and calendar dates")
        try:
            counts = geographic_counts(rows)
        except ValueError as error:
            raise ValueError(f"{path.name}: {error}") from error
        for geography in GEOGRAPHIES:
            values = counts.get(geography, (None, None, "row_absent"))
            output.append((code, week_end - timedelta(days=6), week_end, geography, *values))
    return output


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path, help="verified Table 1 PDF and HTML originals")
    parser.add_argument(
        "--accept-equivalent-html", action="store_true",
        help="accept HTML with the pinned Table 1 bytes and expected report headings",
    )
    args = parser.parse_args()
    try:
        rows = verify(args.directory, args.accept_equivalent_html)
    except (OSError, ValueError, KeyError, IndexError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
