#!/usr/bin/env python3
"""Verify PHAC's retrospective Figure 2 pairs over the December 2014 archive gap."""

import argparse
import csv
from datetime import date, datetime, timedelta
from pathlib import Path
import re
import sys

from lxml import html

from check_canada_rvdss_library_archive import date_in_label, normalized
from check_japan_preliminary_sentinel_sites import verified_bytes
from check_surveillance_sources import mmwr_week_code
from compare_canada_rvdss_winter_timing import AGGREGATE_SHA, EARLY_COUNTS, pinned_rows


LEDGER = EARLY_COUNTS.parents[2] / "canada-rvdss-2014-holiday-figure-sources.csv"
FIRST = date(2014, 12, 20)
EDITIONS = (FIRST, date(2015, 1, 3), date(2015, 1, 10), date(2015, 1, 17))
GEOGRAPHIES = ("Canada", "Atlantic", "Quebec", "Ontario", "Prairies", "British Columbia")
TABLE_COLUMNS = tuple(
    column for label in ("Canada", "At", "QC", "ON", "Pr", "BC")
    for column in (f"{label} Tests", "RSV%")
)
OUTPUT_COLUMNS = (
    "edition_week_end", "report_week_end", "report_week", "figure_week_label",
    "geography", "tests", "percent_positive", "detections",
)


def figure_rows(source, language, edition):
    document = html.fromstring(source)
    table, = document.xpath("//table[./caption/a[@id='g2']]")
    labels = ("Week", "Week End") if language == "en" else ("Semaine", "Fin de la semaine")
    headings = tuple(normalized(cell.text_content()) for cell in table.xpath("./thead/tr/th"))
    if headings != (*labels, *TABLE_COLUMNS):
        raise ValueError(f"{edition}: unexpected Figure 2 column layout")
    if language == "en" and date_in_label(normalized(document.xpath("string(//h1)"))) != edition:
        raise ValueError(f"{edition}: edition date differs from the Figure 2 heading")
    return [
        tuple(normalized(cell.text_content()) for cell in row.xpath("./td"))
        for row in table.xpath("./tbody/tr")
    ]


def candidate_counts(tests, percent):
    if tests <= 0 or re.fullmatch(r"[0-9]{1,3}\.[0-9]{2}", percent) is None:
        raise ValueError(f"invalid test denominator or percentage: {tests}, {percent!r}")
    hundredths = int(percent.replace(".", ""))
    # Use integer bounds at half a hundredth of a percentage point.
    low = max(0, ((2 * hundredths - 1) * tests + 19_999) // 20_000)
    high = min(tests, (2 * hundredths + 1) * tests // 20_000)
    return range(low, high + 1)


def reconcile(directory):
    with LEDGER.open(encoding="utf-8", newline="") as stream:
        sources = list(csv.DictReader(stream, strict=True))
    figures = {}
    for source in sources:
        edition = date.fromisoformat(source["edition_week_end"])
        key = edition, source["language"]
        figures[key] = figure_rows(
            verified_bytes(directory / source["filename"], source["sha256"]), key[1], edition,
        )
    if set(figures) != {(edition, "en") for edition in EDITIONS} | {(EDITIONS[1], "fr")}:
        raise ValueError("unexpected Figure 2 editions")
    if figures[EDITIONS[1], "en"] != figures[EDITIONS[1], "fr"]:
        raise ValueError("3 January English and French Figure 2 rows differ")
    table_ones = {
        (date.fromisoformat(row["week_end"]), row["geography"]): (int(row["tests"]), int(row["detections"]))
        for row in pinned_rows(EARLY_COUNTS, {"week_end", "geography", "tests", "detections"}, AGGREGATE_SHA)
        if date.fromisoformat(row["week_end"]) in EDITIONS and row["geography"] in GEOGRAPHIES
    }
    for edition in EDITIONS:
        days = []
        for label, printed_date, *cells in figures[edition, "en"]:
            day = datetime.strptime(printed_date, "%d-%m-%Y").date()
            if day < FIRST:
                continue
            days.append(day)
            columns = tuple(zip(cells[::2], cells[1::2], strict=True))
            if len(columns) != len(GEOGRAPHIES):
                raise ValueError(f"{edition}, {day}: incomplete Figure 2 data row")
            tests = tuple(int(count) for count, _ in columns)
            candidates = [candidate_counts(n, percent) for n, (_, percent) in zip(tests, columns, strict=True)]
            if any(len(values) != 1 for values in candidates[1:]):
                raise ValueError(f"{edition}, {day}: expected unique regional counts at the printed precision")
            regional_counts = tuple(values[0] for values in candidates[1:])
            national_count = sum(regional_counts)
            if sum(tests[1:]) != tests[0] or national_count not in candidates[0]:
                raise ValueError(f"{edition}, {day}: national and regional Figure 2 data disagree")
            for area, n, (_, percent), detections in zip(
                GEOGRAPHIES, tests, columns, (national_count, *regional_counts), strict=True,
            ):
                if day == edition and (n, detections) != table_ones[day, area]:
                    raise ValueError(f"{edition}, {area}: same-issue Figure 2 differs from Table 1")
                yield edition, day, "20" + mmwr_week_code(day), label, area, n, percent, detections
        expected = [FIRST + timedelta(weeks=i) for i in range((edition - FIRST).days // 7 + 1)]
        if days != expected:
            raise ValueError(f"{edition}: Figure 2 native reporting dates do not cover the audit window")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("figures", type=Path, help="five pinned PHAC Figure 2 HTML captures")
    args = parser.parse_args()
    try:
        rows = list(reconcile(args.figures))
    except (OSError, ValueError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(OUTPUT_COLUMNS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
