#!/usr/bin/env python3
"""Reconcile historical Sapporo RSV counts, recorded sites, and age bins."""

import argparse
import csv
from decimal import Decimal
from fractions import Fraction
from io import StringIO
from pathlib import Path
import sys
from unicodedata import normalize

import check_surveillance_sources as audit
from check_hokkaido_training_age_mix import FINAL_AGES, SOURCES as HOKKAIDO_AGES, regional_counts
from check_japan_preliminary_sentinel_sites import verified_bytes
from check_japan_regional_sentinel_sites import hokkaido_pairs


DATA = Path(__file__).resolve().parents[1] / "data"
YEARS = range(2014, 2020)
CITY = "札幌市"
WARDS = ("中央区", "北区", "東区", "白石区", "厚別区", "豊平区", "清田区", "南区", "西区", "手稲区")
CITY_AGES = (
    "～6ヶ月", "6～12ヶ月", *(f"{age}歳" for age in range(1, 10)), "10～14歳", "15～19歳", "20歳以上",
)
CITY_AGE_HEADER = ("疾病名", "報告年", "報告週", *CITY_AGES, "合計", "定点数", "定点あたり報告数")
FIELDS = (
    "year", "week", "diagnosis_start", "diagnosis_end",
    "city_age_reports", "city_age_under_two", "city_sites", "ward_site_denominators_identified",
    "prefecture_city_reports", "prefecture_reports", "prefecture_under_two",
    "national_final_prefecture_reports", "national_final_prefecture_sites",
    "remainder_reports", "remainder_under_two", "reporting_series_match",
)


def ledger(path):
    with path.open(encoding="utf-8", newline="") as stream:
        return list(csv.DictReader(stream))


def load_sources():
    sources = {(row["source"], int(row["year"])): row for row in ledger(DATA / "sapporo-rsv-reporting-sources.csv")}
    sources.update({("prefecture_age", int(row["year"])): row for row in ledger(HOKKAIDO_AGES)
                    if int(row["year"]) in YEARS})
    sources.update({("prefecture_area", int(row["year"])): row
                    for row in ledger(DATA / "hokkaido-sentinel-revision-sources.csv")
                    if row["filename"] in {"hh-613-2018.csv", "hh-613-2019.csv"}})
    audit.require(sources.keys() == {(kind, year) for year in YEARS for kind in
                                     ("city_age", "city_count", "city_rate", "prefecture_age", "prefecture_area")},
                  "Incorrect historical city and prefecture source set")
    return sources


def city_rows(contents):
    encoding = "utf-8-sig" if contents.startswith(b"\xef\xbb\xbf") else "cp932"
    return list(csv.reader(StringIO(contents.decode(encoding), newline="")))


def city_age_counts(contents, year, weeks):
    rows = city_rows(contents)
    audit.require(tuple(rows[0]) == CITY_AGE_HEADER, f"{year}: city age header")
    output = {}
    for row in rows[1:]:
        if not row or row[0] != audit.RSV:
            continue
        label = f"{year}: city age row"
        audit.require(len(row) == len(CITY_AGE_HEADER) and row[1] == str(year), label)
        week, *ages, total, sites = map(int, row[2:-1])
        audit.require(week not in output and min(ages) >= 0 and sum(ages) == total and sites > 0, label)
        audit.require(abs(Fraction(Decimal(row[-1])) - Fraction(total, sites)) <= Fraction(1, 200),
                      f"{year}-W{week:02d}: city age rate")
        output[week] = total, sites, ages
    audit.require(tuple(output) == tuple(weeks), f"{year}: city age week grid")
    return output


def ward_tables(contents, year, weeks, heading):
    rows = city_rows(contents)
    output = {}
    for index, row in enumerate(rows):
        if not row or row[-1] != heading:
            continue
        disease = row[0]
        audit.require(disease not in output and tuple(rows[index + 1]) == ("年", "週", *WARDS, CITY),
                      f"{year}: ward header for {disease}")
        body = rows[index + 2:index + 2 + len(weeks)]
        audit.require(len(body) == len(weeks) and all(
            len(line) == 2 + len(WARDS) + 1 and line[:2] == [str(year), str(week)]
            for week, line in zip(weeks, body, strict=True)), f"{year}: ward calendar for {disease}")
        output[disease] = {week: line[2:] for week, line in zip(weeks, body, strict=True)}
    audit.require(audit.RSV in output, f"{year}: RSV ward table missing")
    return output


def final_age_counts(final_dir, year):
    with audit.workbook(final_dir, year, "12-1") as (_, read_ages):
        table = read_ages(audit.RSV, 55)
    audit.check_areas(table[7:55], f"{year}: age table")
    audit.check_ages(table, str(year))
    columns = [normalize("NFKC", str(value)) for value in table[4]]
    return audit.integer_counts([table[8][columns.index(age)] for age in FINAL_AGES], str(year))


def truncated_rate(count, sites):
    return Decimal(count * 10000 // sites) / 10000


def compare(source_dir, final_dir):
    sources = load_sources()
    pins = audit.load_pins()
    for year in YEARS:
        for table in ("8-1", "12-1", "14-1"):
            name = audit.workbook_name(year, table)
            verified_bytes(final_dir / name, pins[name])
        week_count, final_sites = audit.read_nesid_sites(final_dir, year)
        weeks = range(1, week_count + 1)
        inputs = {kind: verified_bytes(source_dir / row["filename"], row["sha256"])
                  for (kind, row_year), row in sources.items() if row_year == year}
        city = city_age_counts(inputs["city_age"], year, weeks)
        counts = ward_tables(inputs["city_count"], year, weeks, "[報告数]")
        rates = ward_tables(inputs["city_rate"], year, weeks, "[定点当たり報告数]")
        audit.require(counts.keys() == rates.keys(), f"{year}: different ward disease sections")
        prefecture = hokkaido_pairs(inputs["prefecture_area"], audit.RSV, year, weeks)
        ages = regional_counts(inputs["prefecture_age"], year, week_count)
        final_ages = final_age_counts(final_dir, year)
        with audit.workbook(final_dir, year, "8-1") as (names, read_cases):
            final_weeks = list(audit.nesid_week_counts(year, week_count, final_sites, names, read_cases))
        audit.require(final_ages[0] == sum(row[2][1] for row in final_weeks), f"{year}: final annual and weekly totals")
        regional_ages = [sum(age) for age in ages]
        if regional_ages != final_ages:
            for age, regional, final in zip(FINAL_AGES, regional_ages, final_ages, strict=True):
                if regional != final:
                    print(f"{year}: {age} regional={regional}, national_final={final}", file=sys.stderr)

        for (week, _, final_count, final_site), prefecture_ages in zip(
                final_weeks, zip(*ages, strict=True), strict=True):
            start, end = audit.japan_week_dates(year, week)
            label = f"{year}-W{week:02d}"
            city_total, city_sites, city_ages = city[week]
            prefecture_pairs = prefecture[week]
            prefecture_city, prefecture_city_rate = prefecture_pairs[CITY] or (0, 0)
            prefecture_total, *_ = prefecture_pairs["北海道"]
            audit.require(city_total == int(counts[audit.RSV][week][-1]), f"{label}: city totals disagree")
            audit.require(prefecture_total == sum(prefecture_ages[1:]) == prefecture_ages[0],
                          f"{label}: prefectural age and area totals disagree")
            audit.require(prefecture_total == sum(pair[0] for area, pair in prefecture_pairs.items()
                                                  if area != "北海道" and pair is not None),
                          f"{label}: prefecture areas do not sum")
            audit.require(abs(Fraction(prefecture_city_rate, 100) - Fraction(prefecture_city, city_sites))
                          <= Fraction(1, 200), f"{label}: prefecture city rate")

            candidates = [set(range(1, city_sites + 1)) for _ in WARDS]
            for disease, by_week in counts.items():
                *ward_counts, total = map(int, by_week[week])
                *ward_rates, rate = map(Decimal, rates[disease][week])
                audit.require(min(ward_counts) >= 0 and sum(ward_counts) == total and
                              truncated_rate(total, city_sites) == rate, f"{label}: {disease} ward sums/rate")
                for remaining, count, reported in zip(candidates, ward_counts, ward_rates, strict=True):
                    remaining.intersection_update(n for n in remaining if truncated_rate(count, n) == reported)
            audit.require(all(candidates) and sum(min(c) for c in candidates) <= city_sites <=
                          sum(max(c) for c in candidates), f"{label}: ward denominators disagree")
            identified = sum(len(candidate) == 1 for candidate in candidates)

            city_under_two = sum(city_ages[:3])
            prefecture_under_two = sum(prefecture_ages[1:4])
            matched = city_total == prefecture_city and prefecture_total == final_count[1]
            if matched:
                audit.require(all(c <= p for c, p in zip(city_ages, prefecture_ages[1:], strict=True)),
                              f"{label}: city age counts exceed prefecture")
            yield (year, week, start, end, city_total, city_under_two, city_sites, identified,
                   prefecture_city, prefecture_total, prefecture_under_two, final_count[1], final_site[1],
                   prefecture_total - city_total if matched else "",
                   prefecture_under_two - city_under_two if matched else "", int(matched))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source_dir", type=Path, help="pinned Sapporo and Hokkaido source files")
    parser.add_argument("final_dir", type=Path, help="pinned final NESID workbooks")
    args = parser.parse_args()
    rows = list(compare(args.source_dir, args.final_dir))
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
