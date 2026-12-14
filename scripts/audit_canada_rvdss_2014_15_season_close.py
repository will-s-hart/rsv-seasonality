#!/usr/bin/env python3
"""Compare Canada's 2014–15 RVDSS weekly, season-end and catalogue publications."""

import argparse
import csv
from datetime import date, datetime, timedelta
from io import StringIO
from pathlib import Path
import sys

from audit_canada_rvdss_2014_holiday import federal_issue
from audit_canada_rvdss_2014_holiday_figures import candidate_counts
from check_canada_rvdss_national import (
    CSV_FIELDS, SUBSET as NATIONAL, read_receipts, saturday_range, series, verified_source,
)
from check_surveillance_sources import mmwr_week_code
from compare_canada_rvdss_2014_15_winter_vintages import table_rows
from compare_canada_rvdss_winter_timing import AGGREGATE_SHA, EARLY_COUNTS, pinned_rows, store_pair


LEDGER = EARLY_COUNTS.parents[2] / "canada-rvdss-2014-15-season-close-sources.csv"
LIBRARY = EARLY_COUNTS.parents[1] / "canada-rvdss-library-archive" / "counts.csv"
LIBRARY_SHA = "d19808d2495183eea1c5e573cbafdb80f6000db54bdf6d1a47fb85e2db296acf"
NATIONAL_SHA = "a3e3c95be6a47992b1a061143d4d585ebef717ad23293ca805d68fdf2e7c380c"
FIRST, LAST = date(2014, 8, 30), date(2015, 8, 29)
WEEKS = saturday_range(FIRST, LAST)
HOLIDAY = date(2014, 12, 27)
FRENCH_FIELDS = ("SaisonGrippaleEtSemaineEpidemiologique", "TestsDeRSVEffectues", "TestsPositifsPourLeRSV")
NATIONAL_COLUMNS = {"report_week", "week_end", "detections", "tests"}
FIELDS = (
    "week_end", "report_week", "original_detections", "original_tests",
    "season_close_source", "season_close_detections", "season_close_tests",
    "catalogue_detections", "catalogue_tests", "catalogue_minus_close_detections", "catalogue_minus_close_tests",
)


def season_close(directory, pins):
    english, french = (
        table_rows(verified_source(directory, pins[f"figure_{language}"]), LAST, language)
        for language in ("en", "fr")
    )
    if english != french:
        raise ValueError("season-end English and French Figure 2 tables differ")
    pairs = {}
    for day, (_, printed, *cells) in zip(WEEKS[:-1], english, strict=True):
        if datetime.strptime(printed, "%d-%m-%Y").date() != day:
            raise ValueError(f"unexpected Figure 2 date {printed}")
        national, *regions = zip(cells[::2], cells[1::2], strict=True)
        regional_counts = [candidate_counts(int(tests), percent) for tests, percent in regions]
        if any(len(counts) != 1 for counts in regional_counts):
            raise ValueError(f"{day}: Figure 2 region does not identify a single count")
        detections = sum(counts[0] for counts in regional_counts)
        tests = sum(int(region[0]) for region in regions)
        if tests != int(national[0]) or detections not in candidate_counts(tests, national[1]):
            raise ValueError(f"{day}: Figure 2 regional and national pairs disagree")
        pairs[day] = detections, tests
    pin, = (row for row in read_receipts(EARLY_COUNTS.with_name("sources.csv")) if row["week_end"] == LAST.isoformat())
    weekly, _ = federal_issue(directory / pin["filename"], pin, LAST)
    pairs[LAST] = weekly["federal_region", "Canada"]
    return pairs


def catalogue(directory, french_pin):
    english_pin, = (row for row in read_receipts(NATIONAL / "sources.csv") if row["first_year"] == "2014")
    english = series(csv.reader(StringIO(verified_source(directory, english_pin).decode("utf-8"))), CSV_FIELDS)
    french = series(csv.reader(StringIO(verified_source(directory, french_pin).decode("cp1252"))), FRENCH_FIELDS)
    published = pinned_rows(NATIONAL / "counts.csv", NATIONAL_COLUMNS | {"source_season"}, NATIONAL_SHA)
    expected = {
        row["report_week"]: (int(row["tests"]), int(row["detections"]))
        for row in published if row["source_season"] == "2014–2015"
    }
    if english != french or english != expected or list(english) != ["20" + mmwr_week_code(day) for day in WEEKS]:
        raise ValueError("national catalogue exports, committed extraction or native dates disagree")
    return english


def original_table_ones():
    dates = {day.isoformat() for day in WEEKS}
    original = {}
    for path, pin in ((EARLY_COUNTS, AGGREGATE_SHA), (LIBRARY, LIBRARY_SHA)):
        rows = pinned_rows(path, NATIONAL_COLUMNS | {"geography"}, pin)
        for row in rows:
            if row["geography"] == "Canada" and row["week_end"] in dates:
                day = date.fromisoformat(row["week_end"])
                if row["report_week"] != "20" + mmwr_week_code(day):
                    raise ValueError(f"{day}: original report code disagrees with the Saturday")
                store_pair(original, day, row["detections"], row["tests"], True)
    if original.keys() != set(WEEKS) - {HOLIDAY}:
        raise ValueError("the original Table 1 support differs from the documented holiday gap")
    return original


def audit(directory):
    pins = {row["source"]: row for row in read_receipts(LEDGER)}
    closed = season_close(directory, pins)
    later = catalogue(directory, pins["catalogue_fr"])
    original = original_table_ones()
    if closed[LAST] != original[LAST]:
        raise ValueError("the closing Table 1 pair differs from the committed weekly receipt")
    for day in WEEKS:
        code = "20" + mmwr_week_code(day)
        detections, tests = closed[day]
        later_tests, later_detections = later[code]
        yield (
            day, code, *original.get(day, (None, None)), "table_1" if day == LAST else "figure_2",
            detections, tests, later_detections, later_tests, later_detections - detections, later_tests - tests,
        )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sources", type=Path, help="pinned Figure 2, PDF and national catalogue files")
    args = parser.parse_args()
    try:
        rows = list(audit(args.sources))
    except (OSError, ValueError, KeyError, IndexError, StopIteration, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
