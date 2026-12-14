#!/usr/bin/env python3
"""Reconcile the original, closing and catalogue vintages of 2015–16 PHAC RSV reports."""

import argparse
import csv
from datetime import date, timedelta
from io import StringIO
import json
from pathlib import Path

from audit_canada_rvdss_2014_15_season_close import FRENCH_FIELDS, NATIONAL_SHA
from audit_canada_rvdss_2016_17_figure_vintages import (
    DATE_FORMATS, GEOGRAPHIES, WINTERS, detection_bounds, figure_rows,
)
from check_canada_rvdss_early_regions import geographic_counts, html_table
from check_canada_rvdss_national import (
    COUNTS_FIELDS, CSV_FIELDS, SUBSET as NATIONAL, read_receipts, series, verified_source,
)
from check_canada_rvdss_ontario_vintages import CUMULATIVE_PINS, WEEKS, cumulative_rows
from check_surveillance_sources import mmwr_week_code
from compare_canada_rvdss_training_winters import all_peaks
from compare_canada_rvdss_winter_timing import AGGREGATE_SHA, EARLY_COUNTS, pinned_rows


DATA = EARLY_COUNTS.parents[2]
LEDGER = DATA / "canada-rvdss-2015-16-season-close-sources.csv"
AREAS = ("Canada", "Ontario", "Quebec")
WINTER = WINTERS["2015-16"]


def figure_pairs(path, digest, weeks, *, language="en"):
    areas, rows = figure_rows(
        path.read_bytes(), path.name, digest, weeks, date_format=DATE_FORMATS["ymd"], language=language,
    )
    if areas != GEOGRAPHIES:
        raise ValueError(f"{path.name}: Figure 2 does not include all seven areas")
    output = {name: {} for name, _ in areas}
    for week, printed_end, cells in rows:
        if week != printed_end:
            raise ValueError(f"{path.name}: Figure 2 date and week code disagree on {week}")
        for (name, _), (tested, percent) in zip(areas, zip(cells[::2], cells[1::2], strict=True), strict=True):
            if not tested.isdecimal():
                raise ValueError(f"{path.name}: invalid Figure 2 test count for {name} on {week}")
            tests = int(tested)
            detections, upper = detection_bounds(tests, percent)
            if detections is None or detections != upper:
                raise ValueError(f"{path.name}: nonunique Figure 2 detections for {name} on {week}")
            output[name][week] = detections, tests
        regions = (pairs[week] for name, pairs in output.items() if name != "Canada")
        if tuple(map(sum, zip(*regions, strict=True))) != output["Canada"][week]:
            raise ValueError(f"{path.name}: Figure 2 regions do not add to Canada on {week}")
    return output


def original_pairs(directory):
    ledger = {row["week_end"]: row for row in read_receipts(EARLY_COUNTS.with_name("sources.csv"))}
    committed = {
        (row["geography"], row["week_end"]): row for row in pinned_rows(
            EARLY_COUNTS,
            {"report_week", "week_end", "week_start", "geography", "tests", "detections", "count_status"},
            AGGREGATE_SHA,
        ) if row["geography"] in AREAS
    }
    output = {area: {} for area in AREAS}
    for week in WEEKS:
        day = week.isoformat()
        pin = ledger[day]
        path = directory / pin["filename"]
        ending, code, rows = html_table(path, path.read_bytes(), pin["table1_sha256"])
        if ending != week or code != "20" + mmwr_week_code(week):
            raise ValueError(f"{path.name}: Table 1 date or report code mismatch")
        counts = geographic_counts(rows)
        for area in AREAS:
            tests, detections, status = counts[area]
            expected = committed[area, day]
            if (
                status != "reported" or expected["count_status"] != status
                or tests == 0 or str(tests) != expected["tests"] or str(detections) != expected["detections"]
                or expected["report_week"] != code
                or date.fromisoformat(expected["week_start"]) != week - timedelta(days=6)
            ):
                raise ValueError(f"{path.name}: {area} Table 1 pair differs from the pinned original series")
            output[area][week] = detections, tests
    return output


def catalogue_pairs(directory, french_pin):
    english_pin, = (row for row in read_receipts(NATIONAL / "sources.csv") if row["first_year"] == "2015")
    english = series(csv.reader(StringIO(verified_source(directory, english_pin).decode("utf-8"))), CSV_FIELDS)
    french = series(csv.reader(StringIO(verified_source(directory, french_pin).decode("cp1252"))), FRENCH_FIELDS)
    published = {
        date.fromisoformat(row["week_end"]): row for row in pinned_rows(
            NATIONAL / "counts.csv", set(COUNTS_FIELDS), NATIONAL_SHA,
        ) if row["source_season"] == "2015–2016"
    }
    codes = ["20" + mmwr_week_code(week) for week in WEEKS]
    expected = {
        row["report_week"]: (int(row["tests"]), int(row["detections"])) for row in published.values()
    }
    if english != french or english != expected or list(english) != codes or list(published) != WEEKS:
        raise ValueError("national catalogue exports, committed extraction or native dates disagree")
    return {week: (english[code][1], english[code][0]) for week, code in zip(WEEKS, codes, strict=True)}


def summary(pairs):
    if any(pairs[week][1] <= 0 for week in WEEKS):
        raise ValueError("peak comparisons require positive test totals on the common 52-week support")
    detections, tests = map(sum, zip(*pairs.values(), strict=True))
    return {
        "detections": detections,
        "tests": tests,
        "weekly_peak": all_peaks(pairs, WEEKS, (0,)),
        "pooled_three_week_peak": all_peaks(pairs, WEEKS[1:-1], (-1, 0, 1)),
    }


def audit(directory):
    pins = {row["source"]: row for row in read_receipts(LEDGER)}
    close_path = directory / pins["figure_en"]["filename"]
    closed = figure_pairs(close_path, pins["figure_en"]["sha256"], WEEKS)
    french = pins["figure_fr"]
    if closed != figure_pairs(directory / french["filename"], french["sha256"], WEEKS, language="fr"):
        raise ValueError("English and French season-close Figure 2 pairs disagree")
    april_pin, = (row for row in read_receipts(DATA / "canada-rvdss-2015-16-figure-sources.csv")
                  if row["issue_week_end"] == WINTER[-1].isoformat())
    april = figure_pairs(directory / f"{WINTER[-1]}.html", april_pin["figure2_sha256"], WINTER)
    close_cumulative_pin, = (row for row in read_receipts(CUMULATIVE_PINS)
                             if row["week_end"] == WEEKS[-1].isoformat())
    cumulative = geographic_counts(cumulative_rows(
        close_path, close_path.read_bytes(), close_cumulative_pin["table2_sha256"], WEEKS[-1],
    ))
    original = original_pairs(directory)
    catalogue = catalogue_pairs(directory, pins["catalogue_fr"])
    output = {}
    for area in AREAS:
        vintages = {"original_table_1": original[area], "closing_figure_2": closed[area]}
        if area == "Canada":
            vintages["catalogue"] = catalogue
        tests, detections, _ = cumulative[area]
        output[area] = {
            "season_totals_and_peaks": {name: summary(pairs) for name, pairs in vintages.items()},
            "closing_table_2": (detections, tests),
            "april_and_closing_figure_matches_on_29_winter_weeks": sum(
                april[area][week] == closed[area][week] for week in WINTER
            ),
            "weeks": [
                {"week_end": week.isoformat(), "report_week": "20" + mmwr_week_code(week),
                 **{name: pairs[week] for name, pairs in vintages.items()}}
                for week in WEEKS
            ],
        }
    output["Canada"]["closing_table_2_regional_sum"] = tuple(
        map(sum, zip(*((detections, tests) for area, (tests, detections, _) in cumulative.items()
                       if area != "Canada"), strict=True))
    )
    return output


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sources", type=Path, help="original 2015–16 HTML reports, French closing HTML and catalogue CSVs")
    args = parser.parse_args()
    try:
        result = audit(args.sources)
    except (OSError, ValueError, KeyError, IndexError, StopIteration, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(result, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
