#!/usr/bin/env python3
"""Verify bilingual PHAC Figure 2 revisions around the December 2013 archive gap."""

import argparse
import csv
from datetime import date, datetime, timedelta
from pathlib import Path
import sys

from lxml import html

from audit_canada_rvdss_2013_holiday import MISSING, PREVIOUS, SEASON_START, provincial_issues
from audit_canada_rvdss_2014_holiday import federal_issue
from audit_canada_rvdss_2014_holiday_figures import GEOGRAPHIES, OUTPUT_COLUMNS, candidate_counts, figure_rows
from check_canada_rvdss_early_regions import SUBSET
from check_canada_rvdss_library_archive import normalized
from check_canada_rvdss_quebec_assays import csv_rows, sum_counts
from check_japan_preliminary_sentinel_sites import verified_bytes
from check_surveillance_sources import mmwr_week_code
from compare_canada_rvdss_training_winters import PROVINCES, US_REGIONS, WEEK, WINDOW_STARTS, all_peaks, observations
from compare_canada_rvdss_winter_timing import pinned_rows


DEC28, JAN04, JAN11 = (date(2013, 12, 28), date(2014, 1, 4), date(2014, 1, 11))
EDITIONS = (DEC28, JAN04, JAN11)
FIRST = SEASON_START + timedelta(days=6)
LEDGER = SUBSET.parents[1] / "canada-rvdss-2013-holiday-figure-sources.csv"
NATIONAL = SUBSET.parent / "canada-rvdss-national" / "counts.csv"
NATIONAL_SHA = "a3e3c95be6a47992b1a061143d4d585ebef717ad23293ca805d68fdf2e7c380c"
QUEBEC = ("federal_region", "Quebec")
MONTREAL = ("quebec_group", "Montréal-Laval")
OUTPUT_FIELDS = (*OUTPUT_COLUMNS, "change_detections_from_previous_edition", "change_tests_from_previous_edition")


def read_edition(figure_directory, edition, sources):
    rows = {}
    week = int(mmwr_week_code(edition)[-2:])
    for language in ("en", "fr"):
        source = sources[edition, language]
        path = figure_directory / source["filename"]
        contents = verified_bytes(path, source["sha256"])
        if len(contents) != int(source["bytes"]):
            raise ValueError(f"{path.name}: archived Figure 2 byte count differs")
        if language == "fr":
            heading = normalized(html.fromstring(contents).xpath("string(//h1)"))
            month = {1: "janvier", 8: "août", 12: "décembre"}[edition.month]
            if not heading.endswith(f"semaine {week} - se terminant le {edition.day} {month}, {edition.year}"):
                raise ValueError(f"{path.name}: unexpected French Figure 2 edition heading")
        rows[language] = figure_rows(contents, language, edition)
    if rows["en"] != rows["fr"]:
        raise ValueError(f"{edition}: English and French Figure 2 rows differ")

    figure = {}
    for label, printed_date, *cells in rows["en"]:
        day = datetime.strptime(printed_date, "%d-%m-%Y").date()
        if day in figure or int(label) != int(mmwr_week_code(day)[-2:]):
            raise ValueError(f"{edition}, {day}: duplicate date or inconsistent printed week")
        regional = {}
        for geography, tests, percent in zip(GEOGRAPHIES, cells[::2], cells[1::2], strict=True):
            n = int(tests)
            # A verified zero exposure and its printed 0.00 encode the pair 0/0.
            candidates = (0,) if n == 0 and percent == "0.00" else candidate_counts(n, percent)
            if len(candidates) != 1:
                raise ValueError(f"{edition}, {day}, {geography}: expected a unique integer count")
            regional[geography] = (candidates[0], n, percent)
        total = sum_counts(regional[geography][:2] for geography in GEOGRAPHIES[1:])
        if regional["Canada"][:2] != total:
            raise ValueError(f"{edition}, {day}: country and regional pairs disagree")
        figure[day] = label, regional

    expected = tuple(FIRST + timedelta(weeks=i) for i in range((edition - FIRST).days // 7 + 1))
    if tuple(figure) != expected:
        raise ValueError(f"{edition}: Figure 2 does not cover the complete native Saturday calendar")
    return figure


def subtract(later, earlier):
    return tuple(a - b for a, b in zip(later, earlier, strict=True))


def verify_controls(figures, federal_directory, inspq_directory):
    def pair(edition, day, geography):
        return figures[edition][day][1][geography][:2]

    receipts = {date.fromisoformat(row["week_end"]): row for row in csv_rows(SUBSET / "sources.csv")}
    if receipts[MISSING]["source_status"] != "http_404" or receipts[MISSING]["filename"]:
        raise ValueError(f"{MISSING}: original federal issue availability changed")
    cum = {}
    table_ones = {}
    for day in (PREVIOUS, *EDITIONS):
        receipt = receipts[day]
        weekly, cum[day] = federal_issue(
            federal_directory / receipt["filename"], receipt, day, season_start=SEASON_START,
        )
        table_ones[day] = weekly
        if day in figures:
            for geography in GEOGRAPHIES:
                key = "federal_region", geography
                if pair(day, day, geography) != weekly[key]:
                    raise ValueError(f"{day}, {geography}: current Figure 2 and Table 1 differ")
                if sum_counts(pair(day, native, geography) for native in figures[day]) != cum[day][key]:
                    raise ValueError(f"{day}, {geography}: Figure 2 sum and Table 2 differ")

    native_inspq = provincial_issues(inspq_directory)
    if (pair(DEC28, MISSING, "Quebec") != native_inspq[MISSING][QUEBEC]
            or pair(JAN04, DEC28, "Quebec") != native_inspq[DEC28][QUEBEC]
            or pair(DEC28, DEC28, "Quebec") != (0, 0)
            or pair(JAN11, MISSING, "Quebec") != pair(JAN04, MISSING, "Quebec")
            or pair(JAN11, DEC28, "Quebec") != pair(JAN04, DEC28, "Quebec")):
        raise ValueError("Quebec Figure 2 holiday rows differ from the INSPQ or follow-up controls")
    for key, local in native_inspq[MISSING].items():
        residual = subtract(subtract(cum[DEC28][key], cum[PREVIOUS][key]), table_ones[DEC28][key])
        if residual != local:
            raise ValueError(f"{key}: December 28 cumulative adjustment differs from December 21 INSPQ")
    revision = subtract(pair(JAN04, MISSING, "Quebec"), pair(DEC28, MISSING, "Quebec"))
    for key, local in native_inspq[DEC28].items():
        residual = subtract(subtract(cum[JAN04][key], cum[DEC28][key]), table_ones[JAN04][key])
        extra = subtract(residual, local)
        if extra != (revision if key in (QUEBEC, MONTREAL) else (0, 0)):
            raise ValueError(f"{key}: January 4 cumulative adjustment fails the Quebec reconciliation")

    national = {
        date.fromisoformat(row["week_end"]): (int(row["detections"]), int(row["tests"]))
        for row in pinned_rows(NATIONAL, {"week_end", "detections", "tests"}, NATIONAL_SHA)
    }
    for day in (MISSING, DEC28):
        if pair(JAN11, day, "Canada") != national[day]:
            raise ValueError(f"{day}: January 11 Figure 2 and national seasonal workbook differ")


def reconcile(figure_directory, federal_directory, inspq_directory):
    rows = csv_rows(LEDGER)
    sources = {(date.fromisoformat(row["edition_week_end"]), row["language"]): row for row in rows}
    if len(rows) != len(sources) or sources.keys() != {(day, lang) for day in EDITIONS for lang in ("en", "fr")}:
        raise ValueError("expected one English and one French Figure 2 receipt per edition")
    figures = {day: read_edition(figure_directory, day, sources) for day in EDITIONS}
    verify_controls(figures, federal_directory, inspq_directory)

    previous = {}
    for edition, figure in figures.items():
        for day, (label, regional) in figure.items():
            for geography, (detections, tests, percent) in regional.items():
                change = subtract((detections, tests), previous[day][1][geography][:2]) if day in previous else ("", "")
                yield edition, day, "20" + mmwr_week_code(day), label, geography, tests, percent, detections, *change
        previous = figure


def provincial_timing(rows, pilot):
    calendar = {WINDOW_STARTS[0] + i * WEEK for i in range(29)}
    original = observations(pilot, calendar)
    revised = {place: pairs.copy() for place, pairs in original.items()}
    for edition, day, _, _, geography, tests, _, detections, _, _ in rows:
        if edition == JAN11 and day in (MISSING, DEC28) and geography in PROVINCES:
            revised[geography][day] = detections, tests
    locations = (*PROVINCES, *US_REGIONS)
    for vintage, observations_by_location in (("original_table_1", original), ("jan11_figure_holidays", revised)):
        common = calendar.intersection(*(observations_by_location[location] for location in locations))
        centres = {day for day in common if day - WEEK in common and day + WEEK in common}
        if not centres:
            raise ValueError(f"{vintage}: no complete three-week windows")
        for location in locations:
            peak = all_peaks(observations_by_location[location], centres, (-1, 0, 1))
            yield vintage, location, len(common), len(centres), peak


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("figures", type=Path, help="six pinned bilingual Figure 2 HTML captures")
    parser.add_argument("federal", type=Path, help="four original PHAC Table 1 and 2 PDFs")
    parser.add_argument("inspq", type=Path, help="four original INSPQ PDFs")
    parser.add_argument("--timing", type=Path, metavar="PILOT_WEEKLY",
                        help="compare pooled peaks with and without the two holiday Figure 2 rows")
    args = parser.parse_args()
    fields = OUTPUT_FIELDS
    try:
        rows = list(reconcile(args.figures, args.federal, args.inspq))
        if args.timing:
            rows = list(provincial_timing(rows, args.timing))
            fields = ("vintage", "location", "common_weeks", "complete_three_week_centres", "pooled_peak_week_end")
    except (OSError, ValueError, IndexError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(fields)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
