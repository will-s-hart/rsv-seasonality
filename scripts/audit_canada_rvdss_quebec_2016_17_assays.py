#!/usr/bin/env python3
"""Audit Quebec reporting-group RSV assays across the 2016–17 train/tune cutoff."""

import argparse
import csv
from datetime import date, timedelta
from hashlib import sha256
from pathlib import Path
import subprocess
import sys

from check_canada_rvdss_quebec_assays import DATA, FIELDS, phac_table_counts, reconcile
from check_weekly_cutoffs import RETROSPECTIVE_CUTOFFS, compare_interval, define_periods


FIRST = date(2016, 10, 8)
WEEKS = tuple(FIRST + timedelta(weeks=offset) for offset in range(29))
SOURCE_LEDGER = DATA / "canada-rvdss-quebec-2016-17-assay-sources.csv"
IMAGE_ROWS = DATA / "canada-rvdss-quebec-2016-17-assay-image-rows.csv"
OUTPUT_FIELDS = ("week_start", "strict_period", *FIELDS)
HOLIDAY_START = date(2016, 12, 24)
HOLIDAY_FOLLOWUP = date(2016, 12, 31)
CUMULATIVE_TABLE_PINS = {
    HOLIDAY_START: "bbe81bdb509cb02801147107c702abe490a0cca08566efed3e9279eaf634d280",
    HOLIDAY_FOLLOWUP: "516444f5afe6d20c83c8a1897a28ad40e57e6873d78dad51cb1fbfbbd4a5cd79",
}
HOLIDAY_FIELDS = (
    "phac_label", "dec24_inspq_positive", "dec24_inspq_tests", "dec24_phac_positive", "dec24_phac_tests",
    "dec24_inspq_minus_phac_positive", "dec24_inspq_minus_phac_tests",
    "dec31_phac_cumulative_excess_positive", "dec31_phac_cumulative_excess_tests", "differences_match",
)


def rows(inspq_directory, phac_directory):
    periods, ends = define_periods(*RETROSPECTIVE_CUTOFFS)
    for end, *counts in reconcile(
        inspq_directory, phac_directory, weeks=WEEKS, source_ledger=SOURCE_LEDGER, image_rows=IMAGE_ROWS,
    ):
        start = end - timedelta(days=6)
        period = compare_interval(end.year, start, end, periods, RETROSPECTIVE_CUTOFFS[0], ends)["strict_period"]
        yield start, period, end, *counts


def cumulative_counts(phac_directory, week):
    from lxml import html

    from check_canada_rvdss_early_regions import normalized

    path = phac_directory / f"{week}.html"
    document = html.fromstring(path.read_bytes(), parser=html.HTMLParser(encoding="utf-8"))
    details, = document.xpath('//details[starts-with(normalize-space(summary), "Table 2 -")]')
    table_bytes = html.tostring(details, encoding="utf-8", with_tail=False)
    if sha256(table_bytes).hexdigest() != CUMULATIVE_TABLE_PINS[week]:
        raise ValueError(f"{path.name}: archived Table 2 SHA-256 mismatch")
    table, = details.xpath(".//table")
    table_rows = [[normalized(cell.text_content()) for cell in row.xpath("./th|./td")]
                  for row in table.xpath("./thead/tr|./tbody/tr|./tfoot/tr")]
    return phac_table_counts(table_rows, path.name)


def holiday_adjustment(verified_rows, phac_directory):
    by_week = {
        week: {row["phac_label"]: row for row in verified_rows if row["week_end"] == week}
        for week in (HOLIDAY_START, HOLIDAY_FOLLOWUP)
    }
    earlier_totals = cumulative_counts(phac_directory, HOLIDAY_START)
    later_totals = cumulative_counts(phac_directory, HOLIDAY_FOLLOWUP)
    for label, december24 in by_week[HOLIDAY_START].items():
        december31 = by_week[HOLIDAY_FOLLOWUP][label]
        local = december24["inspq_positive"], december24["inspq_tests"]
        federal = december24["phac_positive"], december24["phac_tests"]
        next_weekly = december31["phac_positive"], december31["phac_tests"]
        difference = tuple(i - f for i, f in zip(local, federal, strict=True))
        excess = tuple(
            end - start - weekly
            for end, start, weekly in zip(later_totals[label], earlier_totals[label], next_weekly, strict=True)
        )
        yield label, *local, *federal, *difference, *excess, int(difference == excess)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("inspq", type=Path, help="original 2016–17 INSPQ PDFs from the source ledger")
    parser.add_argument("phac", type=Path, help="original PHAC weekly HTML files from the early source ledger")
    parser.add_argument("--holiday-adjustment", action="store_true", help="compare the December 24 and 31 issues")
    args = parser.parse_args()
    fields = OUTPUT_FIELDS
    try:
        output = list(rows(args.inspq, args.phac))
        if args.holiday_adjustment:
            records = [dict(zip(OUTPUT_FIELDS, row, strict=True)) for row in output]
            output = list(holiday_adjustment(records, args.phac))
            fields = HOLIDAY_FIELDS
    except (OSError, ValueError, KeyError, IndexError, ImportError, csv.Error, subprocess.SubprocessError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(fields)
    writer.writerows(output)


if __name__ == "__main__":
    main()
