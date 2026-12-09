#!/usr/bin/env python3
"""Match archived Okinawa RSV age counts to reporting exposures for 2016 W01–W09."""

import argparse
import csv
from decimal import Decimal, ROUND_HALF_UP
from io import BytesIO
from pathlib import Path
import sys

from openpyxl import load_workbook

import check_surveillance_sources as audit
from check_hokkaido_training_age_mix import (
    SOURCES as HOKKAIDO_SOURCES,
    check_annual_counts,
    regional_counts,
)
from check_japan_preliminary_sentinel_sites import parse_pair, site_bounds, verified_bytes
from check_japan_regional_sentinel_sites import DATA, OKINAWA_ROW
from check_okinawa_training_age_support import legacy_age_rows, legacy_workbook_bytes, yearbook_page


YEAR = 2016
WEEKS = range(1, 10)
AREAS = ("北部", "中部", "那覇市", "南部", "宮古", "八重山", "沖縄県", "全国")
CONTROL_START_ROWS = (52, 68, 100)


def archived_geography(path):
    with BytesIO(legacy_workbook_bytes(path)) as stream:
        book = load_workbook(stream, read_only=True, data_only=True, keep_links=False)
        try:
            sheet = book["平成28年各保健所毎集計"]
            rows = list(sheet.iter_rows(min_row=1, max_row=115, max_col=13, values_only=True))
        finally:
            book.close()
    audit.require(rows[2][4:13] == tuple(WEEKS), "unexpected legacy health-centre week columns")
    by_stream = []
    for row_start in (20, *CONTROL_START_ROWS):
        counts = rows[row_start - 1:row_start + 7]
        rates = rows[row_start + 7:row_start + 15]
        audit.require(tuple(row[3] for row in counts) == tuple(row[3] for row in rates) == AREAS,
                      f"legacy row {row_start}: unexpected health-centre names")
        by_stream.append([
            [(count[column], int((Decimal(str(rate[column])) * 100).quantize(
                Decimal(1), rounding=ROUND_HALF_UP))) for count, rate in zip(counts, rates, strict=True)]
            for column in range(4, 13)
        ])
    return by_stream


def yearbook_geography(path):
    with (DATA / "japan-regional-sentinel-sources.csv").open(encoding="utf-8", newline="") as stream:
        pin = next(row["sha256"] for row in csv.DictReader(stream) if row["filename"] == "ok-2016-03.zip")
    tables = []
    for page, measure in (("4", "実数"), ("5", "定点あたり報告数")):
        lines = yearbook_page(path, pin, "2016-03.pdf", page).strip().splitlines()
        audit.require("".join(lines[0].split()) == f"RSウイルス感染症({measure})",
                      f"yearbook page {page}: wrong RSV heading")
        audit.require(any(tuple(line.split()) == ("月", "週", *AREAS) for line in lines),
                      f"yearbook page {page}: wrong health-centre headings")
        rows = {}
        for line in lines:
            match = OKINAWA_ROW.fullmatch(line)
            if match and int(match[1]) in WEEKS:
                week = int(match[1])
                audit.require(week not in rows, f"yearbook page {page}: repeated week {week}")
                rows[week] = match[2].replace(",", "").split()
        audit.require(tuple(rows) == tuple(WEEKS), f"yearbook page {page}: missing or misplaced weeks")
        tables.append(rows)
    counts, rates = tables
    return [[parse_pair(count, rate, f"yearbook week {week} {area}")
             for count, rate, area in zip(counts[week], rates[week], AREAS, strict=True)]
            for week in WEEKS]


def compare(legacy_zip, yearbook_zip, hokkaido_csv, final_dir):
    pins = audit.load_pins()
    for table in ("8-1", "12-1", "14-1"):
        name = audit.workbook_name(YEAR, table)
        verified_bytes(final_dir / name, pins[name])
    with HOKKAIDO_SOURCES.open(encoding="utf-8", newline="") as stream:
        hokkaido_pin = next(row["sha256"] for row in csv.DictReader(stream) if int(row["year"]) == YEAR)
    total_weeks, sites = audit.read_nesid_sites(final_dir, YEAR)
    hokkaido = regional_counts(verified_bytes(hokkaido_csv, hokkaido_pin), YEAR, total_weeks)
    check_annual_counts(final_dir, YEAR, hokkaido)
    with audit.workbook(final_dir, YEAR, "8-1") as (names, read):
        final = list(audit.nesid_week_counts(YEAR, total_weeks, sites, names, read))[:len(WEEKS)]
    ages = list(legacy_age_rows(legacy_zip))
    early_streams = archived_geography(legacy_zip)
    late_rows = yearbook_geography(yearbook_zip)
    for case_row, (key, age_counts), early_stream_rows, late in zip(
        final, ages, zip(*early_streams, strict=True), late_rows, strict=True
    ):
        week, _, final_counts, final_sites = case_row
        start, end = audit.japan_week_dates(YEAR, week)
        audit.require(key == f"{YEAR}-W{week:02d}", "misaligned legacy age and final week labels")
        early = early_stream_rows[0]
        for stream in early_stream_rows:
            audit.require(sum(count for count, _ in stream[:6]) == stream[6][0],
                          f"{key}: archived health-centre counts do not sum")
        controls = zip(*(stream[:-1] for stream in early_stream_rows[1:]), strict=True)
        site_intervals = [
            site_bounds(pairs, f"{key} {area}")
            for area, pairs in zip(AREAS[:-1], controls, strict=True)
        ]
        for (count, hundredths), (low, high) in zip(early[:-1], site_intervals, strict=True):
            audit.require(any((2 * hundredths - 1) * n <= 200 * count <= (2 * hundredths + 1) * n
                              for n in range(low, high + 1)),
                          f"{key}: archived RSV rate and non-RSV site bounds disagree")
        lows, highs = zip(*site_intervals, strict=True)
        audit.require(sum(lows[:6]) <= lows[6] <= highs[6] <= sum(highs[:6]),
                      f"{key}: archived health-centre site bounds do not cover the prefecture")
        audit.require(sum(count for count, _ in late[:6]) == late[6][0] == final_counts[-1],
                      f"{key}: final Okinawa totals differ")
        audit.require(early[6][0] == sum(age_counts), f"{key}: archived age and geography totals differ")
        audit.require(late[7][0] == final_counts[0], f"{key}: final national totals differ")
        hokkaido_counts = [age[week - 1] for age in hokkaido]
        audit.require(hokkaido_counts[0] == sum(hokkaido_counts[1:]) == final_counts[1],
                      f"{key}: Hokkaido age and final totals differ")
        yield (key, start, end, early[6][0], sum(age_counts[:3]), lows[6], highs[6], final_sites[-1],
               sum(a == b for a, b in zip(early[:6], late[:6], strict=True)),
               sum(low == high for low, high in site_intervals[:6]),
               early[7][0], final_counts[0], hokkaido_counts[0], sum(hokkaido_counts[1:4]), final_sites[1])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("legacy_zip", type=Path, help="pinned Okinawa 2016 W09 weekly workbook ZIP")
    parser.add_argument("yearbook_zip", type=Path, help="pinned Okinawa 2016 final weekly yearbook ZIP")
    parser.add_argument("hokkaido_csv", type=Path, help="pinned Hokkaido 2016 weekly age CSV")
    parser.add_argument("final_dir", type=Path, help="directory of pinned NESID final workbooks")
    args = parser.parse_args()
    rows = list(compare(args.legacy_zip, args.yearbook_zip, args.hokkaido_csv, args.final_dir))
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(("week", "diagnosis_start", "diagnosis_end", "okinawa_archived_all_age",
                     "okinawa_archived_under_two", "okinawa_archived_sites_min", "okinawa_archived_sites_max",
                     "okinawa_final_sites", "matching_area_count_rate_pairs", "exact_archived_area_site_counts",
                     "national_archived_all_age", "national_final_all_age", "hokkaido_all_age",
                     "hokkaido_under_two", "hokkaido_final_sites"))
    writer.writerows(rows)


if __name__ == "__main__":
    main()
