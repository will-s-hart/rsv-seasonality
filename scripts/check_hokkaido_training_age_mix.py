#!/usr/bin/env python3
"""Reconcile Hokkaido's weekly RSV notification age profiles on training support."""

import argparse
import csv
from datetime import date, timedelta
from io import StringIO
from pathlib import Path
import sys
from unicodedata import normalize

import check_surveillance_sources as audit
from check_japan_preliminary_sentinel_sites import verified_bytes


SOURCES = Path(__file__).resolve().parents[1] / "data" / "hokkaido-rsv-weekly-age-sources.csv"
TRAIN_START = date(2013, 1, 1)
TRAIN_END = date(2016, 12, 31)
SEASONS = ("winter", "spring", "summer", "autumn")
LOCAL_AGES = (
    "全年齢", "～6ヶ月", "～12ヶ月", *(f"{age}歳" for age in range(1, 10)),
    "10～14歳", "15～19歳", "20歳以上",
)
FINAL_AGES = (
    audit.AGE_TOTAL, *audit.UNDER_TWO, *(f"{age}歳({age} y.o.)" for age in range(2, 10)),
    "10~14歳(10~ 14 y.o.)", "15~19歳(15~ 19 y.o.)", "20歳~(20~ y.o.)",
)


def regional_counts(contents, year, weeks):
    rows = list(csv.reader(StringIO(contents.decode("cp932"), newline="")))
    audit.require(rows[:2] == [[f"{year}年"], [audit.RSV]], f"{year}: Hokkaido source title")
    start = rows.index(["報告数-北海道"]) + 1
    header = ["年齢階級", *(f"{year}年第{week:02d}週" for week in range(1, weeks + 1)), "累積"]
    audit.require(rows[start] == header, f"{year}: Hokkaido diagnosis weeks")
    age_rows = [row for row in rows[start + 1:] if row]
    audit.require(tuple(row[0] for row in age_rows) == LOCAL_AGES, f"{year}: Hokkaido age groups")
    result = []
    for row in age_rows:
        values = row[1:]
        audit.require(len(row) == len(header) and all(value == "-" or value.isdecimal() for value in values),
                      f"{year} {row[0]}: invalid counts")
        *counts, cumulative = [0 if value == "-" else int(value) for value in values]
        audit.require(sum(counts) == cumulative, f"{year} {row[0]}: cumulative count mismatch")
        result.append(counts)
    return result


def check_annual_counts(final_dir, year, groups):
    with audit.workbook(final_dir, year, "12-1") as (_, read_ages):
        table = read_ages(audit.RSV, 55)
    audit.check_areas(table[7:55], f"{year}: age table")
    audit.check_ages(table, str(year))
    age_columns = [normalize("NFKC", str(value)) for value in table[4]]
    expected = audit.integer_counts([table[8][age_columns.index(age)] for age in FINAL_AGES], str(year))
    audit.require([sum(group) for group in groups] == expected, f"{year}: Hokkaido annual age counts differ")


def compare_training(regional_dir, final_dir):
    with SOURCES.open(encoding="utf-8", newline="") as stream:
        inputs = list(csv.DictReader(stream))
    audit.require([int(source["year"]) for source in inputs] == list(range(2013, 2017)),
                  "Expected the four Hokkaido training source years")
    pins = audit.load_pins()
    for source in inputs:
        year = int(source["year"])
        for table in ("8-1", "12-1", "14-1"):
            filename = audit.workbook_name(year, table)
            verified_bytes(final_dir / filename, pins[filename])
        weeks, sites = audit.read_nesid_sites(final_dir, year)
        regional = verified_bytes(regional_dir / source["filename"], source["sha256"])
        groups = regional_counts(regional, year, weeks)
        check_annual_counts(final_dir, year, groups)
        with audit.workbook(final_dir, year, "8-1") as (names, read_cases):
            weekly = audit.nesid_week_counts(year, weeks, sites, names, read_cases)
            for (week, _, final_cases, final_sites), group in zip(weekly, zip(*groups, strict=True), strict=True):
                total, younger_infant, older_infant, one, *older = group
                audit.require(total == sum(group[1:]) == final_cases[1], f"{year}-W{week:02d}: cases differ")
                start, end = audit.japan_week_dates(year, week)
                if start >= TRAIN_START and end <= TRAIN_END:
                    midpoint = start + timedelta(days=3)
                    yield (f"{year}-W{week:02d}", start, end, SEASONS[(midpoint.month % 12) // 3],
                           final_sites[1], total, younger_infant, older_infant, one, sum(older))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("regional_dir", type=Path, help="four pinned Hokkaido age CSV files")
    parser.add_argument("final_dir", type=Path, help="pinned final NESID workbooks")
    args = parser.parse_args()
    rows = list(compare_training(args.regional_dir, args.final_dir))
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(("week", "diagnosis_start", "diagnosis_end", "season", "sentinel_sites", "all_age_reports",
                     "age_0_to_5_months", "age_6_to_11_months", "age_1_year", "age_2_years_or_older"))
    writer.writerows(rows)


if __name__ == "__main__":
    main()
