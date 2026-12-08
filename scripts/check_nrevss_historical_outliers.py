#!/usr/bin/env python3
"""Replay historical NREVSS source flags for five complete pre-evaluation seasons."""

import argparse
from collections import defaultdict
import csv
from datetime import date, timedelta
from hashlib import sha256
from io import StringIO
from pathlib import Path
import sys

import check_surveillance_sources as surveillance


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


def replay_rows(source):
    seasons = {code for code, _ in SEASON_STARTS[:-1]}
    by_season = defaultdict(list)
    for row in source:
        if row["season"] in seasons:
            by_season[row["season"]].append(row)

    for (season, first), (_, next_first) in zip(SEASON_STARTS, SEASON_STARTS[1:]):
        week_ends = [first + index * WEEK for index in range((next_first - first) // WEEK)]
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


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="original nrevss.csv matching the repository SHA-256 pin")
    args = parser.parse_args()
    try:
        data = args.source.read_bytes()
        expected = surveillance.load_pins()[surveillance.CDC_EXPORT]
        surveillance.require(sha256(data).hexdigest() == expected, "historical NREVSS SHA-256 mismatch")
        source = csv.DictReader(StringIO(data.decode("utf-8"), newline=""))
        rows = list(replay_rows(source))
    except (csv.Error, KeyError, OSError, ValueError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
