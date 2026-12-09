#!/usr/bin/env python3
"""Compare archived, centered HHS PCR dashboard averages with the legacy export."""

import argparse
import csv
from datetime import date, datetime, timedelta
from decimal import Decimal, InvalidOperation
from hashlib import sha256
import json
from pathlib import Path

from lxml import html

import check_surveillance_sources as surveillance


MANIFEST = Path(__file__).resolve().parents[1] / "data/nrevss-hhs-pcr-trend-captures.csv"
WEEK = timedelta(days=7)
ROUNDED_HEADER = ("Week Ending Date", "Total PCR Tests", "Percent Positive")
DECIMAL_HEADER = ("", "RepWeekDate", "HHSRegID", "Percent Positive", "Total_PCR_Tests")
HALF_DISPLAY_UNIT = {
    "rounded": (Decimal("0.5"), Decimal("0.05")),
    "decimal": (Decimal("0.00000005"), Decimal("0.00000005")),
}


def read_dashboard(path, source):
    body = path.read_bytes()
    surveillance.require(sha256(body).hexdigest() == source["sha256"], f"{path.name}: SHA-256 mismatch")
    document = html.fromstring(body)
    region = source["hhs_region"]
    title = document.xpath("string(//title)")
    surveillance.require(f"HHS Region {region} - " in title and "(3 week average)" in title,
                         f"{path.name}: unexpected dashboard title")
    rows = [tuple(cell.text_content().strip() for cell in row.xpath("./th|./td"))
            for row in document.xpath("//table/tr")]
    rounded = source["display"] == "rounded"
    header = ROUNDED_HEADER if rounded else DECIMAL_HEADER
    surveillance.require(len(rows) == 53 and rows[0] == header, f"{path.name}: unexpected table layout")
    by_date = {}
    for index, row in enumerate(rows[1:], 1):
        if rounded:
            day, tests, positivity = row
        else:
            number, day, observed_region, positivity, tests = row
            surveillance.require(number == str(index) and observed_region == region, f"{path.name}: bad row {index}")
        end = datetime.strptime(day, "%m/%d/%Y" if rounded else "%m/%d/%y").date()
        values = Decimal(tests), Decimal(positivity)
        surveillance.require(end.weekday() == 5 and end not in by_date and values[0] >= 0 and 0 <= values[1] <= 100,
                             f"{path.name}: invalid row {index}")
        by_date[end] = values
    days = list(by_date)
    capture = datetime.strptime(source["capture_utc"], "%Y%m%d%H%M%S").date()
    surveillance.require(all(right - left == WEEK for left, right in zip(days, days[1:])) and days[-1] < capture,
                         f"{path.name}: invalid reporting calendar")
    return by_date


def compare_with_legacy(dashboard, legacy, display):
    out = dict(compared=0, test_count_matches=0, positivity_matches=0, both_match=0)
    test_unit, positivity_unit = HALF_DISPLAY_UNIT[display]
    for day, (tests, positivity) in list(dashboard.items())[1:-1]:
        days = (day - WEEK, day, day + WEEK)
        if not all(key in legacy and legacy[key][1] > 0 for key in days):
            continue
        counts = [legacy[key] for key in days]
        average_tests = sum(tested for _, tested, _ in counts) / Decimal(3)
        average_positivity = sum(100 * Decimal(positive) / tested for positive, tested, _ in counts) / 3
        tests_match = abs(tests - average_tests) <= test_unit
        positivity_matches = abs(positivity - average_positivity) <= positivity_unit
        out["compared"] += 1
        out["test_count_matches"] += tests_match
        out["positivity_matches"] += positivity_matches
        out["both_match"] += tests_match and positivity_matches
    return out


def compare_captures(earlier, later):
    common = sorted(set(list(earlier)[1:-1]) & set(list(later)[1:-1]))
    pairs = [(earlier[day], later[day]) for day in common]
    test_differences = [abs(left[0] - right[0]) for left, right in pairs]
    positivity_differences = [abs(left[1] - right[1]) for left, right in pairs]
    return {
        "comparable_interior_centers": len(common),
        "tests_changed": sum(left[0] != right[0] for left, right in pairs),
        "positivity_changed": sum(left[1] != right[1] for left, right in pairs),
        "either_changed": sum(left != right for left, right in pairs),
        "max_test_difference": str(max(test_differences)) if pairs else None,
        "max_positivity_difference_pp": str(max(positivity_differences)) if pairs else None,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path, help="directory containing nrevss.csv and the dated HTML files")
    args = parser.parse_args()
    try:
        legacy_file = args.directory / surveillance.CDC_EXPORT
        data = legacy_file.read_bytes()
        surveillance.require(sha256(data).hexdigest() == surveillance.load_pins()[surveillance.CDC_EXPORT],
                             "Historical NREVSS SHA-256 mismatch")
        first, last = date(2010, 7, 10), date(2020, 6, 27)
        full_weeks = tuple(first + offset * WEEK for offset in range((last - first) // WEEK + 1))
        legacy, _, _ = surveillance.parse_nrevss(
            csv.DictReader(data.decode().splitlines()), week_ends=full_weeks, require_positive_pcr_tests=False,
        )
        with MANIFEST.open(newline="", encoding="utf-8") as manifest:
            sources = list(csv.DictReader(manifest))
        results, overlap = [], []
        previous = {}
        for source in sources:
            stamp, region = source["capture_utc"], int(source["hhs_region"])
            capture = read_dashboard(args.directory / f"{stamp}.html", source)
            reference = compare_with_legacy(capture, legacy["PCR", region], source["display"])
            results.append({"region": region, "capture_utc": stamp, "display": source["display"],
                            "first_center": str(min(capture)), "last_center": str(max(capture)),
                            "centers": len(capture), **reference})
            same_display = region, source["display"]
            if same_display in previous:
                prior_stamp, prior = previous[same_display]
                surveillance.require(prior_stamp < stamp, "Manifest captures must be in chronological order")
                overlap.append({"region": region, "earlier_utc": prior_stamp, "later_utc": stamp,
                                **compare_captures(prior, capture)})
            previous[same_display] = stamp, capture
    except (OSError, ValueError, KeyError, InvalidOperation, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps({"captures": results, "same_display_overlaps": overlap}, indent=2))


if __name__ == "__main__":
    main()
