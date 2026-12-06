#!/usr/bin/env python3
"""Validate pinned NCHS territorial archives and export audited PR and VI birth months."""

import argparse
from collections import Counter
import csv
from hashlib import sha256
from io import BytesIO
from pathlib import Path
import sys
import tomllib
from zipfile import BadZipFile, ZipFile
from zlib import crc32


CONTRACT = Path(__file__).resolve().parents[1] / "data/natality-sources.toml"
TERRITORIES = {b"PR": "72", b"VI": "78"}
MONTHS = range(1, 13)


def read_member(directory, year, release, decoded_2015):
    path = directory / f"Nat{year}ps.zip"
    archive_bytes = path.read_bytes()
    if sha256(archive_bytes).hexdigest() != release["sha256"]:
        raise ValueError(f"{path.name}: SHA-256 mismatch")
    with ZipFile(BytesIO(archive_bytes)) as archive:
        if archive.namelist() != [release["member"]]:
            raise ValueError(f"{path.name}: unexpected archive members")
        info = archive.getinfo(release["member"])
        if year == 2015:
            data = decoded_2015.read_bytes()
            if sha256(data).hexdigest() != release["member_sha256"]:
                raise ValueError("decoded 2015 member: SHA-256 mismatch")
        else:
            data = archive.read(info)
        if len(data) != info.file_size or crc32(data) != info.CRC:
            raise ValueError(f"{path.name}: member size or CRC mismatch")
    return data


def count_months(data, year):
    # The 2013 layout has different offsets and a shorter fixed record width.
    width, birth_year, birth_month, residence, occurrence = (
        (775, 14, 18, 108, 29) if year == 2013 else (1345, 8, 12, 88, 23)
    )
    target_year = str(year).encode("ascii")
    months, places = Counter(), Counter()
    for number, row in enumerate(data.splitlines(), start=1):
        if len(row) != width or row[birth_year:birth_year + 4] != target_year:
            raise ValueError(f"{year} record {number}: unexpected record length or birth year")
        value = row[birth_month:birth_month + 2]
        if not value.isdigit() or int(value) not in MONTHS:
            raise ValueError(f"{year} record {number}: invalid birth month")
        places[row[occurrence:occurrence + 2]] += 1
        months[row[residence:residence + 2], int(value)] += 1
    return months, places


def observed_rows(directory, releases, decoded_2015):
    for year in range(2013, 2020):
        release = releases[str(year)]
        months, places = count_months(read_member(directory, year, release, decoded_2015), year)
        for territory, location_id in TERRITORIES.items():
            control = release.get(f"{territory.decode('ascii').lower()}_annual")
            if control is None:
                if places[territory]:
                    raise ValueError(f"{year} {location_id}: occurrence records without an annual control")
                for month in MONTHS:
                    yield year, f"{month:02d}", location_id, "", "unavailable"
                continue
            counts = [months[territory, month] for month in MONTHS]
            if sum(counts) != control or not all(counts):
                raise ValueError(f"{year} {location_id}: monthly coverage or annual total disagrees with control")
            for month, count in zip(MONTHS, counts):
                yield year, f"{month:02d}", location_id, count, "verified_annual"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path, help="directory of untouched NatYYYYps.zip archives")
    parser.add_argument("--decoded-2015", type=Path, required=True, help="PPMd-decoded 2015 archive member")
    args = parser.parse_args()
    try:
        with CONTRACT.open("rb") as stream:
            releases = tomllib.load(stream)["territories"]["years"]
        rows = list(observed_rows(args.directory, releases, args.decoded_2015))
    except (OSError, BadZipFile, ValueError, KeyError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(("year", "month", "location_id", "births", "coverage"))
    writer.writerows(rows)


if __name__ == "__main__":
    main()
