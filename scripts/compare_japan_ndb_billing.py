#!/usr/bin/env python3
"""Compare published NDB billed RSV services with final NESID notifications."""

import argparse
from collections import defaultdict
import csv
from datetime import date, timedelta
from pathlib import Path

import check_surveillance_sources as audit
from export_weekly_observations import nesid_observations


BILLING = Path(__file__).resolve().parents[1] / "data/pilots/ndb-rsv-antigen/counts.csv"
SETTINGS = ("outpatient", "inpatient")
AREAS = {"00": "Japan", "01": "Hokkaido", "47": "Okinawa"}


def notification_bounds(weeks, begin, stop):
    """Bound period counts without assigning cases to days inside a week."""
    overlapping = [(first, last, count) for first, last, count in weeks
                   if first < stop and last >= begin]
    if not overlapping or overlapping[0][0] > begin or overlapping[-1][1] < stop - timedelta(days=1):
        raise ValueError(f"{begin} to {stop}: period extends beyond the diagnosis weeks")
    lower = sum(count for first, last, count in overlapping if first >= begin and last < stop)
    upper = sum(count for _, _, count in overlapping)
    return lower, upper


def observation_weeks(directory):
    totals = {area: defaultdict(int) for area in AREAS}
    for row in nesid_observations(directory):
        dates = row.week_start, row.week_end
        totals["00"][dates] += row.count
        if row.region_id in totals:
            totals[row.region_id][dates] = row.count
    return {area: [(first, last, count) for (first, last), count in weeks.items()]
            for area, weeks in totals.items()}


def billing_tables(path):
    annual, monthly, under_five = {}, {}, defaultdict(int)
    with path.open(encoding="utf-8", newline="") as stream:
        for row in csv.DictReader(stream):
            year = int(row["fiscal_year"])
            setting = row["care_setting"]
            match row["tabulation"]:
                case "national_total" | "prefecture":
                    area = row["provider_prefecture_code"] or "00"
                    if area in AREAS:
                        annual[year, area, setting] = int(row["billed_services"])
                case "service_month":
                    first = date.fromisoformat(row["period_start"])
                    stop = date.fromisoformat(row["period_end_exclusive"])
                    monthly[first, stop, setting] = int(row["billed_services"])
                case "sex_age" if row["age_years"] == "0-4":
                    under_five[year, setting] += int(row["billed_services"])
    return annual, monthly, under_five


def print_comparison(weeks, annual, monthly, under_five):
    print("| Fiscal year | Area | NDB outpatient | NDB inpatient | NESID notifications |")
    print("| --- | --- | ---: | ---: | ---: |")
    for year in range(2014, 2019):
        begin, stop = date(year, 4, 1), date(year + 1, 4, 1)
        for area, name in AREAS.items():
            lower, upper = notification_bounds(weeks[area], begin, stop)
            outpatient, inpatient = (annual[year, area, setting] for setting in SETTINGS)
            print(f"| {year} | {name} | {outpatient:,} | {inpatient:,} | {lower:,}–{upper:,} |")

    print("\n| Service month | NDB outpatient | NDB inpatient | NESID notifications, Japan |")
    print("| --- | ---: | ---: | ---: |")
    last_diagnosis = weeks["00"][-1][1]
    for begin, stop in sorted({(first, stop) for first, stop, _ in monthly}):
        if stop - timedelta(days=1) > last_diagnosis:
            continue  # December 30–31, 2019 belongs to diagnosis year 2020.
        lower, upper = notification_bounds(weeks["00"], begin, stop)
        outpatient, inpatient = (monthly[begin, stop, setting] for setting in SETTINGS)
        print(f"| {begin:%Y-%m} | {outpatient:,} | {inpatient:,} | {lower:,}–{upper:,} |")

    print("\n| Fiscal year | National outpatient, age 0–4 | National inpatient, age 0–4 |")
    print("| --- | ---: | ---: |")
    for year in range(2014, 2020):
        shares = [under_five[year, setting] / annual[year, "00", setting] for setting in SETTINGS]
        print(f"| {year} | {shares[0]:.1%} | {shares[1]:.1%} |")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path, help="pinned original surveillance source directory")
    args = parser.parse_args()
    try:
        audit.verify_inputs(args.directory)
        print_comparison(observation_weeks(args.directory), *billing_tables(BILLING))
    except (OSError, ValueError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")


if __name__ == "__main__":
    main()
