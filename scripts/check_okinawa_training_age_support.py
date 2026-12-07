#!/usr/bin/env python3
"""Reconcile Okinawa's annual RSV age counts and bound its training-season shares."""

import argparse
from collections import Counter
import csv
from datetime import date, timedelta
from fractions import Fraction
from io import BytesIO
from pathlib import Path
import subprocess
from unicodedata import normalize
from zipfile import ZipFile

import check_surveillance_sources as audit
from check_japan_preliminary_sentinel_sites import verified_bytes


SOURCES = Path(__file__).resolve().parents[1] / "data" / "okinawa-rsv-training-age-sources.csv"
TRAIN_START = date(2013, 1, 1)
TRAIN_END = date(2016, 12, 31)
SEASONS = ("winter", "spring", "summer", "autumn")
FINAL_AGES = (
    *audit.UNDER_TWO, *(f"{age}歳({age} y.o.)" for age in range(2, 10)),
    "10~14歳(10~ 14 y.o.)", "15~19歳(15~ 19 y.o.)", "20歳~(20~ y.o.)", audit.AGE_TOTAL,
)


def annual_age_counts(regional_dir, final_dir, source, year):
    archive = verified_bytes(regional_dir / source["filename"], source["sha256"])
    member = source["pdf_member"]
    with ZipFile(BytesIO(archive)) as zipped:
        audit.require(zipped.namelist() == [member], f"{year}: expected one yearbook PDF")
        pdf = zipped.read(member)
    page = source["pdf_page"]
    text = subprocess.run(
        ["pdftotext", "-f", page, "-l", page, "-layout", "-", "-"],
        input=pdf, capture_output=True, check=True,
    ).stdout.decode("utf-8")
    text = normalize("NFKC", text)
    title = "疾病別、年齢別区分による比較(週報・沖縄県)"
    audit.require(title in text, f"{year}: expected Okinawa Table 3")
    rows = [line for line in text.splitlines() if line.lstrip().startswith("RSウイルス感染症")]
    audit.require(len(rows) == 2, f"{year}: expected one RSV count row and one rate row")
    values = rows[0].split()[1:]
    audit.require(len(values) == len(FINAL_AGES) and all(value.isdecimal() for value in values),
                  f"{year}: invalid Okinawa age counts")
    local = [int(value) for value in values]
    with audit.workbook(final_dir, year, "12-1") as (_, read):
        table = read(audit.RSV, 55)
    audit.check_areas(table[7:55], f"{year}: final age table")
    audit.check_ages(table, f"{year}: final age groups")
    headers = [normalize("NFKC", str(value)) for value in table[4]]
    final_row = table[54]
    final = audit.integer_counts([final_row[headers.index(age)] for age in FINAL_AGES], str(year))
    audit.require(local == final, f"{year}: regional and final age counts disagree")
    audit.require(sum(local[:-1]) == local[-1], f"{year}: ages do not sum to the total")
    return local[-1], sum(local[:len(audit.UNDER_TWO)])


def reporting_seasons(final_dir, year):
    cases = Counter()
    weeks = Counter()
    total_weeks, sites = audit.read_nesid_sites(final_dir, year)
    with audit.workbook(final_dir, year, "8-1") as (names, read):
        for week, _, counts, _ in audit.nesid_week_counts(year, total_weeks, sites, names, read):
            start, end = audit.japan_week_dates(year, week)
            season = "crossing"
            if TRAIN_START <= start and end <= TRAIN_END:
                midpoint = start + timedelta(days=3)
                season = SEASONS[(midpoint.month % 12) // 3]
            cases[season] += counts[-1]
            weeks[season] += 1
    return cases, weeks


def contrast(years, pooled, order):
    """Fill positions in order of each group's contribution to the contrast."""
    allocated = Counter()
    for cases, remaining in years:
        capacity = {season: cases[season] for season in ("summer", "autumn")}
        capacity["other"] = sum(cases.values()) - sum(capacity.values())
        for group in order:
            used = min(remaining, capacity[group])
            allocated[group] += used
            remaining -= used
        audit.require(remaining == 0, "under-two reports exceed source-year capacity")
    return Fraction(allocated["summer"], pooled["summer"]) - Fraction(allocated["autumn"], pooled["autumn"])


def replay(regional_dir, final_dir):
    with SOURCES.open(encoding="utf-8", newline="") as stream:
        sources = list(csv.DictReader(stream))
    audit.require([int(source["year"]) for source in sources] == list(range(2013, 2017)),
                  "expected four training source years")
    pins = audit.load_pins()
    years = []
    weeks = Counter()
    year_rows = []
    for source in sources:
        year = int(source["year"])
        for table in ("8-1", "12-1", "14-1"):
            filename = audit.workbook_name(year, table)
            verified_bytes(final_dir / filename, pins[filename])
        total, under_two = annual_age_counts(regional_dir, final_dir, source, year)
        cases, year_weeks = reporting_seasons(final_dir, year)
        audit.require(sum(cases.values()) == total, f"{year}: weekly total differs from annual ages")
        weeks.update(year_weeks)
        years.append((cases, under_two))
        year_rows.append((year, total, under_two, cases["crossing"]))
    pooled = sum((cases for cases, _ in years), Counter())
    audit.require(weeks == dict(zip((*SEASONS, "crossing"), (51, 52, 52, 52, 2))),
                  "complete-week and crossing counts differ from the training calendar")
    print("year all_age_reports under_two_reports crossing_reports")
    for row in year_rows:
        print(*row)
    print("season complete_weeks all_age_reports minimum_under_two maximum_under_two")
    for season in SEASONS:
        lower = sum(max(0, under_two - (sum(cases.values()) - cases[season]))
                    for cases, under_two in years)
        upper = sum(min(under_two, cases[season]) for cases, under_two in years)
        print(season, weeks[season], pooled[season], lower, upper)
    lower = contrast(years, pooled, ("autumn", "other", "summer"))
    upper = contrast(years, pooled, ("summer", "other", "autumn"))
    print(f"summer minus autumn share: {lower} to {upper}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("regional_dir", type=Path, help="pinned Okinawa yearbook ZIP files")
    parser.add_argument("final_dir", type=Path, help="pinned final NESID training workbooks")
    args = parser.parse_args()
    replay(args.regional_dir, args.final_dir)
