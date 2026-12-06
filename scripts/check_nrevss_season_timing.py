#!/usr/bin/env python3
"""Compare pinned weekly PCR counts with the 2023 CDC MMWR season summaries."""

import argparse
import csv
from datetime import timedelta
from fractions import Fraction
from pathlib import Path
import sys

from check_surveillance_sources import mmwr_year_start, require
from summarize_nrevss_assays import load_pinned_groups


# The first three seasons in Hamid et al., MMWR 2023, Table.
# Entries are reporting labs, total PCR tests, and YYWW codes for onset, peak and offset.
# Regions 4, 9 and 10 have geographic exclusions in the publication.
PUBLISHED = {
    1: ((9, 38902, "1744", "1752", "1817"),
        (10, 39951, "1845", "1852", "1915"),
        (12, 53441, "1944", "1952", "2012")),
    2: ((8, 52010, "1743", "1801", "1813"),
        (9, 62066, "1844", "1851", "1913"),
        (13, 100384, "1943", "1949", "2010")),
    3: ((11, 55660, "1742", "1752", "1814"),
        (9, 46260, "1843", "1849", "1913"),
        (13, 63745, "1943", "2001", "2009")),
    5: ((33, 201222, "1744", "1750", "1817"),
        (35, 185950, "1841", "1901", "1912"),
        (51, 273402, "1942", "1951", "2011")),
    6: ((16, 128254, "1740", "1748", "1817"),
        (16, 123577, "1840", "1847", "1913"),
        (17, 131460, "1940", "1948", "2011")),
    7: ((8, 24443, "1746", "1807", "1820"),
        (9, 32138, "1846", "1852", "1918"),
        (9, 36150, "1943", "1951", "2013")),
    8: ((9, 55535, "1748", "1807", "1817"),
        (9, 57877, "1848", "1905", "1918"),
        (11, 64399, "1946", "2004", "2014")),
}
SEASONS = (2017, 2018, 2019)
FIELDS = (
    "hhs_region", "season_start_year", "public_use_tests", "mmwr_tests", "tests_difference",
    "public_use_detections", "mmwr_reporting_labs",
    "public_use_onset", "mmwr_onset", "public_use_peak", "mmwr_peak",
    "public_use_offset", "mmwr_offset", "all_timing_weeks_match",
)


def surveillance_weeks(year):
    first_end = mmwr_year_start(year) + timedelta(weeks=26, days=6)
    next_first_end = mmwr_year_start(year + 1) + timedelta(weeks=26, days=6)
    return tuple(first_end + timedelta(days=day)
                 for day in range(0, (next_first_end - first_end).days, 7))


def season_timing(counts):
    positivity = [Fraction(detections, tests) for detections, tests, _ in counts]
    above = [value >= Fraction(3, 100) for value in positivity]
    pairs = [i for i in range(len(above) - 1) if above[i] and above[i + 1]]
    require(pairs, "No pair of consecutive weeks reaches 3% positivity")
    peak = positivity.index(max(positivity))
    return pairs[0], peak, pairs[-1] + 1


def comparisons(path):
    by_season = [surveillance_weeks(year) for year in SEASONS]
    all_weeks = [week for weeks in by_season for week in weeks]
    groups, codes = load_pinned_groups(path, week_ends=all_weeks)
    for region, references in PUBLISHED.items():
        for year, weeks, reference in zip(SEASONS, by_season, references, strict=True):
            counts = [groups["PCR", region][week] for week in weeks]
            total = sum(tests for _, tests, _ in counts)
            detections = sum(positive for positive, _, _ in counts)
            timing = tuple(codes[weeks[i]] for i in season_timing(counts))
            mmwr_labs, mmwr_total, *mmwr_timing = reference
            yield (
                region, year, total, mmwr_total, total - mmwr_total, detections, mmwr_labs,
                timing[0], mmwr_timing[0], timing[1], mmwr_timing[1],
                timing[2], mmwr_timing[2], timing == tuple(mmwr_timing),
            )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("csv", type=Path, help="original nrevss.csv matching the repository SHA-256 pin")
    args = parser.parse_args()
    try:
        rows = list(comparisons(args.csv))
    except (OSError, ValueError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
