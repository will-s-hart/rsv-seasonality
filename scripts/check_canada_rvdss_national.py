#!/usr/bin/env python3
"""Rebuild the early national Canadian RSV series and compare report vintages."""

import argparse
import csv
from datetime import date, timedelta
from hashlib import sha256
from io import BytesIO, StringIO
from pathlib import Path
import re
import sys

from check_surveillance_sources import mmwr_week_code, mmwr_year_start


SUBSET = Path(__file__).resolve().parents[1] / "data" / "pilots" / "canada-rvdss-national"
FIRST = date(2013, 1, 5)
LAST = date(2017, 8, 26)
FIRST_OVERLAP = date(2015, 9, 5)
CODE = re.compile(r"20\d{4}")
CSV_FIELDS = ("InfluenzaSeasonandEpidemiologicalWeek", "TotalRSVTests", "TotalPositiveRSV")
XLSX_FIELDS = ("Influenza Season and Epidemiological Week", "RSV tests total", "RSV positive")
COUNTS_FIELDS = ("report_week", "week_start", "week_end", "source_season", "tests", "detections")
OVERLAP_FIELDS = ("week_end", "csv_tests", "csv_detections", "weekly_tests", "weekly_detections")


def read_receipts(path):
    with path.open(newline="", encoding="utf-8") as stream:
        return list(csv.DictReader(stream, strict=True))


def verified_source(directory, row):
    path = directory / row["filename"]
    data = path.read_bytes()
    if sha256(data).hexdigest() != row["sha256"]:
        raise ValueError(f"{path.name}: SHA-256 mismatch")
    return data


def series(rows, fields):
    header = next(rows)
    indices = [header.index(field) for field in fields]
    counts = {}
    for row in rows:
        key = str(row[indices[0]]) if row else ""
        if not CODE.fullmatch(key):
            continue
        values = tuple(str(row[index]) for index in indices[1:])
        if any(not value.isdecimal() for value in values):
            raise ValueError(f"{key}: expected integer Canadian RSV counts")
        tested, positive = map(int, values)
        if key in counts or not 0 <= positive <= tested or tested == 0:
            raise ValueError(f"{key}: duplicate report or invalid RSV counts")
        counts[key] = tested, positive
    return counts


def saturday_range(first, last):
    return [first + timedelta(days=offset) for offset in range(0, (last - first).days + 1, 7)]


def read_national(directory):
    records = read_receipts(SUBSET / "sources.csv")
    if [int(row["first_year"]) for row in records] != list(range(2012, 2017)):
        raise ValueError("expected five seasonal national archives from 2012–13 through 2016–17")
    output = {}
    for row in records:
        data = verified_source(directory, row)
        year = int(row["first_year"])
        if row["filename"].endswith(".xlsx"):
            from openpyxl import load_workbook

            book = load_workbook(BytesIO(data), read_only=True, data_only=True)
            try:
                counts = series(iter(book["EN"].values), XLSX_FIELDS)
            finally:
                book.close()
        else:
            counts = series(csv.reader(StringIO(data.decode("utf-8"), newline="")), CSV_FIELDS)
        first = mmwr_year_start(year) + timedelta(weeks=34, days=6)
        last = mmwr_year_start(year + 1) + timedelta(weeks=33, days=6)
        weeks = saturday_range(first, last)
        if list(counts) != ["20" + mmwr_week_code(week) for week in weeks]:
            raise ValueError(f"{year}: report codes differ from the week 35 through week 34 calendar")
        for week, (code, values) in zip(weeks, counts.items()):
            if FIRST <= week <= LAST:
                output[week] = (code, week - timedelta(days=6), week, f"{year}–{year + 1}", *values)
    if list(output) != saturday_range(FIRST, LAST):
        raise ValueError("missing or disordered national weeks in the target window")
    return output


def read_weekly_national(data):
    from lxml import html

    document = html.fromstring(data, parser=html.HTMLParser(encoding="utf-8"))
    for table in document.xpath('//details[starts-with(normalize-space(summary), "Table 1")]//table'):
        header = [" ".join(cell.text_content().replace(".", "").lower().split())
                  for cell in table.xpath("./thead/tr[1]/th")]
        test_col = next((i for i, field in enumerate(header) if field in ("rsv test", "rsv tested")), None)
        if test_col is None:
            continue
        positive_col = next(i for i, field in enumerate(header) if field in ("rsv pos", "rsv positive"))
        for row in table.xpath("./tbody/tr|./tfoot/tr"):
            values = [" ".join(cell.text_content().split()) for cell in row.xpath("./td|./th")]
            if values and values[0].casefold() in ("canada", "can.a."):
                tested, positive = int(values[test_col]), int(values[positive_col])
                if not 0 <= positive <= tested:
                    raise ValueError("unexpected national counts in weekly archive")
                return tested, positive
    raise ValueError("missing Canada row in weekly Table 1")


def compare_archive(directory, national):
    receipts = read_receipts(SUBSET / "overlap-sources.csv")
    weeks = [date.fromisoformat(row["week_end"]) for row in receipts]
    if weeks != saturday_range(FIRST_OVERLAP, LAST):
        raise ValueError("weekly archive manifest must cover all 104 overlapping dates")
    return [(day, *national[day][-2:], *read_weekly_national(verified_source(directory, row)))
            for day, row in zip(weeks, receipts)]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path, help="verified seasonal source files")
    parser.add_argument("--weekly-archive", type=Path, help="archived Table 1 pages for the overlap check")
    args = parser.parse_args()
    try:
        national = read_national(args.directory)
        if args.weekly_archive is None:
            fields, rows = COUNTS_FIELDS, national.values()
        else:
            fields, rows = OVERLAP_FIELDS, compare_archive(args.weekly_archive, national)
    except (OSError, ValueError, KeyError, IndexError, StopIteration, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(fields)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
