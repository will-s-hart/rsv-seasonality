#!/usr/bin/env python3
"""Compare observed RSV reporting peaks on shared training-week support."""

import argparse
from collections import defaultdict
import csv
from datetime import date, timedelta
from fractions import Fraction
from pathlib import Path
import sys

from audit_canada_rvdss_week_support import COHORT_SIZE, FIRST_COHORT_WEEK
from check_pilot_weather_join import WEEK_FIELDS, panel_weeks
from compare_canada_rvdss_winter_timing import (
    AGGREGATE_SHA, CROSSWALK_SHA, EARLY_COUNTS, PANEL_SHA, lab_eligible, pinned_rows, store_pair,
)


LIBRARY_COUNTS = EARLY_COUNTS.parent.parent / "canada-rvdss-library-archive" / "counts.csv"
LIBRARY_SHA = "d19808d2495183eea1c5e573cbafdb80f6000db54bdf6d1a47fb85e2db296acf"
EARLY_COHORT_SHA = "5c1a61a86ade48552f63bd7ec253f43fc10e5272695571e9f3d6f7bdddaae56a"
PROVINCES = ("Ontario", "Quebec")
US_REGIONS = ("hhs1", "hhs5")
COHORTS = {province: f"{province} fixed cohort" for province in PROVINCES}
WINDOW_STARTS = (date(2013, 10, 12), date(2014, 10, 11), date(2015, 10, 10))
WEEK = timedelta(days=7)
FIELDS = ("winter", "location", "first_saturday", "last_saturday", "calendar_weeks",
          "local_eligible_weeks", "common_weeks", "common_three_week_centres",
          "local_missing_saturdays", "weekly_peak_on_common_support",
          "three_week_peak_on_common_support")


def observations(pilot, dates):
    counts = defaultdict(dict)
    rows = pinned_rows(pilot, WEEK_FIELDS | {"count", "denominator", "strict_period"}, PANEL_SHA)
    panel_weeks(rows)
    for row in rows:
        location, end = row["location_id"], date.fromisoformat(row["week_end"])
        if location in US_REGIONS and end in dates:
            if row["strict_period"] != "train":
                raise ValueError(f"{location} on {end}: expected complete training support")
            store_pair(counts[location], end, row["count"], row["denominator"], True)

    fields = {"week_end", "week_start", "geography", "tests", "detections", "count_status"}
    published = set()
    for path, pin in ((LIBRARY_COUNTS, LIBRARY_SHA), (EARLY_COUNTS, AGGREGATE_SHA)):
        for row in pinned_rows(path, fields, pin):
            location, end = row["geography"], date.fromisoformat(row["week_end"])
            if location not in PROVINCES or end not in dates:
                continue
            key = (location, end)
            if key in published or date.fromisoformat(row["week_start"]) != end - timedelta(days=6):
                raise ValueError(f"{key}: duplicate or invalid PHAC interval")
            published.add(key)
            if row["count_status"] == "reported" and int(row["tests"]) > 0:
                store_pair(counts[location], end, row["detections"], row["tests"], True)
    if any(counts[location].keys() != dates for location in US_REGIONS):
        raise ValueError("US PCR inputs do not cover the full comparison calendar")
    return counts


def cohort_contributor_observations(early_cohorts, crosswalk, dates):
    membership = defaultdict(set)
    by_week = defaultdict(dict)
    fields = {"week_end", "strict_period", "province", "contributor", "count_status", "tests", "detections"}
    for row in pinned_rows(early_cohorts, fields, EARLY_COHORT_SHA):
        place, label = row["province"], row["contributor"]
        membership[place].add(label)
        day = date.fromisoformat(row["week_end"])
        if day in dates and row["count_status"] == "eligible":
            if day >= FIRST_COHORT_WEEK or row["strict_period"] != "train":
                raise ValueError(f"{place} on {day}: expected earlier complete training support")
            store_pair(by_week[place, day], label, row["detections"], row["tests"], True)
    if {place: len(labels) for place, labels in membership.items()} != COHORT_SIZE:
        raise ValueError("Earlier cohort receipt has unexpected membership")

    fields = {"week_end", "province", "api_label", "phac_tests", "phac_detections"}
    for row in pinned_rows(crosswalk, fields, CROSSWALK_SHA):
        place, label = row["province"], row["api_label"]
        day = date.fromisoformat(row["week_end"])
        if day not in dates or label not in membership.get(place, ()):
            continue
        tests, detections = row["phac_tests"], row["phac_detections"]
        if day < FIRST_COHORT_WEEK:
            raise ValueError(f"{place} on {day}: overlapping cohort archives")
        if lab_eligible(tests, detections):
            store_pair(by_week[place, day], label, detections, tests, True)

    return {
        (place, day): contributors
        for (place, day), contributors in by_week.items()
        if contributors.keys() == membership[place]
    }


def cohort_observations(early_cohorts, crosswalk, dates):
    counts = {stream: {} for stream in COHORTS.values()}
    for (place, day), contributors in cohort_contributor_observations(early_cohorts, crosswalk, dates).items():
        count, denominator = map(sum, zip(*contributors.values()))
        store_pair(counts[COHORTS[place]], day, count, denominator, True)
    return counts


def all_peaks(weeks, centres, offsets):
    rates = {}
    for centre in centres:
        count, denominator = map(sum, zip(*(weeks[centre + offset * WEEK] for offset in offsets)))
        rates[centre] = Fraction(count, denominator)
    maximum = max(rates.values())
    return "|".join(day.isoformat() for day, rate in sorted(rates.items()) if rate == maximum)


def compare(pilot, cohort_inputs=None):
    windows = [{start + week * WEEK for week in range(29)} for start in WINDOW_STARTS]
    dates = set.union(*windows)
    by_location = observations(pilot, dates)
    locations = (*PROVINCES, *US_REGIONS)
    if cohort_inputs:
        early_cohorts, crosswalk = cohort_inputs
        by_location.update(cohort_observations(early_cohorts, crosswalk, dates))
        locations += tuple(COHORTS.values())
    for window in windows:
        first, last = min(window), max(window)
        common = window.intersection(*(by_location[location] for location in locations))
        centres = {day for day in common if day - WEEK in common and day + WEEK in common}
        if not centres:
            raise ValueError(f"{first}: no complete three-week window on common support")
        for location in locations:
            weeks = by_location[location]
            local = window.intersection(weeks)
            row = (
                f"{first.year}-{last.year}", location, first, last, len(window), len(local),
                len(common), len(centres), "|".join(day.isoformat() for day in sorted(window - local)),
                all_peaks(weeks, common, (0,)), all_peaks(weeks, centres, (-1, 0, 1)),
            )
            if cohort_inputs:
                row += (sum(weeks[day][1] for day in common),)
            yield row


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("pilot", type=Path, help="weekly.csv from the verified pilot staging bundle")
    parser.add_argument("--fixed-cohorts", nargs=2, type=Path, metavar=("EARLY", "CROSSWALK"),
                        help="pinned earlier fixed cohort audit and later PHAC/API pair export")
    args = parser.parse_args()
    try:
        rows = list(compare(args.pilot, args.fixed_cohorts))
    except (OSError, ValueError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    fields = FIELDS + ("tests_on_common_support",) if args.fixed_cohorts else FIELDS
    writer.writerow(fields)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
