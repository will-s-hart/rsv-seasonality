#!/usr/bin/env python3
"""Compare recorded surveillance peaks on a common 2015–2016 winter window."""

import argparse
from collections import Counter, defaultdict
import csv
from datetime import date, timedelta
from fractions import Fraction
from pathlib import Path
import sys

from check_pilot_weather_join import WEEK_FIELDS, panel_weeks, read_table


FIRST, LAST = date(2015, 10, 10), date(2016, 4, 23)
DATES = [FIRST + timedelta(weeks=i) for i in range((LAST - FIRST).days // 7 + 1)]
TRAIN_END = date(2016, 12, 31)
AGGREGATES = ("Atlantic", "British Columbia", "Ontario", "Prairies", "Quebec")
EARLY_COUNTS = Path(__file__).resolve().parents[1] / "data/pilots/canada-rvdss-early/counts.csv"
CROSSWALK_SHA = "c8255af6cdd06d9c442fbca68926249b2e27dc86252ebcf27cc71ed0129fc261"
PANEL_SHA = "bd99a425b5c5701c1c2f4b3483902e384de0be847c0547f66fd63bad91a2fe1e"
AGGREGATE_SHA = "e76c040c2d15fae9d94fc3d4bca9bc06ccb35d8b41ea2e61772bb3235fbd506d"


def pinned_rows(path, fields, expected):
    rows, digest = read_table(path, fields)
    if digest != expected:
        raise ValueError(f"{path.name}: SHA-256 differs from the verified winter inputs")
    return rows


def lab_eligible(tests, detections):
    return bool(tests and detections and int(tests) > 0 and 0 <= int(detections) <= int(tests))


def store_pair(series, key, count, denominator, test_counts):
    pair = int(count), int(denominator)
    if key in series or pair[0] < 0 or pair[1] <= 0 or (test_counts and pair[0] > pair[1]):
        raise ValueError(f"{key}: duplicate key or invalid observation pair")
    series[key] = pair


def collect(pilot, crosswalk):
    series = defaultdict(dict)
    rows = pinned_rows(pilot, WEEK_FIELDS | {"count", "denominator"}, PANEL_SHA)
    panel_weeks(rows)
    for row in rows:
        location = row["location_id"]
        japan = location.startswith("JP-")
        day = date.fromisoformat(row["week_end"]) - timedelta(days=int(japan))
        if day in DATES:
            title = "NESID reports per site" if japan else "NREVSS PCR positivity"
            store_pair(series[title, location], day, row["count"], row["denominator"], not japan)
    rows = pinned_rows(EARLY_COUNTS, {"week_end", "geography", "tests", "detections"}, AGGREGATE_SHA)
    for row in rows:
        day, place = date.fromisoformat(row["week_end"]), row["geography"]
        if day in DATES and place in AGGREGATES:
            weeks = series["PHAC original aggregate", place]
            if row["tests"] and row["detections"]:
                store_pair(weeks, day, row["detections"], row["tests"], True)

    rows = pinned_rows(crosswalk, {"week_end", "province", "api_label", "api_tests", "api_detections",
                                  "phac_tests", "phac_detections"}, CROSSWALK_SHA)
    support = Counter(row["api_label"] for row in rows if row["week_end"] <= TRAIN_END.isoformat()
                      and lab_eligible(row["api_tests"], row["api_detections"]))
    labels = {label for label, count in support.items() if count == 70}
    by_date = defaultdict(dict)
    membership = defaultdict(set)
    for row in rows:
        label, place = row["api_label"], row["province"]
        if label not in labels:
            continue
        membership[place].add(label)
        day = date.fromisoformat(row["week_end"])
        if day in DATES and lab_eligible(row["phac_tests"], row["phac_detections"]):
            store_pair(by_date[place, day], label, row["phac_detections"], row["phac_tests"], True)
    for place, expected in membership.items():
        for day in DATES:
            week = by_date[place, day]
            if week.keys() != expected:
                raise ValueError(f"{place} on {day}: incomplete original PHAC cohort")
            count, denominator = map(sum, zip(*week.values()))
            store_pair(series["PHAC fixed contributor cohort", place], day, count, denominator, True)
    return series


def summarize(weeks):
    missing = [day for day in DATES if day not in weeks]
    exposure = sum(pair[1] for pair in weeks.values())
    if missing:
        return len(weeks), exposure, "|".join(day.isoformat() for day in missing), "", "", "", ""

    def peaks(width):
        rates = {}
        for i in range(width // 2, len(DATES) - width // 2):
            days = DATES[i - width // 2:i + width // 2 + 1]
            count, denominator = map(sum, zip(*(weeks[day] for day in days)))
            rates[DATES[i]] = Fraction(count, denominator)
        maximum = max(rates.values())
        return [day for day, rate in rates.items() if rate == maximum]
    weekly = peaks(1)
    pooled = peaks(3)
    return (len(weeks), exposure, "",
            "|".join(day.isoformat() for day in weekly), bool({FIRST, LAST} & set(weekly)),
            "|".join(day.isoformat() for day in pooled), bool({DATES[1], DATES[-2]} & set(pooled)))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("pilot", type=Path, help="weekly.csv from the verified pilot staging bundle")
    parser.add_argument("crosswalk", type=Path, help="pinned PHAC/API contributor pair export")
    args = parser.parse_args()
    try:
        series = collect(args.pilot, args.crosswalk)
        rows = [(*key, *summarize(weeks)) for key, weeks in sorted(series.items())]
    except (ValueError, OSError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(("stream", "location", "weeks", "summed_denominator", "missing_saturdays", "weekly_peak_saturday",
                     "weekly_boundary_peak", "pooled_three_week_peak_saturday", "pooled_boundary_peak"))
    writer.writerows(rows)


if __name__ == "__main__":
    main()
