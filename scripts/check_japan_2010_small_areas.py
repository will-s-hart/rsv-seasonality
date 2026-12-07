#!/usr/bin/env python3
"""Check published Japan 2010 census totals and combined-area links."""

import argparse
import csv
from collections import Counter, defaultdict
from hashlib import file_digest
from pathlib import Path
from statistics import median
from zipfile import ZipFile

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
    import shapefile

    feature_keys = Counter()
    residents = Counter()
    area = Counter()
    with ZipFile(path) as archive:
        with archive.open(f"h22ka{code}.dbf") as dbf:
            with shapefile.Reader(dbf=dbf, encoding="cp932") as table:
                for row in table.iterRecords(fields=["KEY_CODE", "JINKO", "AREA"]):
                    key = row["KEY_CODE"]
                    feature_keys[key] += 1
                    residents[key] += row["JINKO"]
                    area[key] += row["AREA"]
    return feature_keys, residents, area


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


def check_population_ownership(code, rows, features, gis_residents, area, *, report=True):
    owners = {}
    empty_keys = set()
    unlinked_keys = features.keys() - rows.keys()
    if unlinked_keys - ({"47"} if code == "47" else set()):
        raise ValueError("Unexpected boundary keys without a Table 2 row")
    if any(gis_residents[key] != 0 for key in unlinked_keys):
        raise ValueError("Boundary keys without a Table 2 row carry GIS population")
    for key in features.keys() & rows.keys():
        row = rows[key]
        if row[11] == "-":
            if row[5] or row[6] or gis_residents[key] != 0:
                raise ValueError("Published no-count geometry has an unexpected link or GIS population")
            empty_keys.add(key)
            continue
        owner = row[1] + row[5] if row[11] == "X" else key
        if owner not in rows or not rows[owner][11].isdigit():
            raise ValueError("Boundary geometry lacks a published numeric population owner")
        owners[key] = owner

    controls = {key: int(row[11]) for key, row in rows.items() if row[3] == "1"}
    totals = Counter()
    for owner in set(owners.values()):
        totals[owner[:5]] += int(rows[owner][11])
    if totals != controls:
        raise ValueError("Population owners do not reproduce the municipality and ward controls")

    children = defaultdict(set)
    for key in rows:
        if len(key) == 11:
            children[key[:9]].add(key)
    withheld_children = set()
    combined_children = set()
    combined_empty_fractions = []
    for key in children.keys() - features.keys():
        row = rows[key]
        if row[11] != "X" and not row[6]:
            continue
        group = children[key]
        if group - features.keys():
            raise ValueError("Missing geometry for a child of a withheld parent or combined destination")
        if row[11] == "X":
            if any(owners[child] == key for child in group - empty_keys):
                raise ValueError("A withheld parent's child points to the withheld parent")
            withheld_children.update(group)
        else:
            if any(owners[child] != key for child in group - empty_keys):
                raise ValueError("A combined parent has a child with an unexpected numeric owner")
            combined_children.update(group)
            empty_area = sum(area[child] for child in group & empty_keys)
            if empty_area > 0:
                combined_empty_fractions.append(empty_area / sum(area[child] for child in group))

    if report:
        print(
            f"{len(set(owners.values()))} unique published population owners, "
            f"{sum(features[key] for key in owners)} pieces with an owner, "
            f"{sum(features[key] for key in empty_keys)} no-count pieces and "
            f"{sum(features[key] for key in unlinked_keys)} unlinked zero-GIS-population pieces. "
            f"All {len(controls)} municipality and ward controls match."
        )
        if withheld_children:
            linked = withheld_children - empty_keys
            print(
                f"Withheld-parent children: {len(linked)} linked keys to "
                f"{len({owners[child] for child in linked})} published owners, "
                f"{len(withheld_children & empty_keys)} no-count keys."
            )
        if combined_children:
            print(
                f"Combined-parent children: {len(combined_children - empty_keys)} linked keys, "
                f"{len(combined_children & empty_keys)} no-count keys."
            )
        if combined_empty_fractions:
            print(
                f"{len(combined_empty_fractions)} parents have positive no-count area "
                f"(median {median(combined_empty_fractions):.1%}, max {max(combined_empty_fractions):.1%} "
                "of published child area among those parents)."
            )
    return owners, controls


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("inputs", type=Path, help="directory with the four pinned files")
    args = parser.parse_args()
    paths = check_sources(args.inputs)
    for code, (name, expected) in PREFECTURES.items():
        rows = read_table(paths[code, "population"])
        features, gis_residents, area = read_boundaries(paths[code, "boundary"], code)
        municipal_total = sum(int(row[11]) for row in rows.values() if row[3] == "1")
        if municipal_total != expected or sum(gis_residents.values()) != expected:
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
        check_population_ownership(code, rows, features, gis_residents, area)


if __name__ == "__main__":
    main()
