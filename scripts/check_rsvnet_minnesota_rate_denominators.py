#!/usr/bin/env python3
"""Check Minnesota's pre-2018 adult RSV-NET rates against candidate resident populations."""

import argparse
from collections import Counter
import csv
from datetime import date, timedelta
from fractions import Fraction
from itertools import product
import json
from pathlib import Path
from zipfile import ZipFile

from check_analysis_inputs import verify_sha256


RATE_SHA256 = "0d4c959b3deabe9abb1a3097603247e03d36f6d3cb7b27ad3ca02766729ecbb2"
POPULATION_FILES = (
    (2015, (2015,), "v15-15.zip", "b5d4e88fae0353501dd25d1eb29e1153ae6549f696018257c6a7eec259214b82"),
    (2016, (2016,), "v16-16.zip", "a92469b849bdecf1bb37f5e98026d0d75177e95929a56ff04c150972dd185091"),
    (2017, (2016,), "v17-16.zip", "320e1a4b6e4945163f43a013eebbb60a089486be50f6a007255e0258767e48e2"),
    (2017, (2017,), "v17-17.zip", "ff7282b0ada19dd2ad1db3fdadfbff18b6223411620abd74e28bc9ee8c79f825"),
    (2018, (2017,), "v18-17.zip", "d54109f9e1449ef9773510eb47a250ecd855fc471cc752eb468057edd5bcad04"),
    (2020, tuple(range(2010, 2021)), "v20-all.zip",
     "ae210ca9fb2ceb61d690381fbc4ad50119144c131fa0b25b802069e7346201e3"),
)
COUNTIES = {b"27003", b"27019", b"27037", b"27053", b"27123", b"27139", b"27163"}
ADULTS = "≥18 years (Adults)"
AGE_BANDS = {
    ADULTS: (18, 85), "18-29 years": (18, 29), "30-39 years": (30, 39),
    "40-49 years": (40, 49), "18-49 years": (18, 49), "50-64 years": (50, 64),
    "≥65 years": (65, 85), "65-74 years": (65, 74), "≥75 years": (75, 85),
    "75-84 years": (75, 84), "≥85 years": (85, 85),
}
# Each listed set of children partitions the corresponding adult age group.
AGE_PARTITIONS = {
    ADULTS: ("18-49 years", "50-64 years", "≥65 years"),
    "18-49 years": ("18-29 years", "30-39 years", "40-49 years"),
    "≥65 years": ("65-74 years", "≥75 years"),
    "≥75 years": ("75-84 years", "≥85 years"),
}
WEEKLY, CUMULATIVE = "Weekly Rate", "Cumulative Rate"
CALENDAR = {"2016-17": (date(2016, 10, 8), 31), "2017-18": (date(2017, 10, 7), 13)}
SCOPE = {
    "date_type": "Week Ending Date", "state": "MN", "race": "All", "sex": "All",
    "estimate_type": "Rate per 100,000", "rate_type": "Observed",
}


def read_rates(path):
    verify_sha256(path, RATE_SHA256)
    days = {season: [first + timedelta(weeks=i) for i in range(weeks)]
            for season, (first, weeks) in CALENDAR.items()}
    expected = {key for season, dates in days.items()
                for key in product((season,), dates, AGE_BANDS, (WEEKLY, CUMULATIVE))}
    rates = {}
    with path.open(newline="", encoding="utf-8") as stream:
        for row in csv.DictReader(stream):
            key = (row["season"], date.fromisoformat(row["date"]), row["age_category"], row["data_type"])
            if key not in expected or key in rates or any(row[name] != value for name, value in SCOPE.items()):
                raise ValueError(f"{path.name}: unexpected, repeated or out-of-scope rate at {key}")
            tenths = 10 * Fraction(row["estimate"])
            if tenths.denominator != 1 or tenths < 0:
                raise ValueError(f"{path.name}: expected a nonnegative rate in tenths at {key}")
            rates[key] = int(tenths)
    if rates.keys() != expected:
        raise ValueError(f"{path.name}: missing rate rows")
    return days, rates


def read_populations(path, vintage, years):
    single_year = len(years) == 1
    key_start = 9 if single_year else 4
    population_offsets = {year: 18 if single_year else 21 + 8 * (year - 2010) for year in years}
    totals = {year: Counter() for year in years}
    keys = set()
    rows_by_county_age = Counter()
    with ZipFile(path) as archive:
        member, = archive.namelist()
        with archive.open(member) as stream:
            for row in stream:
                key = row[key_start:key_start + 9]
                county = key[:5]
                if county not in COUNTIES:
                    continue
                if row[:4] != str(vintage).encode() or key in keys:
                    raise ValueError(f"{path.name}: unexpected vintage or repeated population row")
                if single_year and row[4:9] != f"{years[0]}7".encode():
                    raise ValueError(f"{path.name}: unexpected population reference date")
                age = int(key[5:7])
                if age not in range(86):
                    raise ValueError(f"{path.name}: invalid single-year age")
                keys.add(key)
                rows_by_county_age[county, age] += 1
                for year, offset in population_offsets.items():
                    totals[year][age] += int(row[offset:offset + 8])
    if rows_by_county_age != dict.fromkeys(product(COUNTIES, range(86)), 16):
        raise ValueError(f"{path.name}: incomplete selected county-age records")
    return {
        year: {band: sum(counts[i] for i in range(first, last + 1))
               for band, (first, last) in AGE_BANDS.items()}
        for year, counts in totals.items()
    }


def count_interval(tenths, population):
    # A half-tenth of one case per 100,000 is 1/2,000,000 of the population.
    scale = 2_000_000
    lower = ((2 * tenths - 1) * population + scale - 1) // scale
    upper = ((2 * tenths + 1) * population) // scale
    return max(0, lower), upper


def partition_interval(bounds, band):
    lower, upper = bounds[band]
    children = AGE_PARTITIONS.get(band)
    if children is None:
        return lower, upper
    supports = [partition_interval(bounds, child) for child in children]
    if any(lo > hi for lo, hi in supports):
        return 1, 0
    return max(lower, sum(lo for lo, _ in supports)), min(upper, sum(hi for _, hi in supports))


def compare_rates(season, days, rates, populations):
    comparisons = {}
    for rate_type in (WEEKLY, CUMULATIVE):
        incompatible = []
        partition_incompatible = []
        for day in days:
            bounds = {}
            for band, population in populations.items():
                tenths = rates[season, day, band, rate_type]
                lower, upper = count_interval(tenths, population)
                bounds[band] = lower, upper
                if lower > upper:
                    incompatible.append({"week_ending": day.isoformat(), "age_category": band,
                                         "rate_tenths": tenths, "population": population})
            lower, upper = partition_interval(bounds, ADULTS)
            if lower > upper:
                partition_incompatible.append(day.isoformat())
        comparisons[rate_type] = {
            "display_rows": len(days) * len(AGE_BANDS),
            "incompatible_rows": incompatible,
            "incompatible_age_partition_weeks": partition_incompatible,
        }
    return comparisons


def audit(rate_path, population_directory):
    days, rates = read_rates(rate_path)
    candidates = []
    for vintage, years, filename, digest in POPULATION_FILES:
        path = population_directory / filename
        verify_sha256(path, digest)
        for year, populations in read_populations(path, vintage, years).items():
            candidates.append({
                "vintage": vintage, "july_year": year, "population_by_age": populations,
                "seasons": {season: compare_rates(season, weeks, rates, populations)
                            for season, weeks in days.items()},
            })
    return {
        "rates_sha256": RATE_SHA256,
        "week_endings": {season: [day.isoformat() for day in weeks] for season, weeks in days.items()},
        "candidates": candidates,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("rates", type=Path, help="SHA-pinned RSV-NET pre-2018 Minnesota adult rates CSV")
    parser.add_argument("population_directory", type=Path, help="directory with the six pinned NCHS ZIPs")
    args = parser.parse_args()
    try:
        receipt = audit(args.rates, args.population_directory)
    except (OSError, ValueError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(receipt, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
