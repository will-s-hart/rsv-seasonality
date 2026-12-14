#!/usr/bin/env python3
"""Reconcile Minnesota's pre-2018 female and male rate displays with the all-adult series."""

import argparse
from collections import Counter
import csv
from datetime import date
from fractions import Fraction
from itertools import product
import json
from pathlib import Path

from check_analysis_inputs import verify_sha256
from check_rsvnet_minnesota_rate_denominators import (
    ADULTS,
    COUNTIES,
    CUMULATIVE,
    SCOPE,
    WEEKLY,
    count_interval,
    read_rates,
)


SEX_FIELDS = {"Female": "AGE18PLUS_FEM", "Male": "AGE18PLUS_MALE", "All": "AGE18PLUS_TOT"}
CENSUS_YEARS = {str(year - 2007): year for year in range(2010, 2020)} | {"14": 2020}
SEX_RATES_SHA256 = "a457299fee78959ba2d4400ed953245ba2b2a6ae97ff1d2d02e7af84e4745820"
CENSUS_SHA256 = "69ac2db8260f9b4e4a98322b2c0d2755207f1aba53bb8d5b7d8aba1517efedfa"


def read_adult_populations(path):
    verify_sha256(path, CENSUS_SHA256)
    counties = {county.decode("ascii") for county in COUNTIES}
    county_years = set()
    totals = Counter()
    with path.open(encoding="latin-1", newline="") as stream:
        for row in csv.DictReader(stream):
            fips = row["STATE"] + row["COUNTY"]
            if fips not in counties or row["SUMLEV"] != "050" or row["YEAR"] not in CENSUS_YEARS:
                continue
            year = CENSUS_YEARS[row["YEAR"]]
            key = fips, year
            if key in county_years:
                raise ValueError(f"repeated Census county and year at {key}")
            county_years.add(key)
            counts = {sex: int(row[column]) for sex, column in SEX_FIELDS.items()}
            if counts["Female"] + counts["Male"] != counts["All"]:
                raise ValueError(f"inconsistent Census sex counts at {key}")
            totals.update({(year, sex): count for sex, count in counts.items()})
    if county_years != set(product(counties, CENSUS_YEARS.values())):
        raise ValueError("incomplete Census county and year coverage")
    return {year: {sex: totals[year, sex] for sex in SEX_FIELDS} for year in CENSUS_YEARS.values()}


def read_sex_rates(path, calendar, age_rates):
    verify_sha256(path, SEX_RATES_SHA256)
    expected = {key for season, dates in calendar.items()
                for key in product((season,), dates, SEX_FIELDS, (WEEKLY, CUMULATIVE))}
    scope = SCOPE | {"age_category": ADULTS}
    scope.pop("sex")
    rates = {}
    with path.open(encoding="utf-8", newline="") as stream:
        for row in csv.DictReader(stream):
            key = row["season"], date.fromisoformat(row["date"]), row["sex"], row["data_type"]
            if key not in expected or key in rates or any(row[name] != value for name, value in scope.items()):
                raise ValueError(f"unexpected, repeated or out-of-scope adult rate at {key}")
            tenths = 10 * Fraction(row["estimate"])
            if tenths.denominator != 1 or tenths < 0:
                raise ValueError(f"expected a nonnegative rate in tenths at {key}")
            rates[key] = int(tenths)
            season, day, sex, kind = key
            if sex == "All" and rates[key] != age_rates[season, day, ADULTS, kind]:
                raise ValueError(f"all-adult rate differs from the pinned age export at {key}")
    if rates.keys() != expected:
        raise ValueError("incomplete adult rate calendar")
    return rates


def compatible_sums(season, days, rates, populations):
    cumulative_counts = {(0, 0)}
    first_incompatible_week = None
    for day in days:
        allowed = {}
        for sex, kind in product(SEX_FIELDS, (WEEKLY, CUMULATIVE)):
            lower, upper = count_interval(rates[season, day, sex, kind], populations[sex])
            allowed[sex, kind] = range(lower, upper + 1)
        increments = [(female, male)
                      for female, male in product(allowed["Female", WEEKLY], allowed["Male", WEEKLY])
                      if female + male in allowed["All", WEEKLY]]
        cumulative_counts = {
            (female_before + female, male_before + male)
            for (female_before, male_before), (female, male) in product(cumulative_counts, increments)
            if female_before + female in allowed["Female", CUMULATIVE]
            and male_before + male in allowed["Male", CUMULATIVE]
            and female_before + female + male_before + male in allowed["All", CUMULATIVE]
        }
        if not cumulative_counts:
            first_incompatible_week = day.isoformat()
            break
    return {
        "first_incompatible_week": first_incompatible_week,
        "terminal_counts_female_male": sorted(cumulative_counts),
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sex_rates", type=Path, help="pinned Minnesota adult rates for both sexes separately and together")
    parser.add_argument("age_rates", type=Path, help="pinned earlier Minnesota adult age rates")
    parser.add_argument("census", type=Path, help="pinned Minnesota county Census Vintage 2020 age and sex estimates")
    args = parser.parse_args()

    try:
        calendar, age_rates = read_rates(args.age_rates)
        rates = read_sex_rates(args.sex_rates, calendar, age_rates)
        populations = read_adult_populations(args.census)
    except (OSError, ValueError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    receipt = {
        "rate_rows": len(rates),
        "candidates": {
            year: {
                "adult_population": adults,
                "seasons": {season: compatible_sums(season, days, rates, adults)
                            for season, days in calendar.items()},
            }
            for year, adults in populations.items()
        },
    }
    print(json.dumps(receipt, sort_keys=True, indent=2))


if __name__ == "__main__":
    main()
