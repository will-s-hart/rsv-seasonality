#!/usr/bin/env python3
"""Check contributor weeks at the edges of the precise historical PCR tables."""

import argparse
import csv
from datetime import date
from fractions import Fraction
from hashlib import sha256
import json
from math import ceil, floor
from pathlib import Path

import check_nrevss_hhs_trend_vintages as dashboard
from check_surveillance_sources import require


RECONSTRUCTION_SHA256 = "8bbfbb458aeff83abb410ba52206dca73333414b9e0cf925d04c28af82b73916"
HALF_UNIT = Fraction(dashboard.HALF_DISPLAY_UNIT["decimal"][0])


def two_week_matches(display, pairs):
    printed_tests, printed_positivity = map(Fraction, display)
    tests = Fraction(sum(tested for tested, _ in pairs), 2)
    positivity = 50 * sum(Fraction(positive, tested) for tested, positive in pairs)
    return abs(tests - printed_tests) <= HALF_UNIT, abs(positivity - printed_positivity) <= HALF_UNIT


def missing_week(display, pairs):
    """Give the possible third-week counts implied by a rounded three-week mean."""
    tests, positivity = map(Fraction, display)
    known_tests = sum(tested for tested, _ in pairs)
    implied_tests = 3 * tests - known_tests
    tested = round(implied_tests)
    if tested <= 0 or abs(tested - implied_tests) > 3 * HALF_UNIT:
        return None
    known_rates = sum(Fraction(positive, count) for count, positive in pairs)
    center = tested * (3 * positivity / 100 - known_rates)
    tolerance = tested * 3 * HALF_UNIT / 100
    lower = max(0, ceil(center - tolerance))
    upper = min(tested, floor(center + tolerance))
    return {"tests": tested, "detection_candidates": list(range(lower, upper + 1))}


def compare_earlier_and_later(summaries, weeks):
    earlier_predecessors, later_endpoints = [], []
    for current in summaries:
        region, stamp = current["hhs_region"], current["capture_utc"]
        predecessor = date.fromisoformat(current["predecessor_date"])
        endpoint = date.fromisoformat(current["last_display"])
        next_week = endpoint + dashboard.WEEK
        previous_week = endpoint - dashboard.WEEK
        current_weeks = weeks[stamp]
        for other in summaries:
            other_stamp = other["capture_utc"]
            if other["hhs_region"] != region or other_stamp == stamp:
                continue
            other_weeks = weeks[other_stamp]
            if other_stamp < stamp and predecessor in other_weeks:
                tests, detections = other_weeks[predecessor]
                earlier_predecessors.append({
                    "capture_utc": stamp, "earlier_utc": other_stamp, "week_ending": str(predecessor),
                    "tests": tests, "detections": detections,
                    "matches_predecessor": current["three_week_predecessor"] == {
                        "tests": tests, "detection_candidates": [detections],
                    },
                })
            if other_stamp > stamp and all(day in other_weeks for day in (previous_week, endpoint, next_week)):
                later_endpoints.append({
                    "capture_utc": stamp, "later_utc": other_stamp, "week_ending": str(endpoint),
                    "earlier_weekly_pair": current_weeks[endpoint], "later_weekly_pair": other_weeks[endpoint],
                    "earlier_two_contributors": [current_weeks[previous_week], current_weeks[endpoint]],
                    "later_three_contributors": [other_weeks[previous_week], other_weeks[endpoint],
                                                 other_weeks[next_week]],
                })
    return earlier_predecessors, later_endpoints


def audit(capture_dir, reconstruction_path):
    body = reconstruction_path.read_bytes()
    require(sha256(body).hexdigest() == RECONSTRUCTION_SHA256, "Reconstruction receipt SHA-256 mismatch")
    reconstructed = {row["capture_utc"]: row for row in json.loads(body)["captures"]}
    with dashboard.MANIFEST.open(newline="", encoding="utf-8") as manifest:
        sources = [source for source in csv.DictReader(manifest) if source["display"] == "decimal"]
    require(set(reconstructed) == {source["capture_utc"] for source in sources},
            "Reconstruction receipt covers different captures")

    summaries, weeks = [], {}
    for source in sources:
        stamp = source["capture_utc"]
        region = int(source["hhs_region"])
        display = dashboard.read_dashboard(capture_dir / f"{stamp}.html", source)
        receipt = reconstructed[stamp]
        pairs = {date.fromisoformat(row["week_ending"]): (row["tests"], row["detections"])
                 for row in receipt["weekly_pairs"]}
        require(region == receipt["hhs_region"] and list(display) == list(pairs),
                f"{stamp}: reconstruction keys differ from the archived table")
        weeks[stamp] = pairs
        first, *_, last = display
        first_pairs = list(pairs.values())[:2]
        last_pairs = list(pairs.values())[-2:]
        predecessor = missing_week(display[first], first_pairs)
        summaries.append({
            "capture_utc": stamp, "hhs_region": region,
            "first_display": str(first), "last_display": str(last),
            "first_two_week_match_tests_and_positivity": two_week_matches(display[first], first_pairs),
            "last_two_week_match_tests_and_positivity": two_week_matches(display[last], last_pairs),
            "predecessor_date": str(first - dashboard.WEEK), "three_week_predecessor": predecessor,
            "successor_date": str(last + dashboard.WEEK),
            "three_week_successor": missing_week(display[last], last_pairs),
        })
    predecessors, endpoints = compare_earlier_and_later(summaries, weeks)
    return {"reconstruction_sha256": RECONSTRUCTION_SHA256, "captures": summaries,
            "earlier_predecessor_checks": predecessors, "later_endpoint_checks": endpoints}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("capture_dir", type=Path, help="directory of dated, archived CDC tables")
    parser.add_argument("reconstruction_receipt", type=Path, help="the pinned precise-table reconstruction JSON")
    args = parser.parse_args()
    try:
        result = audit(args.capture_dir, args.reconstruction_receipt)
    except (OSError, ValueError, KeyError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(result, indent=2))


if __name__ == "__main__":
    main()
