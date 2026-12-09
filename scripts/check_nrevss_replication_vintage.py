#!/usr/bin/env python3
"""Compare the pinned historical NREVSS export with dated copies and platform metadata."""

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
OFFICIAL_ARCHIVE_SHA256 = "cad7fe88b43397ac6e8a1c42be028d076789c61739898eeb88ad073dec9b1f60"
ROW_METADATA_FIELDS = (":id", ":created_at", ":updated_at")
ROW_METADATA_SHA256 = "0ac11d128f9258879ffcb73b8c0aa0bc8b742a5bd312195aadcb48c2ddc986d2"
PLATFORM_TIMESTAMP = "2022-10-21T13:28:12.659Z"


def read_pinned_csv(path, expected_sha256, fields):
    data = path.read_bytes()
    actual_sha256 = sha256(data).hexdigest()
    audit.require(
        actual_sha256 == expected_sha256,
        f"{path.name}: SHA-256 mismatch (expected {expected_sha256}, got {actual_sha256})",
    )
    reader = csv.reader(StringIO(data.decode("utf-8"), newline=""), strict=True)
    audit.require(next(reader, None) == list(fields), f"{path.name}: unexpected header")
    for number, row in enumerate(reader, start=2):
        audit.require(len(row) == len(fields), f"{path.name}:{number}: wrong field count")
        yield number, tuple(row)


def read_rows(path, expected_sha256, fields):
    rows = {}
    for number, row in read_pinned_csv(path, expected_sha256, fields):
        key = row[0], row[4], row[3]
        audit.require(key not in rows, f"{path.name}:{number}: duplicate key {key}")
        rows[key] = row
    return rows


def verify_row_metadata(path, cdc_rows):
    row_ids = set()
    published_rows = {}
    fields = ROW_METADATA_FIELDS + CDC_FIELDS
    for number, row in read_pinned_csv(path, ROW_METADATA_SHA256, fields):
        row_id, created_at, updated_at = row[:3]
        published = row[3:]
        key = published[0], published[4], published[3]
        location = f"{path.name}:{number}"
        audit.require(row_id and row_id not in row_ids, f"{location}: empty or repeated platform row ID")
        audit.require(key not in published_rows, f"{location}: duplicate key {key}")
        audit.require(created_at == updated_at == PLATFORM_TIMESTAMP, f"{location}: unexpected platform timestamp")
        row_ids.add(row_id)
        published_rows[key] = published
    audit.require(published_rows == cdc_rows, "The file with platform metadata differs from the pinned export")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("cdc_csv", type=Path, help="ordered CDC export matching the repository pin")
    parser.add_argument("study_csv", type=Path, help="replication file from the pinned study commit")
    parser.add_argument("--official-archive", type=Path,
                        help="decoded full CDC CSV preserved on 2 June 2023")
    parser.add_argument("--row-metadata", type=Path,
                        help="CDC CSV with the platform row identifiers and timestamps")
    args = parser.parse_args()
    try:
        cdc_rows = read_rows(args.cdc_csv, audit.load_pins()[audit.CDC_EXPORT], CDC_FIELDS)
        study_rows = read_rows(args.study_csv, STUDY_SHA256, STUDY_FIELDS)
        audit.require(cdc_rows.keys() == study_rows.keys(), "The two files have different source keys")
        changed = sum(row != study_rows[key] for key, row in cdc_rows.items())
        audit.require(changed == 0, f"The two files differ at {changed} source keys")
        moved = sum(left != right for left, right in zip(cdc_rows, study_rows))
        archive_moved = None
        if args.official_archive is not None:
            archive_rows = read_rows(args.official_archive, OFFICIAL_ARCHIVE_SHA256, STUDY_FIELDS)
            audit.require(cdc_rows == archive_rows, "The dated official archive differs from the pinned export")
            archive_moved = sum(left != right for left, right in zip(cdc_rows, archive_rows))
        if args.row_metadata is not None:
            verify_row_metadata(args.row_metadata, cdc_rows)
        groups, _, rows_by_method = audit.parse_nrevss(
            dict(zip(CDC_FIELDS, row)) for row in cdc_rows.values()
        )
    except (OSError, ValueError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")

    print(f"{len(cdc_rows)} complete rows matched across both files. {moved} moved positions.")
    if archive_moved is not None:
        print(f"All {len(cdc_rows)} rows matched the dated official CSV. {archive_moved} moved positions.")
    if args.row_metadata is not None:
        print(f"Verified {len(cdc_rows)} platform row IDs with creation and update timestamp {PLATFORM_TIMESTAMP}.")
    for method in audit.NREVSS_METHODS:
        print(f"{method} has {rows_by_method[method]} source rows.")
        for region in (1, 5):
            print(f"  Region {region} has {len(groups[method, region])} rows in MMWR years 2013–2019.")


if __name__ == "__main__":
    main()
