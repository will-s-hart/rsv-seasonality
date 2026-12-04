#!/usr/bin/env python3
"""Verify Census 2010 TIGER/Line block coverage against Summary File 1."""

import argparse
import csv
from hashlib import file_digest
from pathlib import Path
from urllib.parse import urlsplit
from zipfile import ZipFile

import shapefile

TIGER_SOURCES = Path(__file__).resolve().parents[1] / "data" / "us-tiger2010-tabblock-sources.csv"


def source_rows(path):
    with path.open(newline="") as stream:
        rows = list(csv.DictReader(stream))
    by_state = {row["state_fips"]: row for row in rows}
    if len(by_state) != len(rows):
        raise ValueError(f"{path.name}: duplicate state FIPS")
    return by_state


def check_digest(stream, expected, name):
    if file_digest(stream, "sha256").hexdigest() != expected:
        raise ValueError(f"{name}: SHA-256 mismatch")


def sf1_keys(archive, source):
    name = source["geography_member"]
    with ZipFile(archive) as source_zip:
        with source_zip.open(name) as geography:
            check_digest(geography, source["geography_sha256"], name)
        with source_zip.open(name) as geography:
            keys = [
                row[27:32] + row[54:60] + row[61:65]
                for row in geography
                if row[8:13] == b"10100"
            ]
    keys_set = set(keys)
    if not keys or len(keys) != len(keys_set):
        raise ValueError(f"{name}: absent or duplicate block GEOIDs")
    return keys_set


def tiger_keys(archive, source):
    if archive.stat().st_size != int(source["archive_bytes"]):
        raise ValueError(f"{archive.name}: archive size differs from the pin")
    with archive.open("rb") as stream:
        check_digest(stream, source["archive_sha256"], archive.name)
    with ZipFile(archive) as source_zip:
        with source_zip.open(archive.stem + ".dbf") as dbf, shapefile.Reader(dbf=dbf) as table:
            fields = ("STATEFP10", "COUNTYFP10", "TRACTCE10", "BLOCKCE10")
            seen = set()
            for row in table.iterRecords(fields=[*fields, "GEOID10", "INTPTLAT10", "INTPTLON10"]):
                key = row["GEOID10"]
                latitude = float(row["INTPTLAT10"])
                longitude = float(row["INTPTLON10"])
                if (
                    row["STATEFP10"] != source["state_fips"]
                    or key != "".join(row[field] for field in fields)
                    or len(key) != 15
                    or not key.isdigit()
                ):
                    raise ValueError(f"{archive.name}: invalid block GEOID {key}")
                if not (-90 <= latitude <= 90 and -180 <= longitude <= 180):
                    raise ValueError(f"{archive.name}: invalid internal point for {key}")
                encoded = key.encode("ascii")
                if encoded in seen:
                    raise ValueError(f"{archive.name}: duplicate block GEOID {key}")
                seen.add(encoded)
            if len(seen) != table.numRecords:
                raise ValueError(f"{archive.name}: DBF row count differs from the header")
    return seen


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("tiger_archives", type=Path)
    parser.add_argument("sf1_archives", type=Path)
    parser.add_argument("sf1_sources", type=Path, help="pinned source manifest from PR #69")
    args = parser.parse_args()
    tiger_sources = source_rows(TIGER_SOURCES)
    sf1_sources = source_rows(args.sf1_sources)
    if tiger_sources.keys() != sf1_sources.keys():
        raise ValueError("TIGER/Line and SF1 source manifests cover different states")

    total = 0
    for state, tiger_source in tiger_sources.items():
        tiger_name = Path(urlsplit(tiger_source["archive_url"]).path).name
        sf1_source = sf1_sources[state]
        sf1_name = Path(urlsplit(sf1_source["archive_url"]).path).name
        actual = tiger_keys(args.tiger_archives / tiger_name, tiger_source)
        expected = sf1_keys(args.sf1_archives / sf1_name, sf1_source)
        if actual != expected:
            raise ValueError(
                f"{tiger_name}: {len(expected - actual)} missing and "
                f"{len(actual - expected)} extra GEOIDs"
            )
        total += len(actual)
        print(f"{state}: {len(actual)} matched block GEOIDs")
    print(f"{total} matched block GEOIDs")


if __name__ == "__main__":
    main()
