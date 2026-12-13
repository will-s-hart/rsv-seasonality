#!/usr/bin/env python3
"""Reconcile the national month and prefecture-year margins of Japan's foreign-birth appendix."""

import argparse
import csv
import json
from pathlib import Path
import tomllib

from check_natality import MANIFEST, MONTHS, PREFECTURES, parse_counts, read_counts
from stage_first_panel import DEMOGRAPHY, verify_demography
from stage_japan_natality import CITY_REPRINT_CODES, JAPAN_LABELS, compact, prefecture_code, read_release


NATIONALITIES = ("韓国・朝鮮", "中国", "フィリピン", "タイ", "米国", "英国", "ブラジル", "ペル-", "その他")
MONTH_HEADER = ["", "", "総数", *(f"{int(month)}月" for month in MONTHS)]
PREFECTURE_HEADER = ["", "母-総数", *NATIONALITIES]
PILOT_PREFECTURES = {"01", "47"}


def table_rows(source_dir, year, source, number, leading_columns):
    path = source_dir / f"{source['stat_infid']}.csv"
    rows = read_release(path, year, source["sha256"])
    if not compact(rows[1][0]).startswith(f"中巻付録【日本における外国人】出生第{number}表"):
        raise ValueError(f"{path}: expected the foreign birth appendix Table {number}")
    rows = [list(map(compact, row)) for row in rows]
    return rows[rows.index(leading_columns) + 1 :]


def numeric_cells(values, label):
    return parse_counts(["0" if value == "-" else value for value in values], label)


def national_month_counts(rows, year):
    labels = ("総数", *NATIONALITIES)
    if len(rows) != 3 * len(labels):
        raise ValueError(f"{year}: incomplete foreign birth month table")
    by_nationality = {}
    for index, label in enumerate(labels):
        triplet = rows[3 * index : 3 * (index + 1)]
        if [row[:2] for row in triplet] != [[label, "総数"], ["", "男"], ["", "女"]]:
            raise ValueError(f"{year}: unexpected month-table rows for {label}")
        total, male, female = (numeric_cells(row[2:], label) for row in triplet)
        if any(len(row) != 13 or row[0] != sum(row[1:]) for row in (total, male, female)):
            raise ValueError(f"{year}: annual total differs from published months for {label}")
        if total != tuple(m + f for m, f in zip(male, female, strict=True)):
            raise ValueError(f"{year}: sex counts disagree with total for {label}")
        by_nationality[label] = total
    national = by_nationality.pop("総数")
    if national != tuple(map(sum, zip(*by_nationality.values(), strict=True))):
        raise ValueError(f"{year}: national month total differs from the nationality groups")
    return national, tuple(by_nationality[label][0] for label in NATIONALITIES)


def prefecture_year_counts(rows, year):
    by_location = {}
    expected = PREFECTURES | {"national", "abroad"} | CITY_REPRINT_CODES
    for label, *values in rows:
        location = JAPAN_LABELS.get(label, prefecture_code(label))
        counts = numeric_cells(values, label)
        if location not in expected or location in by_location or len(counts) != len(PREFECTURE_HEADER) - 1:
            raise ValueError(f"{year}: invalid or duplicate appendix geography {label}")
        if counts[0] != sum(counts[1:]):
            raise ValueError(f"{year}: nationality groups disagree with total for {label}")
        by_location[location] = counts
    if by_location.keys() != expected:
        raise ValueError(f"{year}: incomplete foreign birth prefecture table")
    regional = [by_location[code] for code in PREFECTURES | {"abroad"}]
    if by_location["national"] != tuple(map(sum, zip(*regional, strict=True))):
        raise ValueError(f"{year}: prefectures and abroad do not sum to national foreign births")
    return by_location


def reconcile(source_dir, sources):
    verify_demography()
    baseline = read_counts(DEMOGRAPHY / "jp-births.csv", dict.fromkeys(sources, PILOT_PREFECTURES),
                           ("births", "male", "female"))
    results = {}
    for year, source in sorted(sources.items()):
        monthly = table_rows(source_dir, year, source["month"], 2, MONTH_HEADER)
        prefectures = table_rows(source_dir, year, source["prefecture"], 4, PREFECTURE_HEADER)
        national, nationality_totals = national_month_counts(monthly, year)
        areas = prefecture_year_counts(prefectures, year)
        if (national[0], *nationality_totals) != areas["national"]:
            raise ValueError(f"{year}: national totals disagree between appendix tables")
        location_totals = {}
        for code in sorted(PILOT_PREFECTURES):
            main_total = sum(baseline[year, month, code][0] for month in MONTHS)
            location_totals[code] = {"main_births": main_total, "foreign_births": areas[code][0]}
        results[year] = {
            "foreign_births": national[0],
            "foreign_births_by_month": dict(zip(MONTHS, national[1:], strict=True)),
            "foreign_births_abroad_address": areas["abroad"][0],
            "annual_summary_births": source["summary"]["births"],
            "pilot_prefectures": location_totals,
        }
    return results


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source_dir", type=Path, help="directory with the pinned e-Stat CSVs named by stat_infid")
    args = parser.parse_args()
    try:
        sources = tomllib.loads(MANIFEST.read_text(encoding="utf-8"))["japan"]["foreign_births"]["years"]
        report = reconcile(args.source_dir, sources)
    except (OSError, ValueError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()
