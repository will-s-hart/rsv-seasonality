#!/usr/bin/env python3
"""Reconcile training-era health-centre surveillance with current Hokkaido tables."""

import argparse
from base64 import b32encode
import csv
from datetime import date, datetime, timedelta, timezone
from hashlib import sha1
from io import StringIO
from pathlib import Path
import sys

from check_hokkaido_weekly_vintages import CODES
from check_japan_preliminary_sentinel_sites import (
    PEDIATRIC_CONTROLS, parse_pair, site_bounds, verified_bytes,
)
from check_japan_regional_sentinel_sites import DATA, hokkaido_pairs
from check_surveillance_sources import RSV, japan_week_dates, require


AREAS = {
    "asahikawa": "旭川市",
    "esashi": "江差",
    "hakodate": "市立函館",
    "kucchan": "倶知安",
    "kushiro": "釧路",
    "oshima": "渡島",
    "yakumo": "八雲",
}
JST = timezone(timedelta(hours=9))
DISEASES = (*PEDIATRIC_CONTROLS, RSV)
CURRENT_DISEASES = {code: name for name, code in CODES.items()}


def archived_tables(contents, area, year):
    rows = list(csv.reader(StringIO(contents.decode("cp932"), newline="")))
    require(rows[:2] == [[f"{year}年"], ["定点把握感染症（週単位報告）データ"]],
            f"{area} {year}: unexpected archive title")
    rate_start = rows.index([f"定点当たり報告数-{area}保健所管内"]) + 1
    count_start = rows.index([f"報告数-{area}保健所管内"]) + 1
    week_count = len(rows[rate_start]) - 1
    weeks = range(1, week_count + 1)
    header = ["疾病名", *(f"{year}年第{week:02d}週" for week in weeks)]
    require(rows[rate_start] == header and rows[count_start] == header + ["累積"],
            f"{area} {year}: inconsistent archive week columns")
    require(1 <= week_count <= date(year, 12, 28).isocalendar().week,
            f"{area} {year}: invalid archive week count")

    tables = []
    for start, expected_length in ((rate_start, len(header)), (count_start, len(header) + 1)):
        end = rows.index([], start + 1) if [] in rows[start + 1:] else len(rows)
        body = rows[start + 1:end]
        values = {row[0]: row[1:len(header)] for row in body}
        require(len(values) == len(body) and all(len(row) == expected_length for row in body),
                f"{area} {year}: duplicate archive disease or invalid table width")
        require(all(disease in values for disease in DISEASES),
                f"{area} {year}: missing paediatric disease")
        tables.append(values)

    rates, counts = tables
    for column, week in enumerate(weeks):
        pairs = {disease: parse_pair(counts[disease][column], rates[disease][column], f"{area} {year} W{week}")
                 for disease in DISEASES}
        yield week, pairs


def bounds(pairs, label):
    controls = [pair for disease, pair in pairs.items() if disease != RSV and pair is not None]
    return site_bounds(controls, label) if any(rate for _, rate in controls) else (None, None)


def agrees_with_sites(pair, low, high):
    if pair is None or low is None:
        return None
    count, rate = pair
    return any((2 * rate - 1) * sites <= 200 * count <= (2 * rate + 1) * sites
               for sites in range(low, high + 1))


def inspect(directory):
    with (DATA / "hokkaido-local-weekly-vintage-sources.csv").open(encoding="utf-8", newline="") as f:
        sources = list(csv.DictReader(f))

    current = {}
    archive_rows = []
    for source in sources:
        name, kind = source["filename"], source["kind"]
        year = int(source["year"])
        contents = verified_bytes(directory / name, source["sha256"])
        if kind == "regional":
            code = source["disease_code"]
            weeks = range(1, 1 + date(year, 12, 28).isocalendar().week)
            require((year, code) not in current, f"{name}: repeated year and disease")
            current[year, code] = hokkaido_pairs(contents, CURRENT_DISEASES[code], year, weeks)
            continue
        require(kind == "archive", f"{name}: unknown source kind")
        require(b32encode(sha1(contents).digest()).decode() == source["cdx_digest"],
                f"{name}: CDX payload digest mismatch")
        key = source["health_centre"]
        stamp = datetime.strptime(source["capture_utc"], "%Y%m%d%H%M%S").replace(tzinfo=timezone.utc)
        for week, pairs in archived_tables(contents, AREAS[key], year):
            begin, end = japan_week_dates(year, week)
            require(end <= stamp.astimezone(JST).date(), f"{name}: capture precedes diagnosis interval end")
            archive_rows.append((key, year, week, begin, end, stamp, pairs))

    keys = set()
    for key, year, week, begin, end, stamp, pairs in sorted(archive_rows, key=lambda row: row[:6]):
        label = f"{key} {year}-W{week:02}"
        archive_key = (key, year, week, stamp)
        require(archive_key not in keys, f"{label}: duplicate capture")
        keys.add(archive_key)
        newer = {disease: current[year, code][week][AREAS[key]] for code, disease in CURRENT_DISEASES.items()}
        old_low, old_high = bounds(pairs, label)
        new_low, new_high = bounds(newer, label)
        old_count, old_rate = pairs[RSV] or (None, None)
        new_count, new_rate = newer[RSV] or (None, None)
        yield (
            key, year, week, begin, end, stamp.isoformat(), old_count, old_rate, old_low, old_high,
            agrees_with_sites(pairs[RSV], old_low, old_high), new_count, new_rate, new_low, new_high,
            agrees_with_sites(newer[RSV], new_low, new_high),
            sum(pairs[disease] != newer[disease] for disease in PEDIATRIC_CONTROLS),
        )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sources", type=Path)
    args = parser.parse_args()
    rows = list(inspect(args.sources))
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow((
        "health_centre", "year", "week", "week_start", "week_end", "capture_utc",
        "archive_count", "archive_rate_hundredths", "archive_sites_min", "archive_sites_max",
        "archive_rsv_site_compatible", "current_count", "current_rate_hundredths", "current_sites_min",
        "current_sites_max", "current_rsv_site_compatible", "changed_control_pairs",
    ))
    writer.writerows(rows)


if __name__ == "__main__":
    main()
