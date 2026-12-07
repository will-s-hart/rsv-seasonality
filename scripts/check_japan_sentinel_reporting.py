#!/usr/bin/env python3
"""Replay the Okinawa roster address overlap and two NESID site series."""

import argparse
import csv
from hashlib import sha256
from pathlib import Path
import subprocess
from unicodedata import normalize
from xml.etree import ElementTree
from zipfile import ZipFile

import check_surveillance_sources as audit


SOURCE_MANIFEST = (
    Path(__file__).resolve().parents[1] / "data" / "japan-sentinel-reporting-sources.csv"
)
# PDF page and the left edges of the address and designation cells in points.
OKINAWA_LAYOUT = {
    2013: (12, 221, 354),
    2014: (13, 221, 354),
    2015: (12, 221, 354),
    2016: (12, 223, 358),
    2017: (12, 221, 354),
    2018: (12, 217, 346),
    2019: (11, 216, 358),
}
# December values from Table 1-2 of the Hokkaido surveillance reports.
HOKKAIDO_DECEMBER_SITES = {2017: 139, 2018: 140, 2019: 138}


def verify(path, expected):
    with path.open("rb") as stream:
        digest = sha256()
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    audit.require(digest.hexdigest() == expected, f"{path.name}: SHA-256 mismatch")


def left(word):
    return float(word.attrib["xMin"])


def middle(word):
    return (float(word.attrib["yMin"]) + float(word.attrib["yMax"])) / 2


def roster_addresses(archive, year):
    page, address_left, designation_left = OKINAWA_LAYOUT[year]
    with ZipFile(archive) as source:
        members = source.namelist()
        audit.require(len(members) == 1 and members[0].lower().endswith(".pdf"),
                      f"{archive.name}: expected one PDF")
        pdf = source.read(members[0])
    layout = subprocess.run(
        ["pdftotext", "-f", str(page), "-l", str(page), "-bbox-layout", "-", "-"],
        input=pdf, capture_output=True, check=True,
    )
    words = list(ElementTree.fromstring(layout.stdout).iterfind(".//{*}word"))
    headers = [
        word for word in words
        if word.text == "小児科" and left(word) > 400 and middle(word) < 102
    ]
    audit.require(len(headers) == 1, f"{year}: expected one pediatric column")
    # These layouts place the assignment marks four points inside the header.
    marks = [
        word for word in words
        if word.text == "●" and abs(left(word) - left(headers[0]) - 4) < 0.5
    ]
    addresses = set()
    for mark in marks:
        row = sorted((word for word in words if abs(middle(word) - middle(mark)) < 5.25),
                     key=left)
        address = "".join(
            word.text for word in row if address_left <= left(word) < designation_left
        )
        designation = "".join(
            word.text for word in row if designation_left <= left(word) < left(headers[0])
        )
        audit.require(address and "小児科" in designation, f"{year}: invalid pediatric row")
        addresses.add("".join(normalize("NFKC", address).split()))
    audit.require(len(marks) == len(addresses) == 34,
                  f"{year}: expected 34 unique pediatric addresses")
    return addresses


def replay(source_dir, surveillance_dir):
    with SOURCE_MANIFEST.open(encoding="utf-8", newline="") as stream:
        pins = {row["file"]: row["sha256"] for row in csv.DictReader(stream)}
    for filename, digest in pins.items():
        verify(source_dir / filename, digest)

    surveillance_pins = audit.load_pins()
    rosters = []
    print("Year  Okinawa addresses  Same as prior  Hokkaido site range  Okinawa site range")
    for year in OKINAWA_LAYOUT:
        roster = roster_addresses(source_dir / f"okinawa-{year}-1.zip", year)
        overlap = len(roster & rosters[-1]) if rosters else "-"
        rosters.append(roster)

        name = audit.workbook_name(year, "14-1")
        verify(surveillance_dir / name, surveillance_pins[name])
        weeks, sites = audit.read_nesid_sites(surveillance_dir, year)
        hokkaido, okinawa = (audit.integer_counts(sites[5 + area][3:3 + weeks],
                                                 f"{year} {area} sites", 1)
                             for area in (1, 47))
        print(f"{year}  {len(roster):>17}  {overlap:>13}"
              f"  {min(hokkaido)}–{max(hokkaido):<15}  {min(okinawa)}–{max(okinawa)}")
        if year in HOKKAIDO_DECEMBER_SITES:
            audit.require(hokkaido[-1] == HOKKAIDO_DECEMBER_SITES[year],
                          f"{year}: Hokkaido December site total differs")
            print(f"      Hokkaido final week, matching the December control: {hokkaido[-1]}")
    print("Okinawa addresses in every roster:", len(set.intersection(*rosters)))
    print("2019 W17–19 sites (Hokkaido, Okinawa):", hokkaido[16:19], okinawa[16:19])


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source_dir", type=Path)
    parser.add_argument("surveillance_dir", type=Path)
    args = parser.parse_args()
    replay(args.source_dir, args.surveillance_dir)
