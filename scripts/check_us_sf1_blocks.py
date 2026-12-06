#!/usr/bin/env python3
"""Check pinned Census 2010 SF1 populations against county and state controls."""

import argparse
import csv
from collections import Counter
from hashlib import file_digest
from pathlib import Path
from urllib.parse import urlsplit
from zipfile import ZipFile

SOURCES = Path(__file__).resolve().parents[1] / "data" / "us-sf1-2010-sources.csv"
COUNTY_CONTROL_SHA256 = "837529bdee0378ab9f71f5706b7e66f574b57941a6f6eb3b38309242696f1aa1"


def check_digest(stream, expected, label):
    actual = file_digest(stream, "sha256").hexdigest()
    if actual != expected:
        raise ValueError(f"{label}: expected SHA-256 {expected}, got {actual}")


def read_population(archive, geography_name, population_name, state):
    """Join whole-state, county and block records to SF1 segment 01."""
    block_ids = set()
    block_totals = Counter()
    county_totals = {}
    state_total = None
    with archive.open(geography_name) as geography, archive.open(population_name) as population:
        for geo, segment in zip(geography, population, strict=True):
            # These byte ranges follow the SF1 fixed-width geographic header.
            level = geo[8:11]
            if geo[11:13] != b"00" or level not in (b"040", b"050", b"101"):
                continue
            record = geo[18:25]
            prefix, abbreviation, iteration, sequence, segment_record, count = (
                segment.rstrip().split(b",", 6)[:6]
            )
            if (
                geo[27:29] != state
                or prefix != b"SF1ST"
                or abbreviation != geo[6:8]
                or iteration != b"000"
                or sequence != b"01"
                or segment_record != record
            ):
                raise ValueError(f"{geography_name}: segment 01 key mismatch at {record!r}")
            people = int(geo[318:327])
            if people < 0 or people != int(count):
                raise ValueError(f"{geography_name}: POP100 and P001001 differ at {record!r}")

            county = geo[27:32].decode("ascii")
            if level == b"101":
                block = county + geo[54:60].decode("ascii") + geo[61:65].decode("ascii")
                if len(block) != 15 or not block.isdigit() or block in block_ids:
                    raise ValueError(f"{geography_name}: invalid or duplicate block {block}")
                block_totals[county] += people
                block_ids.add(block)
            elif level == b"050":
                if not county.isdigit() or county in county_totals:
                    raise ValueError(f"{geography_name}: invalid or duplicate county {county}")
                county_totals[county] = people
            else:
                if state_total is not None:
                    raise ValueError(f"{geography_name}: duplicate state record")
                state_total = people

    if not block_ids or dict(block_totals) != county_totals:
        raise ValueError(f"{geography_name}: block and county populations differ")
    if sum(county_totals.values()) != state_total:
        raise ValueError(f"{geography_name}: county and state populations differ")
    return len(block_ids), county_totals, state_total


def check_archive(directory, source):
    filename = Path(urlsplit(source["archive_url"]).path).name
    path = directory / filename
    if path.stat().st_size != int(source["archive_bytes"]):
        raise ValueError(f"{filename}: archive size differs from the pin")
    with path.open("rb") as stream:
        check_digest(stream, source["archive_sha256"], filename)

    geography_name = source["geography_member"]
    population_name = source["population_member"]
    with ZipFile(path) as archive:
        for name, column in (
            (geography_name, "geography_sha256"),
            (population_name, "population_sha256"),
        ):
            with archive.open(name) as stream:
                check_digest(stream, source[column], name)
        return read_population(archive, geography_name, population_name, source["state_fips"].encode())


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archives", type=Path, help="directory with the 12 official state ZIP files")
    parser.add_argument("county_controls", type=Path, help="SHA-pinned county table from PR #64")
    args = parser.parse_args()

    with args.county_controls.open("rb") as stream:
        check_digest(stream, COUNTY_CONTROL_SHA256, "county controls")
    with args.county_controls.open(newline="") as stream:
        rows = list(csv.DictReader(stream))
    controls = {row["county_geoid"]: row for row in rows}
    if len(controls) != len(rows):
        raise ValueError("county controls: duplicate county GEOID")

    with SOURCES.open(newline="") as stream:
        sources = list(csv.DictReader(stream))
    source_states = {row["state_fips"] for row in sources}
    if len(sources) != len(source_states) or source_states != {code[:2] for code in controls}:
        raise ValueError("source manifest and county controls cover different states")

    clock_totals = Counter()
    for source in sources:
        state = source["state_fips"]
        blocks, counties, residents = check_archive(args.archives, source)
        expected = {
            code: int(row["census2010_population"])
            for code, row in controls.items()
            if code.startswith(state)
        }
        if counties != expected:
            differing = sorted(
                code
                for code in set(counties) | set(expected)
                if counties.get(code) != expected.get(code)
            )
            raise ValueError(f"state {state}: county controls differ for {', '.join(differing)}")
        for code, people in counties.items():
            control = controls[code]
            if control["hhs_region"] != source["hhs_region"]:
                raise ValueError(f"county {code}: region differs from the source manifest")
            clock_totals[control["hhs_region"], control["time_zone"]] += people
        print(f"{source['state_abbr']}: {blocks} blocks, {len(counties)} counties, {residents} residents")

    for (region, clock), count in sorted(clock_totals.items()):
        print(f"HHS Region {region}, {clock}: {count} residents")


if __name__ == "__main__":
    main()
