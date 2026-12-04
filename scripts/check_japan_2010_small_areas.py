#!/usr/bin/env python3
"""Check published Japan 2010 census totals and combined-area links."""

import argparse
import csv
from collections import Counter, defaultdict
from hashlib import file_digest
from pathlib import Path
from zipfile import ZipFile

import shapefile

SOURCES = Path(__file__).resolve().parents[1] / "data" / "japan-2010-small-area-sources.csv"
PREFECTURES = {"01": ("Hokkaido", 5_506_419), "47": ("Okinawa", 1_392_818)}


def check_sources(directory):
    with SOURCES.open(newline="") as stream:
        rows = list(csv.DictReader(stream))
    paths = {}
    for row in rows:
        path = directory / row["local_filename"]
        key = (row["prefecture_code"], row["kind"])
        if key in paths:
            raise ValueError(f"{path.name}: duplicate source entry")
        with path.open("rb") as stream:
            if file_digest(stream, "sha256").hexdigest() != row["sha256"]:
                raise ValueError(f"{path.name}: SHA-256 mismatch")
        paths[key] = path
    return paths


def read_table(path):
    with path.open(encoding="cp932", newline="") as stream:
        reader = csv.reader(stream)
        for _ in range(4):
            next(reader)
        rows = list(reader)
    # The table stores the municipality and the town/aza codes separately.
    by_key = {row[1] + row[2]: row for row in rows}
    if len(by_key) != len(rows):
        raise ValueError(f"{path.name}: duplicate Table 2 geographic key")
    return by_key


def read_boundaries(path, code):
    feature_keys = Counter()
    total = 0
    with ZipFile(path) as archive:
        with archive.open(f"h22ka{code}.dbf") as dbf:
            with shapefile.Reader(dbf=dbf, encoding="cp932") as table:
                for row in table.iterRecords(fields=["KEY_CODE", "JINKO"]):
                    feature_keys[row["KEY_CODE"]] += 1
                    total += row["JINKO"]
    return feature_keys, total


def check_combined_groups(rows, features):
    child_prefixes = {key[:9] for key in features if len(key) == 11}
    combined = {key: set(row[6].split(";")) for key, row in rows.items() if row[6]}
    sources = defaultdict(set)
    parent_placeholders = 0
    for key, row in rows.items():
        if row[11] != "X":
            continue
        if row[4] != "秘匿地域":
            if row[3] != "2" or row[5] or key in features or key not in child_prefixes:
                raise ValueError("Unexpected withheld row without a combined-area link")
            parent_placeholders += 1
            continue
        target = row[1] + row[5]
        if key not in features or (target not in features and target not in child_prefixes):
            raise ValueError("Combined-area link lacks boundary support")
        if target not in combined or not rows[target][11].isdigit():
            raise ValueError("Combined-area recipient lacks a published total")
        sources[target].add(row[2])
    if sources != combined:
        raise ValueError("Published forward and reverse combined-area links differ")
    return (
        sum(map(len, sources.values())),
        len(combined),
        sum(target not in features for target in combined),
        parent_placeholders,
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("inputs", type=Path, help="directory with the four pinned files")
    args = parser.parse_args()
    paths = check_sources(args.inputs)
    for code, (name, expected) in PREFECTURES.items():
        rows = read_table(paths[code, "population"])
        features, boundary_total = read_boundaries(paths[code, "boundary"], code)
        municipal_total = sum(int(row[11]) for row in rows.values() if row[3] == "1")
        if municipal_total != expected or boundary_total != expected:
            raise ValueError(f"{name}: prefecture population totals do not reconcile")
        sources, recipients, parent_recipients, withheld_parents = check_combined_groups(
            rows, features
        )
        multi_feature = sum(count > 1 for count in features.values())
        print(
            f"{name}: {expected} residents, {len(rows)} table rows, "
            f"{sum(features.values())} boundary features, {multi_feature} keys with several pieces"
        )
        print(
            f"{sources} explicit links, {recipients} combined totals, "
            f"{parent_recipients} combined destinations with child geometry, "
            f"{withheld_parents} withheld parents without direct geometry"
        )


if __name__ == "__main__":
    main()
