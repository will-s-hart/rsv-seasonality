#!/usr/bin/env python3
"""Measure the December gap and later PHAC revisions on the 2014–15 winter calendar."""

import argparse
import csv
from datetime import date, datetime
from fractions import Fraction
from math import ceil, floor
from pathlib import Path
import re
import sys

from lxml import html

from check_canada_rvdss_library_archive import date_in_label, normalized
from check_japan_preliminary_sentinel_sites import verified_bytes
from compare_canada_rvdss_training_winters import (
    PROVINCES, US_REGIONS, WEEK, WINDOW_STARTS, all_peaks, observations,
)
from compare_canada_rvdss_winter_timing import AGGREGATE_SHA, EARLY_COUNTS, pinned_rows, store_pair


LEDGER = EARLY_COUNTS.parents[2] / "canada-rvdss-2014-15-winter-figure-sources.csv"
HOLIDAY = date(2014, 12, 27)
SEASON_START = date(2014, 8, 30)
EDITIONS = (date(2015, 4, 25), date(2015, 5, 2), date(2015, 5, 9))
PLACES = (*PROVINCES, *US_REGIONS)
GEOGRAPHIES = ("Canada", "Atlantic", "Quebec", "Ontario", "Prairies", "British Columbia")
TABLE_COLUMNS = tuple(
    column for label in ("Canada", "At", "QC", "ON", "Pr", "BC")
    for column in (f"{label} Tests", "RSV%")
)
FIELDS = (
    "comparison", "edition_week_end", "location", "common_weeks", "three_week_centres",
    "detections_on_support", "tests_on_support", "changed_common_pairs",
    "weekly_peak", "three_week_peak",
)


def table_rows(source, edition, language):
    document = html.fromstring(source)
    if language == "en" and date_in_label(document.xpath("string(//h1)")) != edition:
        raise ValueError(f"{edition}: Figure 2 heading has a different issue date")
    table, = document.xpath("//table[@id='g2']")
    date_columns = ("Week", "Week End") if language == "en" else ("Semaine", "Fin de la semaine")
    headings = tuple(normalized(cell.text_content()) for cell in table.xpath("./thead/tr/th"))
    if headings != (*date_columns, *TABLE_COLUMNS):
        raise ValueError(f"{edition}: unexpected Figure 2 columns")
    return [
        tuple(normalized(cell.text_content()) for cell in row.xpath("./td"))
        for row in table.xpath("./tbody/tr")
    ]


def candidate_counts(tests, percent):
    if tests <= 0 or re.fullmatch(r"[0-9]{1,3}\.[0-9]{2}", percent) is None:
        raise ValueError(f"invalid tests or printed percentage: {tests}, {percent!r}")
    centre = Fraction(percent) / 100
    half_step = Fraction(1, 20_000)
    return range(max(0, ceil((centre - half_step) * tests)),
                 min(tests, floor((centre + half_step) * tests)) + 1)


def verify_edition_row(row, controls, edition):
    """Check the two provincial pairs and other published same-issue controls."""
    for position, name in enumerate(GEOGRAPHIES):
        tests = int(row[2 + 2 * position])
        detections, published_tests = controls[edition, name]
        if tests != published_tests or detections not in candidate_counts(tests, row[3 + 2 * position]):
            raise ValueError(f"{edition}, {name}: Figure 2 differs from same-issue Table 1")


def archive_figures(directory, calendar):
    with LEDGER.open(encoding="utf-8", newline="") as stream:
        ledger = list(csv.DictReader(stream, strict=True))
    controls = {
        (date.fromisoformat(row["week_end"]), row["geography"]): (int(row["detections"]), int(row["tests"]))
        for row in pinned_rows(EARLY_COUNTS, {"week_end", "geography", "tests", "detections"}, AGGREGATE_SHA)
        if date.fromisoformat(row["week_end"]) in EDITIONS and row["geography"] in GEOGRAPHIES
    }
    tables = {}
    for receipt in ledger:
        key = date.fromisoformat(receipt["edition_week_end"]), receipt["language"]
        if key in tables:
            raise ValueError(f"duplicate Figure 2 source: {key}")
        source = verified_bytes(directory / receipt["filename"], receipt["sha256"])
        tables[key] = table_rows(source, *key)
    if set(tables) != {(edition, language) for edition in EDITIONS for language in ("en", "fr")}:
        raise ValueError("the Figure 2 ledger should contain one source per edition and language")
    for edition in EDITIONS:
        rows = tables[edition, "en"]
        if rows != tables[edition, "fr"]:
            raise ValueError(f"{edition}: English and French Figure 2 tables differ")
        days = [datetime.strptime(row[1], "%d-%m-%Y").date() for row in rows]
        expected = [SEASON_START + week * WEEK for week in range((edition - SEASON_START) // WEEK + 1)]
        if days != expected:
            raise ValueError(f"{edition}: unexpected native dates in Figure 2")
        verify_edition_row(rows[-1], controls, edition)
        counts = {name: {} for name in PROVINCES}
        for day, row in zip(days, rows, strict=True):
            if day not in calendar:
                continue
            for name in PROVINCES:
                position = GEOGRAPHIES.index(name)
                tests = int(row[2 + 2 * position])
                candidates = candidate_counts(tests, row[3 + 2 * position])
                if len(candidates) != 1:
                    raise ValueError(f"{edition}, {day}, {name}: Figure 2 needs a unique count")
                store_pair(counts[name], day, candidates[0], tests, True)
        yield edition, counts


def comparison_rows(name, edition, counts, support, original):
    centres = {day for day in support if day - WEEK in support and day + WEEK in support}
    for place in PLACES:
        series = counts[place]
        positives, tests = map(sum, zip(*(series[day] for day in support)))
        changed = sum(series[day] != original[place][day] for day in support.intersection(original[place]))
        yield (
            name, edition, place, len(support), len(centres), positives, tests, changed,
            all_peaks(series, support, (0,)), all_peaks(series, centres, (-1, 0, 1)),
        )


def compare(pilot, directory):
    calendar = {WINDOW_STARTS[1] + index * WEEK for index in range(29)}
    original = observations(pilot, calendar)
    common = calendar - {HOLIDAY}
    if any(original[place].keys() != common for place in PROVINCES):
        raise ValueError("the original PHAC calendar should omit only 27 December 2014")
    yield from comparison_rows("original_table1", None, original, common, original)
    for edition, revised in archive_figures(directory, calendar):
        holiday_only = {
            province: {**original[province], HOLIDAY: revised[province][HOLIDAY]} for province in PROVINCES
        }
        yield from comparison_rows("figure_holiday_only", edition, {**original, **holiday_only}, calendar, original)
        yield from comparison_rows("figure_original_support", edition, {**original, **revised}, common, original)
        yield from comparison_rows("figure_complete_support", edition, {**original, **revised}, calendar, original)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("weekly", type=Path, help="weekly.csv from the verified pilot staging bundle")
    parser.add_argument("figures", type=Path, help="six pinned PHAC Figure 2 HTML captures")
    args = parser.parse_args()
    try:
        rows = list(compare(args.weekly, args.figures))
    except (OSError, ValueError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
