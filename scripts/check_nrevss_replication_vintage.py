#!/usr/bin/env python3
"""Compare the pinned historical NREVSS export with the 2023 study copy."""

import argparse
import csv
from hashlib import sha256
from io import StringIO
from pathlib import Path

import check_surveillance_sources as audit


CDC_FIELDS = (
    "testtype", "season", "repweekcode", "repweekdate", "hhs_region", "rsvpos", "rsvtest", "outlier",
)
STUDY_FIELDS = (
    "Diagnostic Test Type ", "Surveillance Year", "Week ending Code ", "Week ending Date",
    "HHS region ", "RSV Detections", "RSV Tests", "Outlier",
)
STUDY_SHA256 = "e3266716160a04890d09644a3b4295d76d08d68c6f87f8405aea7030b625ca0f"


def read_rows(path, expected_sha256, fields):
    data = path.read_bytes()
    actual_sha256 = sha256(data).hexdigest()
    audit.require(
        actual_sha256 == expected_sha256,
        f"{path.name}: SHA-256 mismatch (expected {expected_sha256}, got {actual_sha256})",
    )
    reader = csv.reader(StringIO(data.decode("utf-8"), newline=""), strict=True)
    audit.require(next(reader, None) == list(fields), f"{path.name}: unexpected header")
    rows = {}
    for number, row in enumerate(reader, start=2):
        audit.require(len(row) == len(fields), f"{path.name}:{number}: wrong field count")
        key = row[0], row[4], row[3]
        audit.require(key not in rows, f"{path.name}:{number}: duplicate key {key}")
        rows[key] = tuple(row)
    return rows


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("cdc_csv", type=Path, help="ordered CDC export matching the repository pin")
    parser.add_argument("study_csv", type=Path, help="replication file from the pinned study commit")
    args = parser.parse_args()
    try:
        cdc_rows = read_rows(args.cdc_csv, audit.load_pins()[audit.CDC_EXPORT], CDC_FIELDS)
        study_rows = read_rows(args.study_csv, STUDY_SHA256, STUDY_FIELDS)
        audit.require(cdc_rows.keys() == study_rows.keys(), "The two files have different source keys")
        changed = sum(row != study_rows[key] for key, row in cdc_rows.items())
        audit.require(changed == 0, f"The two files differ at {changed} source keys")
        moved = sum(left != right for left, right in zip(cdc_rows, study_rows))
        groups, _, rows_by_method = audit.parse_nrevss(
            dict(zip(CDC_FIELDS, row)) for row in cdc_rows.values()
        )
    except (OSError, ValueError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")

    print(f"{len(cdc_rows)} complete rows matched across both files. {moved} moved positions.")
    for method in audit.NREVSS_METHODS:
        print(f"{method} has {rows_by_method[method]} source rows.")
        for region in (1, 5):
            print(f"  Region {region} has {len(groups[method, region])} rows in MMWR years 2013–2019.")


if __name__ == "__main__":
    main()
