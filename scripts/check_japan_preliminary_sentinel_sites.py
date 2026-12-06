#!/usr/bin/env python3
"""Bound archived IDWR pediatric site counts from non-RSV count/rate pairs."""

import argparse
import csv
from datetime import date
from hashlib import sha256
from io import StringIO
from pathlib import Path
import re
import sys

import check_surveillance_sources as audit


AREAS = ("総数", *(label.split("(")[0] for label in audit.NESID_AREAS[1:]))
PEDIATRIC_CONTROLS = (
    "咽頭結膜熱", "Ａ群溶血性レンサ球菌咽頭炎", "感染性胃腸炎", "水痘",
    "手足口病", "伝染性紅斑", "突発性発しん", "ヘルパンギーナ", "流行性耳下腺炎",
)


def verified_bytes(path, expected):
    contents = path.read_bytes()
    audit.require(sha256(contents).hexdigest() == expected, f"{path.name}: SHA-256 mismatch")
    return contents


def parse_pair(count, rate, label):
    if count == rate == "-":
        return None
    audit.require(re.fullmatch(r"[0-9]+", count), f"{label}: invalid report count")
    audit.require(
        re.fullmatch(r"[0-9]+(?:\.[0-9]{1,2})?", rate), f"{label}: invalid per-site rate",
    )
    whole, _, fraction = rate.partition(".")
    return int(count), 100 * int(whole) + int(fraction.ljust(2, "0"))


def site_bounds(pairs, label):
    """Integer site counts whose exact rates lie within half a hundredth."""
    minimum, maximum = 1, None
    for count, hundredths in pairs:
        denominator = 2 * hundredths + 1
        lower = (200 * count + denominator - 1) // denominator
        minimum = max(minimum, lower)
        if hundredths:
            upper = 200 * count // (2 * hundredths - 1)
            maximum = upper if maximum is None else min(maximum, upper)
    audit.require(
        maximum is not None and minimum <= maximum,
        f"{label}: expected a finite nonempty site-count interval",
    )
    return minimum, maximum


def archived_rows(contents, year, week):
    rows = list(csv.reader(StringIO(contents.decode("cp932"), newline="")))
    label = f"{year}-W{week:02d}"
    start, end = audit.japan_week_dates(year, week)
    interval = f"{year}年{week:02d}週({start:%m月%d日}～{end:%m月%d日})"
    audit.require(rows[1][0] == interval, f"{label}: wrong diagnosis interval")
    compiled = re.fullmatch(r"(\d{4})年(\d{2})月(\d{2})日作成", rows[1][1])
    audit.require(compiled, f"{label}: missing compilation date")
    columns = [rows[2].index(disease) for disease in (*PEDIATRIC_CONTROLS, audit.RSV)]
    for column in columns:
        audit.require(rows[3][column:column + 2] == ["報告", "定当"], f"{label}: wrong rate columns")
    data = [row for row in rows[4:] if any(row)]
    audit.require(tuple(row[0] for row in data) == AREAS, f"{label}: wrong area labels")
    return date(*map(int, compiled.groups())), columns, data


def compare_week(contents, year, week, final_sites, entry):
    compiled, columns, data = archived_rows(contents, year, week)
    start, end = audit.japan_week_dates(year, week)
    posted = date.fromisoformat(entry["archive_posted_on"])
    label = entry["week"]
    audit.require(
        compiled.isoformat() == entry["compiled_on"] and end <= compiled <= posted,
        f"{label}: inconsistent archive dates",
    )
    controls = [
        [parse_pair(*row[col:col + 2], f"{label} {row[0]}") for col in columns[:-1]]
        for row in data
    ]
    for national, *prefectures in zip(*controls):
        audit.require(
            national and national[0] == sum(pair[0] for pair in prefectures if pair),
            f"{label}: national control count differs from prefecture sum",
        )
    bounds = [
        site_bounds((pair for pair in rates if pair), f"{label} {row[0]}")
        for rates, row in zip(controls, data)
    ]
    national_low, national_high = bounds[0]
    prefecture_low, prefecture_high = map(sum, zip(*bounds[1:]))
    bounds[0] = max(national_low, prefecture_low), min(national_high, prefecture_high)
    audit.require(bounds[0][0] <= bounds[0][1], f"{label}: national and prefecture bounds disagree")

    rsv_column = columns[-1]
    for area_code, (row, (low, high), final) in enumerate(zip(data, bounds, final_sites)):
        rsv_count, rsv_rate = row[rsv_column:rsv_column + 2]
        pair = parse_pair(rsv_count, rsv_rate, f"{label} {row[0]} RSV") if rsv_rate else None
        compatible = None
        if pair is not None:
            count, hundredths = pair
            compatible = any(
                (2 * hundredths - 1) * sites <= 200 * count <= (2 * hundredths + 1) * sites
                for sites in range(low, high + 1)
            )
        yield (
            label, start, end, compiled, posted, f"{area_code:02d}",
            low, high, final, low <= final <= high, compatible,
        )


def compare_archive(preliminary_dir, final_dir, manifest):
    with manifest.open(encoding="utf-8", newline="") as stream:
        entries = list(csv.DictReader(stream))
    pins = audit.load_pins()
    offset = 0
    for year in audit.YEARS:
        name = audit.workbook_name(year, "14-1")
        verified_bytes(final_dir / name, pins[name])
        weeks, sites = audit.read_nesid_sites(final_dir, year)
        annual_entries = entries[offset:offset + weeks]
        expected = [f"{year}-W{week:02d}" for week in range(1, weeks + 1)]
        audit.require([entry["week"] for entry in annual_entries] == expected, f"{year}: archive weeks")
        for week, entry in enumerate(annual_entries, start=1):
            final = audit.integer_counts([row[week + 2] for row in sites[5:53]], entry["week"], 1)
            audit.require(final[0] == sum(final[1:]), f"{entry['week']}: final site sum")
            contents = verified_bytes(preliminary_dir / f"{entry['week']}.csv", entry["csv_sha256"])
            yield from compare_week(contents, year, week, final, entry)
        offset += weeks
    audit.require(offset == len(entries), "Unexpected extra archive manifest rows")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("preliminary_dir", type=Path, help="pinned weekly preliminary IDWR CSVs")
    parser.add_argument("final_dir", type=Path, help="pinned final NESID workbooks")
    parser.add_argument("archive_manifest", type=Path, help="preliminary IDWR capture manifest")
    args = parser.parse_args()
    records = list(compare_archive(args.preliminary_dir, args.final_dir, args.archive_manifest))
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow([
        "week", "diagnosis_start", "diagnosis_end", "compiled", "archive_posted", "prefecture_code",
        "archived_sites_min", "archived_sites_max", "final_sites", "final_compatible",
        "archived_rsv_rate_compatible",
    ])
    writer.writerows(records)


if __name__ == "__main__":
    main()
