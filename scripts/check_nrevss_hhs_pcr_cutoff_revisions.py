#!/usr/bin/env python3
"""Compare rendered NREVSS PCR test averages across the two internal cutoffs."""

import argparse
import csv
from datetime import date, datetime, timedelta
from fractions import Fraction
from hashlib import sha256
from io import BytesIO
from itertools import groupby
from pathlib import Path
import sys

from PIL import Image


DATA = Path(__file__).resolve().parents[1] / "data"
MANIFESTS = ("nrevss-hhs-pcr-cutoff-chart-captures.csv", "nrevss-hhs-pcr-december-2017-graphics.csv")
# First Saturday, number of bars, and the plotted axis in pixel rows.
AXES = {
    "2016-12": (date(2015, 12, 19), 52, 38, 461, {"1": 900, "5": 6000}),
    "2017-01": (date(2016, 1, 23), 52, 38, 461, {"1": 900, "5": 6000}),
    "2017-12": (date(2016, 12, 10), 52, 28, 365, {"1": 1200, "5": 8000}),
    "2018-06": (date(2017, 6, 24), 51, 28, 365, {"1": 2500, "5": 10000}),
}
COMPARISONS = (("2016-12", "2017-01"), ("2017-12", "2018-06"))
GOLD = (255, 204, 0)


def chart_bars(image_bytes, month, region):
    first, count, top, bottom, maxima = AXES[month]
    tests_per_pixel = Fraction(maxima[region], bottom - top)
    with Image.open(BytesIO(image_bytes)) as source:
        image = source.convert("RGB")
    pixels = image.load()
    gold_top = {}
    for column in range(image.width):
        for row in range(top, bottom):
            if pixels[column, row] == GOLD:
                gold_top[column] = row
                break
    tops = [
        min(gold_top[column] for _, column in run)
        for _, run in groupby(enumerate(gold_top), key=lambda item: item[1] - item[0])
    ]
    if len(tops) != count:
        raise ValueError(f"{month} Region {region}: expected {count} bars, found {len(tops)}")
    tests = {
        first + timedelta(weeks=index): (bottom - top_row + 1) * tests_per_pixel
        for index, top_row in enumerate(tops)
    }
    return tests, tests_per_pixel


def charts(directory):
    series = {}
    for manifest in MANIFESTS:
        with (DATA / manifest).open(newline="", encoding="utf-8") as source:
            for capture in csv.DictReader(source):
                stamp, region = capture["capture_utc"], capture["hhs_region"]
                month = stamp[:7]
                if capture["kind"] != "graphic_png" or month not in AXES:
                    continue
                name = datetime.fromisoformat(stamp.replace("Z", "+00:00")).strftime("%Y%m%d%H%M%S")
                path = directory / f"{name}.png"
                data = path.read_bytes()
                if sha256(data).hexdigest() != capture["sha256"]:
                    raise ValueError(f"{path.name}: archive SHA-256 mismatch")
                key = (month, region)
                if key in series:
                    raise ValueError(f"{path.name}: duplicate chart for {month} Region {region}")
                series[key] = chart_bars(data, month, region)
    return series


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path, help="downloaded graphics named YYYYMMDDhhmmss.png (UTC)")
    args = parser.parse_args()
    try:
        series = charts(args.directory)
    except (OSError, KeyError, ValueError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")

    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(("region", "earlier_chart_month", "later_chart_month", "center", "interior_in_both",
                     "earlier_rendered_tests", "later_rendered_tests", "combined_tolerance_tests",
                     "change_exceeds_tolerance"))
    for earlier, later in COMPARISONS:
        for region in ("1", "5"):
            old, old_step = series[earlier, region]
            new, new_step = series[later, region]
            tolerance = 2 * (old_step + new_step)
            endpoints = {min(old), max(old), min(new), max(new)}
            for center in sorted(old.keys() & new.keys()):
                writer.writerow((region, earlier, later, center, int(center not in endpoints),
                                 f"{float(old[center]):.6f}", f"{float(new[center]):.6f}",
                                 f"{float(tolerance):.6f}", int(abs(new[center] - old[center]) > tolerance)))


if __name__ == "__main__":
    main()
