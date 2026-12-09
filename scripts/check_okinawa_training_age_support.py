#!/usr/bin/env python3
"""Reconcile Okinawa RSV week and age counts and bound training-season shares."""

import argparse
from collections import Counter
import csv
from datetime import date, timedelta
from fractions import Fraction
from hashlib import sha256
from io import BytesIO
from pathlib import Path
import subprocess
import sys
from unicodedata import normalize
from zipfile import ZipFile

from openpyxl import load_workbook

import check_surveillance_sources as audit
from check_japan_preliminary_sentinel_sites import verified_bytes
from check_japan_regional_sentinel_sites import OKINAWA_ROW


DATA = Path(__file__).resolve().parents[1] / "data"
SOURCES = DATA / "okinawa-rsv-training-age-sources.csv"
TRAIN_START = date(2013, 1, 1)
TRAIN_END = date(2016, 12, 31)
SEASONS = ("winter", "spring", "summer", "autumn")
LEGACY_ZIP_SHA256 = "c88ce8624731584f837186887a5f711ddded01e71233d2667d1f417cf864ce86"
LEGACY_WORKBOOK_SHA256 = "aceabddd1356b895bb123af99c5c4e754183eb096f2de39b97398cd549e5dc6f"
FINAL_AGES = (
    *audit.UNDER_TWO, *(f"{age}歳({age} y.o.)" for age in range(2, 10)),
    "10~14歳(10~ 14 y.o.)", "15~19歳(15~ 19 y.o.)", "20歳~(20~ y.o.)", audit.AGE_TOTAL,
)


def yearbook_page(path, digest, member, page):
    archive = verified_bytes(path, digest)
    with ZipFile(BytesIO(archive)) as zipped:
        audit.require(zipped.namelist() == [member], f"{path.name}: expected one yearbook PDF")
        pdf = zipped.read(member)
    text = subprocess.run(
        ["pdftotext", "-f", page, "-l", page, "-layout", "-", "-"],
        input=pdf, capture_output=True, check=True,
    ).stdout.decode("utf-8")
    return normalize("NFKC", text)


def annual_age_counts(regional_dir, final_dir, source, year):
    text = yearbook_page(regional_dir / source["filename"], source["sha256"],
                         source["pdf_member"], source["pdf_page"])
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
    return local[:-1]


def final_week_counts(final_dir, year):
    total_weeks, sites = audit.read_nesid_sites(final_dir, year)
    with audit.workbook(final_dir, year, "8-1") as (names, read):
        return {week: counts[-1]
                for week, _, counts, _ in audit.nesid_week_counts(year, total_weeks, sites, names, read)}


def reporting_season(start, end):
    if TRAIN_START <= start and end <= TRAIN_END:
        return SEASONS[((start + timedelta(days=3)).month % 12) // 3]
    return "crossing"


def reporting_seasons(final_dir, year):
    cases = Counter()
    weeks = Counter()
    for week, count in final_week_counts(final_dir, year).items():
        start, end = audit.japan_week_dates(year, week)
        season = reporting_season(start, end)
        cases[season] += count
        weeks[season] += 1
    return cases, weeks


def weekly_count_rows(text, year, weeks):
    lines = text.strip().splitlines()
    header = ["月", "週", "北部", "中部", "中央" if year == 2013 else "那覇市",
              "南部", "宮古", "八重山", "沖縄県", "全国"]
    audit.require(lines and "".join(lines[0].split()) == "RSウイルス感染症(実数)",
                  f"{year}: expected Okinawa RSV weekly count table")
    audit.require(any(line.split() == header for line in lines), f"{year}: unexpected area columns")
    counts = {}
    for line in lines:
        match = OKINAWA_ROW.fullmatch(line)
        if match is None:
            continue
        week = int(match[1])
        values = match[2].replace(",", "").split()
        label = f"{year}-W{week:02d}"
        audit.require(week not in counts, f"{label}: duplicate Okinawa week")
        audit.require(all(value.isdecimal() for value in values), f"{label}: invalid Okinawa count")
        *areas, prefecture, _ = map(int, values)
        counts[week] = (sum(areas), prefecture)
    audit.require(list(counts) == list(weeks), f"{year}: unexpected Okinawa week rows")
    return counts


def weekly_controls(regional_dir, final_dir, sources):
    with (DATA / "japan-regional-sentinel-sources.csv").open(encoding="utf-8", newline="") as stream:
        regional_pins = {row["filename"]: row["sha256"]
                         for row in csv.DictReader(stream) if row["source"] == "okinawa"}
    final_pins = audit.load_pins()
    for source in sources:
        year = int(source["year"])
        for table in ("8-1", "14-1"):
            filename = audit.workbook_name(year, table)
            verified_bytes(final_dir / filename, final_pins[filename])
        filename = source["weekly_filename"]
        digest = source["sha256"] if filename == source["filename"] else regional_pins[filename]
        text = yearbook_page(regional_dir / filename, digest, source["weekly_pdf_member"],
                             source["weekly_pdf_page"])
        final = final_week_counts(final_dir, year)
        regional = weekly_count_rows(text, year, final)
        for week, (area_sum, prefecture) in regional.items():
            key = f"{year}-W{week:02d}"
            audit.require(area_sum == prefecture == final[week],
                          f"{key}: Okinawa area, prefecture or final count differs")
            start, end = audit.japan_week_dates(year, week)
            split = "train" if TRAIN_START <= start and end <= TRAIN_END else ""
            yield key, start, end, split, area_sum, prefecture, final[week]


def legacy_workbook_bytes(path):
    with ZipFile(BytesIO(verified_bytes(path, LEGACY_ZIP_SHA256))) as archive:
        audit.require(archive.namelist() == ["syuuho2809.xlsx"], "unexpected legacy ZIP members")
        workbook = archive.read("syuuho2809.xlsx")
    audit.require(sha256(workbook).hexdigest() == LEGACY_WORKBOOK_SHA256,
                  "legacy workbook SHA-256 mismatch")
    return workbook


def legacy_age_rows(path):
    workbook = legacy_workbook_bytes(path)
    with BytesIO(workbook) as stream:
        book = load_workbook(stream, read_only=True, data_only=True, keep_links=False)
        try:
            sheet = book["RS"]
            rows = list(sheet.iter_rows(min_row=4, max_row=12, min_col=2, max_col=20, values_only=True))
        finally:
            book.close()
    audit.require([row[0] for row in rows] == list(range(1, 10)), "expected legacy weeks 01–09")
    for week, total, *values in rows:
        ages = values[:len(FINAL_AGES) - 1]
        audit.require(all(type(count) is int and count >= 0 for count in ages)
                      and sum(ages) == total == values[-2] and values[-1] == 0,
                      f"2016-W{week:02d}: invalid legacy age row")
        yield f"2016-W{week:02d}", ages


def fix_legacy_age_rows(legacy_zip, controls, cases, annual):
    controls = {key: (start, end, final) for key, start, end, _, _, _, final in controls}
    fixed_cases = Counter()
    fixed_under_two = Counter()
    fixed_by_age = [0] * len(annual)
    for key, ages in legacy_age_rows(legacy_zip):
        start, end, final = controls[key]
        season = reporting_season(start, end)
        audit.require(season != "crossing" and sum(ages) == final,
                      f"{key}: legacy rows must match the complete native training weeks")
        fixed_cases[season] += final
        fixed_under_two[season] += sum(ages[:len(audit.UNDER_TWO)])
        fixed_by_age = [known + count for known, count in zip(fixed_by_age, ages, strict=True)]
    audit.require(all(known <= total for known, total in zip(fixed_by_age, annual, strict=True)),
                  "legacy age counts exceed a final annual age margin")
    return cases - fixed_cases, fixed_cases, fixed_under_two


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


def replay(regional_dir, final_dir, sources, legacy_zip=None):
    pins = audit.load_pins()
    years = []
    weeks = Counter()
    pooled = Counter()
    fixed_cases = Counter()
    fixed_under_two = Counter()
    year_rows = []
    for source in sources:
        year = int(source["year"])
        for table in ("8-1", "12-1", "14-1"):
            filename = audit.workbook_name(year, table)
            verified_bytes(final_dir / filename, pins[filename])
        annual = annual_age_counts(regional_dir, final_dir, source, year)
        total, under_two = sum(annual), sum(annual[:len(audit.UNDER_TWO)])
        cases, year_weeks = reporting_seasons(final_dir, year)
        audit.require(sum(cases.values()) == total, f"{year}: weekly total differs from annual ages")
        weeks.update(year_weeks)
        pooled.update(cases)
        year_rows.append((year, total, under_two, cases["crossing"]))
        if legacy_zip is not None and year == 2016:
            controls = weekly_controls(regional_dir, final_dir, [source])
            cases, fixed_cases, fixed_under_two = fix_legacy_age_rows(legacy_zip, controls, cases, annual)
            under_two -= fixed_under_two.total()
        years.append((cases, under_two))
    audit.require(weeks == dict(zip((*SEASONS, "crossing"), (51, 52, 52, 52, 2))),
                  "complete-week and crossing counts differ from the training calendar")
    print("year all_age_reports under_two_reports crossing_reports")
    for row in year_rows:
        print(*row)
    if legacy_zip is not None:
        print("fixed_legacy_2016_season all_age_reports under_two_reports")
        for season in fixed_cases:
            print(season, fixed_cases[season], fixed_under_two[season])
    print("season complete_weeks all_age_reports minimum_under_two maximum_under_two")
    for season in SEASONS:
        lower = fixed_under_two[season] + sum(
            max(0, under_two - (sum(cases.values()) - cases[season])) for cases, under_two in years
        )
        upper = fixed_under_two[season] + sum(min(under_two, cases[season]) for cases, under_two in years)
        print(season, weeks[season], pooled[season], lower, upper)
    offset = (Fraction(fixed_under_two["summer"], pooled["summer"])
              - Fraction(fixed_under_two["autumn"], pooled["autumn"]))
    lower = offset + contrast(years, pooled, ("autumn", "other", "summer"))
    upper = offset + contrast(years, pooled, ("summer", "other", "autumn"))
    print(f"summer minus autumn share: {lower} to {upper}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("regional_dir", type=Path, help="pinned Okinawa yearbook ZIP files")
    parser.add_argument("final_dir", type=Path, help="pinned final NESID training workbooks")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--weekly-controls", action="store_true",
                      help="compare prefectural and national weekly all-age counts")
    mode.add_argument("--legacy-2016-weekly-zip", type=Path,
                      help="condition the bounds on the nine archived W09 age rows")
    args = parser.parse_args()
    with SOURCES.open(encoding="utf-8", newline="") as stream:
        sources = list(csv.DictReader(stream))
    audit.require([int(source["year"]) for source in sources] == list(range(2013, 2017)),
                  "expected four training source years")
    if args.weekly_controls:
        rows = list(weekly_controls(args.regional_dir, args.final_dir, sources))
        writer = csv.writer(sys.stdout, lineterminator="\n")
        writer.writerow(("week", "diagnosis_start", "diagnosis_end", "strict_period", "health_centre_sum",
                         "prefectural_reports", "final_reports"))
        writer.writerows(rows)
    else:
        replay(args.regional_dir, args.final_dir, sources, args.legacy_2016_weekly_zip)


if __name__ == "__main__":
    main()
