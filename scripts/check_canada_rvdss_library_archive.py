#!/usr/bin/env python3
"""Replay PHAC weekly regional RSV tables preserved by Library and Archives Canada."""

import argparse
import csv
from datetime import date, datetime, timedelta
from hashlib import sha256
import json
from pathlib import Path
import re
import sys

from lxml import html

from check_surveillance_sources import mmwr_week_code


SUBSET = Path(__file__).resolve().parents[1] / "data" / "pilots" / "canada-rvdss-library-archive"
LABELS = {
    "atlantic": "Atlantic",
    "québec": "Quebec",
    "province of québec": "Quebec",
    "ontario": "Ontario",
    "province of ontario": "Ontario",
    "prairies": "Prairies",
    "british columbia": "British Columbia",
    "territories": "Territories",
    "canada": "Canada",
}
GEOGRAPHIES = tuple(dict.fromkeys(LABELS.values()))
FIELDS = ("report_week", "week_start", "week_end", "geography", "tests", "detections", "count_status")
DATE_LABEL = re.compile(r"ending\s+([A-Za-z]+\s+\d{1,2})\s*,\s*(\d{4})", re.I)
WEEK_LABEL = re.compile(r"\b(?:reporting\s+)?week\s+(\d{1,6})(?=\b)", re.I)


def normalized(text):
    return " ".join(text.split())


def read_table(data):
    document = html.fromstring(data)
    table, = document.xpath('//table[./caption[contains(normalize-space(.), "Table 1")]]')
    heading = normalized(document.xpath("string(//h1)"))
    caption = normalized(table.xpath("string(./caption)"))
    heading_date = date_in_label(heading)
    if date_in_label(caption) != heading_date:
        raise ValueError("weekly page heading and Table 1 caption dates differ")
    labels = {int(number) for number in WEEK_LABEL.findall(f"{heading} {caption}")}
    rows = [
        [normalized(cell.text_content()) for cell in row.xpath("./th|./td")]
        for row in table.xpath("./thead/tr|./tbody/tr|./tfoot/tr")
    ]
    week_code = "20" + mmwr_week_code(heading_date)
    if not labels or not labels <= {int(week_code), int(week_code[-2:])}:
        raise ValueError(f"{heading_date}: published week code differs from the Saturday calendar")
    return heading_date, rows


def date_in_label(label):
    match = DATE_LABEL.search(label)
    if match is None:
        raise ValueError(f"missing date in Table 1 label {label!r}")
    return datetime.strptime(f"{match[1]}, {match[2]}", "%B %d, %Y").date()


def table_digest(rows):
    return sha256(json.dumps(rows, ensure_ascii=False, separators=(",", ":")).encode("utf-8")).hexdigest()


def geographic_counts(rows):
    headings = [re.sub(r"[.\s]+", "", cell.casefold()) for cell in rows[0]]
    test_column, positive_column = headings.index("rsvtest"), headings.index("rsvpos")
    last_column = max(test_column, positive_column)
    counts = {}
    for row in rows[1:]:
        if len(row) <= last_column:
            continue
        geography = LABELS.get(row[0].casefold().rstrip("*"))
        if geography is None:
            continue
        if geography in counts:
            raise ValueError(f"duplicate Table 1 result for {geography}")
        tested, positive = row[test_column], row[positive_column]
        if (tested, positive) == ("N/A", "N/A"):
            counts[geography] = None, None, "counts_unavailable"
        else:
            if not (tested.isdecimal() and positive.isdecimal() and int(positive) <= int(tested)):
                raise ValueError(f"invalid Table 1 result for {geography}: {tested!r}, {positive!r}")
            counts[geography] = int(tested), int(positive), "reported"
    if set(GEOGRAPHIES) - counts.keys() - {"Territories"}:
        raise ValueError("missing Table 1 row other than Territories")
    return counts


def verify(directory, ledger, accept_equivalent=False):
    with ledger.open(newline="", encoding="utf-8") as stream:
        receipts = list(csv.DictReader(stream, strict=True))
    seen = set()
    for receipt in receipts:
        end = date.fromisoformat(receipt["week_end"])
        if end in seen or end.weekday() != 5:
            raise ValueError(f"{end}: an invalid or duplicate Saturday in the source ledger")
        seen.add(end)
        status = receipt["status"]
        if status == "index_omits_week":
            continue
        if status not in {"verified", "date_control"}:
            raise ValueError(f"{end}: unknown source status {status!r}")
        path = directory / receipt["table_filename"]
        data = path.read_bytes()
        if sha256(data).hexdigest() != receipt["table_sha256"] and not accept_equivalent:
            raise ValueError(f"{path.name}: archived file SHA-256 mismatch")
        source_date, rows = read_table(data)
        if source_date != end or table_digest(rows) != receipt["table_cells_sha256"]:
            raise ValueError(f"{path.name}: Table 1 date or cell hash differs from the receipt")
        counts = geographic_counts(rows)
        if status == "date_control":
            continue
        for geography in GEOGRAPHIES:
            values = counts.get(geography, (None, None, "row_absent"))
            yield ("20" + mmwr_week_code(end), end - timedelta(days=6), end, geography, *values)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path, help="captured Library and Archives Canada Table 1 pages")
    parser.add_argument("--sources", type=Path, default=SUBSET / "sources.csv")
    parser.add_argument("--accept-equivalent-html", action="store_true", help="accept matching dates and Table 1 cells")
    args = parser.parse_args()
    try:
        rows = list(verify(args.directory, args.sources, args.accept_equivalent_html))
    except (OSError, ValueError, KeyError, IndexError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
