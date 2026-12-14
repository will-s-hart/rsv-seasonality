#!/usr/bin/env python3
"""Trace Ontario's 2018–19 RSV revisions across the holiday and final issues."""

import argparse
from datetime import date, timedelta
import json
from pathlib import Path

from lxml import html

from audit_canada_rvdss_ontario_2019_figure_revisions import bilingual_bounds, read_figure
from audit_canada_rvdss_ontario_2019_gaps import PROVINCE, published_ontario
from audit_canada_rvdss_week_support import PILOTS, read_aggregate_pairs
from check_canada_rvdss_lab_crosswalk import csv_rows, label_map
from check_surveillance_sources import require


SOURCES = PILOTS.parent / "canada-rvdss-ontario-2018-19-revision-sources.csv"
FIRST = date(2018, 9, 1)
HOLIDAY_ISSUES = (date(2018, 12, 15), date(2018, 12, 22), date(2018, 12, 29), date(2019, 1, 5))
SEASON_END = date(2019, 8, 24)
NEXT_SEASON = date(2019, 8, 31)
ISSUES = (*HOLIDAY_ISSUES, SEASON_END, NEXT_SEASON)
FRENCH_OMISSIONS = {
    **{day: {FIRST + timedelta(weeks=offset) for offset in range(3)} for day in HOLIDAY_ISSUES},
    SEASON_END: {date(2019, 4, 27)},
}


def read_issue(directory, receipt, week, aliases):
    figures, tables = {}, {}
    first = NEXT_SEASON if week == NEXT_SEASON else FIRST
    for language in ("en", "fr"):
        path = directory / f"{week}-{language}.html"
        document = html.fromstring(path.read_bytes(), parser=html.HTMLParser(encoding="utf-8"))
        tables[language] = [
            published_ontario(document, language, table, receipt, week, aliases, first_week=first)
            for table in (1, 2)
        ]
        figures[language] = read_figure(
            path, language, week, receipt[f"{language}_figure3_sha256"], first_week=first,
            omitted_french_weeks=FRENCH_OMISSIONS.get(week, set()),
        )
    require(tables["en"] == tables["fr"], f"{week}: bilingual Ontario tables disagree")
    weekly, cumulative = tables["en"]
    require(weekly.keys() == cumulative.keys(), f"{week}: weekly and cumulative rosters disagree")
    english, french = figures["en"], figures["fr"]
    bounds = bilingual_bounds(english, french)
    figure_tests = {day: row[1] for day, row in english.items()}
    current_tests, current_detections = weekly[PROVINCE][1:3]
    low, high = bounds[week]
    require(current_tests == figure_tests[week] and low is not None and low <= current_detections <= high,
            f"{week}: current figure pair differs from Table 1")
    require(all(low is not None for low, _ in bounds.values()), f"{week}: figure has an impossible detection count")
    return weekly, cumulative, figure_tests, bounds


def holiday_revisions(issues):
    revisions = []
    for earlier, week in zip(HOLIDAY_ISSUES[:-1], HOLIDAY_ISSUES[1:], strict=True):
        _, previous, previous_tests, previous_bounds = issues[earlier]
        weekly, cumulative, figure_tests, bounds = issues[week]
        require(previous.keys() == cumulative.keys(), f"{week}: reporting roster changed")
        lab_changes = {}
        for label, (_, tests, detections, *_) in weekly.items():
            before = previous[label][1:3]
            after = cumulative[label][1:3]
            changes = [a - b - (c or 0) for a, b, c in zip(after, before, (tests, detections), strict=True)]
            if any(changes):
                lab_changes[label] = changes
        week_changes = {}
        for report_week, old_tests in previous_tests.items():
            old_min, old_max = previous_bounds[report_week]
            new_min, new_max = bounds[report_week]
            new_tests = figure_tests[report_week]
            if (old_tests, old_min, old_max) != (new_tests, new_min, new_max):
                require(old_min == old_max and new_min == new_max, f"{week}: change lacks an exact figure pair")
                week_changes[str(report_week)] = [new_tests - old_tests, new_min - old_min]
        totals = [sum(changes[index] for changes in week_changes.values()) for index in (0, 1)]
        require(totals == lab_changes.get(PROVINCE, [0, 0]), f"{week}: figure revisions differ from Table 2")
        revisions.append({"issue_week_end": str(week), "earlier_report_week_changes": week_changes,
                          "cumulative_label_residuals": lab_changes})
    return revisions


def season_summary(issues, originals):
    _, cumulative, figure_tests, bounds = issues[SEASON_END]
    next_weekly, next_cumulative, _, _ = issues[NEXT_SEASON]
    end_tests, end_detections = cumulative[PROVINCE][1:3]
    extra = next_weekly[PROVINCE][1:3]
    require(extra == next_cumulative[PROVINCE][1:3], "31 August did not reset the cumulative table")
    require(extra == originals[NEXT_SEASON], "31 August differs from the original archive")
    require(sum(figure_tests.values()) == end_tests, "final figure tests differ from cumulative Table 2")
    sum_low, sum_high = map(sum, zip(*bounds.values(), strict=True))
    require(sum_low <= end_detections <= sum_high, "final cumulative detections outside the figure bounds")
    rows = {}
    for week, tests in figure_tests.items():
        original_tests, original_detections = originals[week]
        low, high = bounds[week]
        rows[str(week)] = {
            "original": [original_tests, original_detections], "figure_tests": tests,
            "figure_detection_bounds": [low, high],
            "detection_bounds_given_cumulative": [
                max(low, end_detections - (sum_high - high)),
                min(high, end_detections - (sum_low - low)),
            ],
        }
    prior = [originals[week] for week in figure_tests]
    original_tests, original_detections = map(sum, zip(*prior, strict=True))
    return {
        "figure_detection_total_bounds": [sum_low, sum_high],
        "season_table2": [end_tests, end_detections], "original_season_total": [original_tests, original_detections],
        "next_season_first_week": extra, "aligned_pho_total": [end_tests + extra[0], end_detections + extra[1]],
        "weeks": rows,
    }


def audit(directory):
    aliases, provinces = label_map()
    ontario_aliases = {alias: key for alias, key in aliases.items() if provinces[key] == PROVINCE}
    sources = csv_rows(SOURCES)
    require([date.fromisoformat(row["week_end"]) for row in sources] == list(ISSUES), "unexpected issue ledger dates")
    _, _, pairs = read_aggregate_pairs()
    originals = {day: (tests, detected) for (day, province), (detected, tests) in pairs.items() if province == PROVINCE}
    issues = {day: read_issue(directory, source, day, ontario_aliases)
              for day, source in zip(ISSUES, sources, strict=True)}
    for day, (weekly, _, _, _) in issues.items():
        require(weekly[PROVINCE][1:3] == originals[day], f"{day}: current pair differs from the original archive")
    return {"units": ["tests", "detections"], "final_figure": season_summary(issues, originals),
            "holiday_editions": holiday_revisions(issues)}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sources", type=Path, help="pinned PHAC issues named YYYY-MM-DD-en.html or YYYY-MM-DD-fr.html")
    args = parser.parse_args()
    try:
        result = audit(args.sources)
    except (OSError, ValueError, KeyError, IndexError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(result, indent=2))


if __name__ == "__main__":
    main()
