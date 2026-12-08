#!/usr/bin/env python3
"""Compare observed RSV reporting peaks on shared training-week support."""

import argparse
from collections import defaultdict
import csv
from datetime import date, timedelta
from fractions import Fraction
from pathlib import Path
import sys

from check_pilot_weather_join import WEEK_FIELDS, panel_weeks
from compare_canada_rvdss_winter_timing import (
    AGGREGATE_SHA, EARLY_COUNTS, PANEL_SHA, pinned_rows, store_pair,
)


LIBRARY_COUNTS = EARLY_COUNTS.parent.parent / "canada-rvdss-library-archive" / "counts.csv"
LIBRARY_SHA = "d19808d2495183eea1c5e573cbafdb80f6000db54bdf6d1a47fb85e2db296acf"
PROVINCES = ("Ontario", "Quebec")
US_REGIONS = ("hhs1", "hhs5")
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


def all_peaks(weeks, centres, offsets):
    rates = {}
    for centre in centres:
        count, denominator = map(sum, zip(*(weeks[centre + offset * WEEK] for offset in offsets)))
        rates[centre] = Fraction(count, denominator)
    maximum = max(rates.values())
    return "|".join(day.isoformat() for day, rate in sorted(rates.items()) if rate == maximum)


def compare(pilot):
    windows = [{start + week * WEEK for week in range(29)} for start in WINDOW_STARTS]
    by_location = observations(pilot, set.union(*windows))
    for window in windows:
        first, last = min(window), max(window)
        common = window.intersection(*(by_location[location] for location in (*PROVINCES, *US_REGIONS)))
        centres = {day for day in common if day - WEEK in common and day + WEEK in common}
        if not centres:
            raise ValueError(f"{first}: no complete three-week window on common support")
        for location in (*PROVINCES, *US_REGIONS):
            weeks = by_location[location]
            local = window.intersection(weeks)
            yield (
                f"{first.year}-{last.year}", location, first, last, len(window), len(local),
                len(common), len(centres), "|".join(day.isoformat() for day in sorted(window - local)),
                all_peaks(weeks, common, (0,)), all_peaks(weeks, centres, (-1, 0, 1)),
            )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("pilot", type=Path, help="weekly.csv from the verified pilot staging bundle")
    args = parser.parse_args()
    try:
        rows = list(compare(args.pilot))
    except (OSError, ValueError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
