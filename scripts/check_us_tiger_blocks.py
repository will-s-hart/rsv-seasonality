#!/usr/bin/env python3
"""Verify Census block coverage and optionally replay resident weights on the ERA5 grid."""

import argparse
import csv
from collections import Counter
from decimal import Decimal, ROUND_FLOOR
from hashlib import file_digest
from pathlib import Path
from urllib.parse import urlsplit
from zipfile import ZipFile

import shapefile

TIGER_SOURCES = Path(__file__).resolve().parents[1] / "data" / "us-tiger2010-tabblock-sources.csv"
COUNTY_CONTROL_SHA256 = "837529bdee0378ab9f71f5706b7e66f574b57941a6f6eb3b38309242696f1aa1"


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


def sf1_blocks(archive, source):
    name = source["geography_member"]
    blocks = {}
    with ZipFile(archive) as source_zip:
        with source_zip.open(name) as geography:
            check_digest(geography, source["geography_sha256"], name)
        with source_zip.open(name) as geography:
            for row in geography:
                if row[8:13] != b"10100":
                    continue
                key = row[27:32] + row[54:60] + row[61:65]
                people = int(row[318:327])
                if key in blocks or people < 0:
                    raise ValueError(f"{name}: duplicate block GEOID or invalid population for {key!r}")
                blocks[key] = people
    if not blocks:
        raise ValueError(f"{name}: no block GEOIDs")
    return blocks


def tiger_points(archive, source):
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
                latitude = Decimal(row["INTPTLAT10"])
                longitude = Decimal(row["INTPTLON10"])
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
                yield encoded, latitude, longitude
            if len(seen) != table.numRecords:
                raise ValueError(f"{archive.name}: DBF row count differs from the header")


def read_county_controls(path):
    with path.open("rb") as stream:
        check_digest(stream, COUNTY_CONTROL_SHA256, path.name)
    with path.open(newline="") as stream:
        rows = list(csv.DictReader(stream))
    controls = {row["county_geoid"]: row for row in rows}
    if len(controls) != len(rows):
        raise ValueError("Duplicate county control GEOID")
    return controls


def cell_index(coordinate):
    # Integer multiples of 0.25 degrees are centres. The south and west
    # edges are included, so a point exactly on an edge goes north or east.
    shifted = 4 * coordinate + Decimal("0.5")
    index = int(shifted.to_integral_value(rounding=ROUND_FLOOR))
    return index, shifted == index


def write_cell_controls(output, county_cells, controls):
    county_totals = Counter()
    cells = Counter()
    region_totals = Counter()
    clock_totals = Counter()
    for (county, latitude, longitude), people in county_cells.items():
        county_totals[county] += people
        region, clock = controls[county]["hhs_region"], controls[county]["time_zone"]
        cells[region, clock, latitude, longitude] += people
        region_totals[region] += people
        clock_totals[region, clock] += people
    if county_totals != {key: int(row["census2010_population"]) for key, row in controls.items()}:
        raise ValueError("Post-allocation populations differ from the county controls")

    with output.open("x", newline="") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(("hhs_region", "time_zone", "latitude", "longitude", "allocated_residents",
                         "region_residents"))
        for (region, clock, latitude, longitude), people in sorted(cells.items()):
            writer.writerow((region, clock, f"{latitude / 4:.2f}", f"{longitude / 4:.2f}",
                             people, region_totals[region]))
    for (region, clock), people in sorted(clock_totals.items()):
        rows = sum(key[:2] == (region, clock) for key in cells)
        print(f"HHS Region {region}, {clock}: {rows} positive cells, {people} residents")
    print(f"Matched {len(county_totals)} county controls after allocation")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("tiger_archives", type=Path)
    parser.add_argument("sf1_archives", type=Path)
    parser.add_argument("sf1_sources", type=Path, help="pinned source manifest from PR #69")
    parser.add_argument("--county-controls", type=Path, help="pinned county controls from PR #64")
    parser.add_argument("--cells", type=Path, help="write the verified region–cell–clock counts to a new CSV")
    args = parser.parse_args()
    if (args.county_controls is None) != (args.cells is None):
        parser.error("--county-controls and --cells must be supplied together")
    tiger_sources = source_rows(TIGER_SOURCES)
    sf1_sources = source_rows(args.sf1_sources)
    if tiger_sources.keys() != sf1_sources.keys():
        raise ValueError("TIGER/Line and SF1 source manifests cover different states")
    controls = read_county_controls(args.county_controls) if args.county_controls else None
    if controls is not None and {key[:2] for key in controls} != tiger_sources.keys():
        raise ValueError("The county controls and archive manifests cover different states")

    total = 0
    edge_blocks, edge_residents = 0, 0
    county_cells = Counter()
    for state, tiger_source in tiger_sources.items():
        tiger_name = Path(urlsplit(tiger_source["archive_url"]).path).name
        sf1_source = sf1_sources[state]
        sf1_name = Path(urlsplit(sf1_source["archive_url"]).path).name
        blocks = sf1_blocks(args.sf1_archives / sf1_name, sf1_source)
        actual = set()
        for key, latitude, longitude in tiger_points(args.tiger_archives / tiger_name, tiger_source):
            actual.add(key)
            people = blocks.get(key)
            if controls is None or people is None:
                continue
            county = key[:5].decode("ascii")
            if county not in controls or controls[county]["hhs_region"] != sf1_source["hhs_region"]:
                raise ValueError(f"{tiger_name}: missing or inconsistent control for county {county}")
            lat_index, latitude_edge = cell_index(latitude)
            lon_index, longitude_edge = cell_index(longitude)
            if latitude_edge or longitude_edge:
                edge_blocks += 1
                edge_residents += people
            if people:
                county_cells[county, lat_index, lon_index] += people
        if actual != blocks.keys():
            raise ValueError(
                f"{tiger_name}: {len(blocks.keys() - actual)} missing and "
                f"{len(actual - blocks.keys())} extra GEOIDs"
            )
        total += len(actual)
        print(f"{state}: {len(actual)} matched block GEOIDs")
    print(f"{total} matched block GEOIDs")
    if controls is not None:
        print(f"{edge_blocks} grid edge blocks with {edge_residents} residents")
        write_cell_controls(args.cells, county_cells, controls)


if __name__ == "__main__":
    main()
