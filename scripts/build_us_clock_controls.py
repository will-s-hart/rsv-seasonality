#!/usr/bin/env python3
"""Build county resident controls for the HHS Regions 1 and 5 weather weights."""

import argparse
from collections import Counter
import csv
from hashlib import sha256
from io import BytesIO, TextIOWrapper
from pathlib import Path
import sys
from zipfile import ZipFile


GAZETTEER_SHA256 = "592fd19e5027658a4af44be22396561907032ec56b6fbd7ea2dc65ea9ddf4118"
POPULATION_CONTROL_SHA256 = "654032fbb805bc9a7c124ba04ad47e170f5d9dc9d4974a73edfc20598fde77d8"
REGION_BY_STATE = dict.fromkeys(("09", "23", "25", "33", "44", "50"), 1) | dict.fromkeys(
    ("17", "18", "26", "27", "39", "55"), 5,
)
CENTRAL_STATES = {"17", "27", "55"}
CENTRAL_MIXED_STATE_COUNTIES = {
    "18051", "18073", "18089", "18091", "18111", "18123", "18127", "18129", "18147", "18149",
    "18163", "18173", "26043", "26053", "26071", "26109",
}


def verified_bytes(path, expected):
    data = path.read_bytes()
    if sha256(data).hexdigest() != expected:
        raise ValueError(f"{path.name}: SHA-256 mismatch")
    return data


def build_controls(gazetteer, control):
    gazetteer_data = verified_bytes(gazetteer, GAZETTEER_SHA256)
    census_counts = verified_bytes(control, POPULATION_CONTROL_SHA256)
    state_counts = {}
    county_counts = {}
    for row in csv.DictReader(census_counts.decode("latin-1").splitlines()):
        state = row["STATE"]
        if state in REGION_BY_STATE:
            if row["SUMLEV"] == "040":
                state_counts[state] = int(row["CENSUS2010POP"])
            elif row["SUMLEV"] == "050":
                county_counts[state + row["COUNTY"]] = int(row["CENSUS2010POP"])

    source_counties = {}
    with ZipFile(BytesIO(gazetteer_data)) as archive:
        with TextIOWrapper(archive.open("Gaz_counties_national.txt"), encoding="latin-1", newline="") as stream:
            for row in csv.DictReader(stream, delimiter="\t"):
                geoid = row["GEOID"]
                if geoid[:2] in REGION_BY_STATE:
                    if geoid in source_counties:
                        raise ValueError(f"Duplicate county GEOID {geoid}")
                    source_counties[geoid] = (row["NAME"], int(row["POP10"]))

    if {geoid: population for geoid, (_, population) in source_counties.items()} != county_counts:
        raise ValueError("Gazetteer counties or 2010 counts differ from Census population controls")
    if not CENTRAL_MIXED_STATE_COUNTIES <= source_counties.keys():
        raise ValueError("The Gazetteer lacks a county from the time-zone crosswalk")

    totals = Counter()
    rows = []
    for geoid, (name, population) in sorted(source_counties.items()):
        state = geoid[:2]
        totals[state] += population
        central = state in CENTRAL_STATES or geoid in CENTRAL_MIXED_STATE_COUNTIES
        zone = "America/Chicago" if central else "America/New_York"
        rows.append((REGION_BY_STATE[state], geoid, name, zone, population))
    if totals != state_counts or set(totals) != REGION_BY_STATE.keys():
        raise ValueError("County totals do not reconcile with all selected state controls")
    return rows


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("gazetteer", type=Path, help="Census 2010 national county Gazetteer ZIP")
    parser.add_argument("control", type=Path, help="Vintage 2019 county population control CSV")
    args = parser.parse_args()
    try:
        rows = build_controls(args.gazetteer, args.control)
    except (OSError, ValueError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(("hhs_region", "county_geoid", "county_name", "time_zone", "census2010_population"))
    writer.writerows(rows)


if __name__ == "__main__":
    main()
