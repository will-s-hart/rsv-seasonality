#!/usr/bin/env python3
"""Compare the published Quebec RSV season totals on two original PHAC calendars."""

import argparse
import csv
from datetime import date, timedelta
from pathlib import Path
import sys

from lxml import html

from audit_canada_rvdss_week_support import ARCHIVES, PILOTS, read_aggregates
from check_canada_rvdss_quebec_assays import csv_rows, sum_counts
from check_surveillance_sources import mmwr_year_start


CONTROL = PILOTS.parent / "canada-rvdss-quebec-rsv-season-controls.csv"
ARTICLE_DOI = "10.17269/s41997-024-00985-4"
WEEK = timedelta(days=7)
FIELDS = (
    "season", "calendar", "first_week_end", "last_week_end", "expected_weeks", "observed_weeks",
    "missing_weeks", "zero_test_weeks", "phac_positive", "phac_tested", "study_positive",
    "study_tested", "study_minus_phac_positive", "study_minus_phac_tested",
)


def verify_controls(article):
    page = html.fromstring(article.read_bytes())
    if page.xpath('//meta[@name="citation_doi"]/@content') != [ARTICLE_DOI]:
        raise ValueError("Expected the cited Raad et al. article")
    table, = page.xpath('//table[.//th[normalize-space() = "Number of tests performed"]]')
    rows = [[" ".join(cell.text_content().split()) for cell in row.xpath("./th|./td")]
            for row in table.xpath(".//tr")]
    if rows[0] != ["Year", "Number of positive tests", "Number of tests performed"]:
        raise ValueError("Unexpected published season table headings")
    counts = {label.replace("–", "-"): (int(positive.replace(",", "")), int(tested.replace(",", "")))
              for label, positive, tested in rows[1:]}
    expected = {row["season"]: (int(row["positive_tests"]), int(row["tests_performed"]))
                for row in csv_rows(CONTROL)}
    if len(counts) != len(rows) - 1 or counts.pop("Total", None) != sum_counts(expected.values()):
        raise ValueError("Published season table has duplicate labels or an inconsistent total")
    if counts != expected or any(not 0 <= positive <= tested for positive, tested in counts.values()):
        raise ValueError("Published counts differ from the verified study receipt")
    return expected


def original_pairs():
    read_aggregates()  # Verifies the archive digests, support and native Sunday–Saturday intervals.
    return {date.fromisoformat(row["week_end"]): (int(row["detections"]), int(row["tests"]))
            for archive in ARCHIVES for row in csv_rows(PILOTS / archive / "counts.csv")
            if row["geography"] == "Quebec" and row.get("count_status", "reported") == "reported"}


def first_july_saturday(year):
    first = date(year, 7, 1)
    return first + timedelta(days=(5 - first.weekday()) % 7)


def week_25_saturday(year):
    return mmwr_year_start(year) + 24 * WEEK + timedelta(days=6)


def compare(article):
    reference = verify_controls(article)
    originals = original_pairs()
    for year in range(2013, 2019):
        season = f"{year}-{year + 1}"
        study_positive, study_tested = reference[season]
        for calendar, start in (("july_to_june", first_july_saturday), ("week_25_to_24", week_25_saturday)):
            first, stop = start(year), start(year + 1)
            weeks = [first + i * WEEK for i in range((stop - first) // WEEK)]
            present = [originals[week] for week in weeks if week in originals]
            missing = "|".join(week.isoformat() for week in weeks if week not in originals)
            positive, tested = sum_counts(present)
            yield (season, calendar, first, stop - WEEK, len(weeks), len(present), missing,
                   sum(tests == 0 for _, tests in present), positive, tested, study_positive, study_tested,
                   study_positive - positive, study_tested - tested)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("article", type=Path, help="the PMC full-text HTML with the cited study's Table 1")
    args = parser.parse_args()
    try:
        rows = list(compare(args.article))
    except (OSError, ValueError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
