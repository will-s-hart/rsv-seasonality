#!/usr/bin/env python3
"""Recover integer native weeks compatible with precise archived PCR tables."""

import argparse
import csv
from datetime import date, timedelta
from decimal import Decimal, InvalidOperation
from hashlib import sha256
from itertools import product
import json
from math import gcd
from pathlib import Path

from check_surveillance_sources import CDC_EXPORT, load_pins, parse_nrevss, require


# Percentages print seven decimal places. In probability units one half of the last
# place is 1 / PROBABILITY_SCALE. The sum of three probabilities permits three units.
PROBABILITY_SCALE = 2 * 10**9
SUM_TOLERANCE = 3
HALF_DISPLAY_UNIT = Decimal("0.00000005")


def ceil_div(numerator, denominator):
    return -(-numerator // denominator)


def three_week_offsets(sums):
    """Subtract successive windows to express each week relative to its residue's first week."""
    offsets = [0, 0, 0]
    for previous, following in zip(sums, sums[1:]):
        offsets.append(offsets[-3] + following - previous)
    return offsets


def possible_rate_differences(tests, rate_offsets):
    """A difference between two fractions with known denominators lies on an integer grid."""
    for first, second, old_rate, new_rate in zip(tests, tests[1:], rate_offsets, rate_offsets[1:]):
        denominator = first * second
        difference = new_rate - old_rate
        tolerance = 2 * SUM_TOLERANCE
        lower = ceil_div(denominator * (difference - tolerance), PROBABILITY_SCALE)
        upper = denominator * (difference + tolerance) // PROBABILITY_SCALE
        divisor = gcd(first, second)
        if ceil_div(lower, divisor) > upper // divisor:
            return False
    return True


def possible_detections(tests, rate_offsets):
    """Enumerate the first numerator and check the admissible integer at each later week."""
    first = tests[0]
    denominator = first * PROBABILITY_SCALE
    for first_positive in range(first + 1):
        detections = [first_positive]
        for step, (tested, rate) in enumerate(zip(tests[1:], rate_offsets[1:]), 1):
            tolerance = 2 * SUM_TOLERANCE * step
            center = PROBABILITY_SCALE * first_positive + first * rate
            lower = max(0, ceil_div(tested * (center - first * tolerance), denominator))
            upper = min(tested, tested * (center + first * tolerance) // denominator)
            require(lower >= upper, "Rate precision is insufficient to identify a later numerator")
            if lower > upper:
                break
            detections.append(lower)
        else:
            yield tuple(detections)


def fits_rate_sum(tests, detections, center):
    n0, n1, n2 = tests
    y0, y1, y2 = detections
    denominator = n0 * n1 * n2
    numerator = y0 * n1 * n2 + y1 * n0 * n2 + y2 * n0 * n1
    return abs(PROBABILITY_SCALE * numerator - center * denominator) <= SUM_TOLERANCE * denominator


def reconstruct(rows):
    """Find all solutions using positive test counts and unweighted native-week positivity."""
    require(len(rows) >= 5, "At least five displayed weeks are required")
    interior = rows[1:-1]
    test_sums = [round(3 * tests) for tests, _ in interior]
    scaled_rates = [3 * positivity * PROBABILITY_SCALE / 100 for _, positivity in interior]
    require(all(tested >= 3 and abs(tested - 3 * tests) <= 3 * HALF_DISPLAY_UNIT
                for (tests, _), tested in zip(interior, test_sums)),
            "An interior test label is incompatible with three positive integer counts")
    require(all(rate == int(rate) for rate in scaled_rates),
            "Unexpected precision in an interior percentage label")
    rate_sums = list(map(int, scaled_rates))

    test_offsets = three_week_offsets(test_sums)
    rate_offsets = three_week_offsets(rate_sums)
    minimum_tests = [1 - min(test_offsets[index::3]) for index in range(3)]
    slack = test_sums[0] - sum(minimum_tests)

    candidates = []
    for index, minimum in enumerate(minimum_tests):
        residue_rates = rate_offsets[index::3]
        residue_candidates = []
        for first in range(minimum, minimum + slack + 1):
            tests = tuple(first + offset for offset in test_offsets[index::3])
            if possible_rate_differences(tests, residue_rates):
                residue_candidates.extend((tests, detections)
                                          for detections in possible_detections(tests, residue_rates))
        candidates.append(residue_candidates)

    solutions = []
    for residues in product(*candidates):
        if sum(tests[0] for tests, _ in residues) != test_sums[0]:
            continue
        tests = tuple(residues[index % 3][0][index // 3] for index in range(len(rows)))
        detections = tuple(residues[index % 3][1][index // 3] for index in range(len(rows)))
        if all(fits_rate_sum(tests[i:i + 3], detections[i:i + 3], rate)
               for i, rate in enumerate(rate_sums)):
            solutions.append(tuple(zip(tests, detections)))

    # This alternative would print 100 * total detections / total tests.
    pooled_matches = sum(abs(100 * round(positivity * tested / 100) - positivity * tested)
                         <= HALF_DISPLAY_UNIT * tested
                         for (_, positivity), tested in zip(interior, test_sums))
    return solutions, pooled_matches


def two_week_end_matches(rows, solution):
    """Check the last printed row against a two-week mean without using it in the inversion."""
    tested, positivity = rows[-1]
    (n0, y0), (n1, y1) = solution[-2:]
    model_rates = (Decimal(y0) / n0 + Decimal(y1) / n1) * 50
    return {
        "tests_match": abs(Decimal(n0 + n1) / 2 - tested) <= HALF_DISPLAY_UNIT,
        "percent_positive_matches": abs(model_rates - positivity) <= HALF_DISPLAY_UNIT,
    }


def read_legacy(path):
    data = path.read_bytes()
    require(sha256(data).hexdigest() == load_pins()[CDC_EXPORT],
            "Historical NREVSS SHA-256 mismatch")
    first, last = date(2010, 7, 10), date(2020, 6, 27)
    week = timedelta(days=7)
    weeks = tuple(first + offset * week for offset in range((last - first) // week + 1))
    legacy, _, _ = parse_nrevss(csv.DictReader(data.decode().splitlines()), week_ends=weeks,
                               require_positive_pcr_tests=False)
    return legacy


def replay(directory, legacy_path):
    import check_nrevss_hhs_trend_vintages as dashboard

    legacy = read_legacy(legacy_path)
    with dashboard.MANIFEST.open(newline="", encoding="utf-8") as manifest:
        sources = [source for source in csv.DictReader(manifest) if source["display"] == "decimal"]

    captures = []
    for source in sources:
        stamp, region = source["capture_utc"], int(source["hhs_region"])
        capture = dashboard.read_dashboard(directory / f"{stamp}.html", source)
        rows = list(capture.values())
        solutions, pooled_matches = reconstruct(rows)
        require(len(solutions) == 1, f"{stamp}: expected one solution, found {len(solutions)}")
        solution = solutions[0]
        raw = legacy["PCR", region]
        inferred = []
        for day, (tested, positive) in zip(capture, solution):
            final = raw.get(day)
            inferred.append({
                "week_ending": str(day), "tests": tested, "detections": positive,
                "final_tests": final[1] if final is not None else None,
                "final_detections": final[0] if final is not None else None,
            })
        captures.append({
            "capture_utc": stamp, "hhs_region": region, "interior_labels": len(rows) - 2,
            "pooled_positivity_compatible_interior_labels": pooled_matches,
            "last_display_matches_two_week_mean": two_week_end_matches(rows, solution),
            "weekly_pairs": inferred,
        })
    return {"captures": captures}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path, help="directory containing the dated HTML tables")
    parser.add_argument("legacy_csv", type=Path, help="pinned historical NREVSS data export")
    args = parser.parse_args()
    try:
        from lxml import etree
    except ImportError as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    try:
        result = replay(args.directory, args.legacy_csv)
    except (OSError, ValueError, KeyError, InvalidOperation, etree.LxmlError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(result, indent=2))


if __name__ == "__main__":
    main()
