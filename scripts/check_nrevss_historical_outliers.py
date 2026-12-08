#!/usr/bin/env python3
"""Replay historical NREVSS source flags and pilot training reference choices."""

import argparse
from collections import defaultdict
import csv
from datetime import date, timedelta
from hashlib import sha256
from io import StringIO
from pathlib import Path
import sys

import check_surveillance_sources as surveillance
from audit_nrevss_pcr_screen_support import REGIONS
from check_weekly_cutoffs import RETROSPECTIVE_CUTOFFS


# First week endings of the native CDC seasons, through the first excluded season.
SEASON_STARTS = (
    ("1213", date(2012, 7, 7)),
    ("1314", date(2013, 7, 6)),
    ("1415", date(2014, 7, 5)),
    ("1516", date(2015, 7, 4)),
    ("1617", date(2016, 7, 9)),
    ("1718", date(2017, 7, 8)),
)
WEEK = timedelta(days=7)
FIELDS = (
    "testtype", "hhs_region", "season", "source_week", "week_end", "source_flag",
    "sample_tests_flag", "sample_detections_flag", "sample_one_sided_flag",
    "population_two_sided_flag",
)
TRAINING_FIELDS = (
    "hhs_region", "season", "source_week", "week_start", "week_end", "source_flag",
    "cutoff_reference_weeks", "cutoff_tests_flag", "cutoff_detections_flag",
    "training_reference_weeks", "training_tests_flag", "training_detections_flag",
)


def three_sigma_flags(values, *, sample=True, two_sided=True):
    n = len(values)
    total = sum(values)
    # Compare squared deviations using integers to preserve the strict boundary.
    scaled_variance = n * sum(value ** 2 for value in values) - total ** 2
    limit = 9 * n * scaled_variance
    degrees = n - 1 if sample else n
    deviations = (n * value - total for value in values)
    return [
        int((two_sided or deviation > 0) and degrees * deviation ** 2 > limit)
        for deviation in deviations
    ]


def native_season_weeks():
    for (season, first), (_, next_first) in zip(SEASON_STARTS, SEASON_STARTS[1:]):
        yield season, [first + index * WEEK for index in range((next_first - first) // WEEK)]


def replay_rows(source):
    seasons = {code for code, _ in SEASON_STARTS[:-1]}
    by_season = defaultdict(list)
    for row in source:
        if row["season"] in seasons:
            by_season[row["season"]].append(row)

    for season, week_ends in native_season_weeks():
        groups, codes, _ = surveillance.parse_nrevss(
            by_season[season], week_ends=week_ends, require_positive_pcr_tests=False,
        )
        surveillance.require(
            len(by_season[season]) == len(week_ends) * len(groups), f"{season}: source row count"
        )
        for (method, region), observations in groups.items():
            surveillance.require(observations.keys() == codes.keys(), f"{method} R{region} {season}: coverage")
            detected, tested, source_flags = zip(*(observations[day] for day in week_ends))
            both_sides = [three_sigma_flags(values) for values in (tested, detected)]
            one_side = [three_sigma_flags(values, two_sided=False) for values in (tested, detected)]
            population = [three_sigma_flags(values, sample=False) for values in (tested, detected)]
            for index, day in enumerate(week_ends):
                yield (
                    method, region, season, codes[day], day, source_flags[index],
                    both_sides[0][index], both_sides[1][index],
                    max(one_side[0][index], one_side[1][index]),
                    max(population[0][index], population[1][index]),
                )


def flags_by_date(observations, week_ends):
    detected, tested, _ = zip(*(observations[day] for day in week_ends))
    flags = zip(three_sigma_flags(tested), three_sigma_flags(detected), strict=True)
    return dict(zip(week_ends, flags, strict=True))


def pilot_training_rows(source):
    first_day, last_day, *_ = RETROSPECTIVE_CUTOFFS
    reference_days = {
        season: [day for day in days if day <= last_day] for season, days in native_season_weeks()
    }
    all_cutoff_days = [day for days in reference_days.values() for day in days]
    groups, codes, _ = surveillance.parse_nrevss(
        source, week_ends=all_cutoff_days, require_positive_pcr_tests=False,
    )
    for region in REGIONS:
        observations = groups["PCR", region]
        for season, cutoff_days in reference_days.items():
            training_days = [day for day in cutoff_days if surveillance.week_dates(day)[0] >= first_day]
            if not training_days:
                continue
            cutoff_flags = flags_by_date(observations, cutoff_days)
            training_flags = flags_by_date(observations, training_days)
            for day in training_days:
                start, end = surveillance.week_dates(day)
                yield (
                    region, season, codes[day], start, end, observations[day][2],
                    len(cutoff_days), *cutoff_flags[day], len(training_days), *training_flags[day],
                )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="original nrevss.csv matching the repository SHA-256 pin")
    parser.add_argument("--pilot-training-reference", action="store_true",
                        help="compare source flags to cutoff-limited and training-only season references")
    args = parser.parse_args()
    try:
        data = args.source.read_bytes()
        expected = surveillance.load_pins()[surveillance.CDC_EXPORT]
        surveillance.require(sha256(data).hexdigest() == expected, "historical NREVSS SHA-256 mismatch")
        source = csv.DictReader(StringIO(data.decode("utf-8"), newline=""))
        replay, fields = (pilot_training_rows, TRAINING_FIELDS) if args.pilot_training_reference else (replay_rows, FIELDS)
        rows = list(replay(source))
    except (csv.Error, KeyError, OSError, ValueError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(fields)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
