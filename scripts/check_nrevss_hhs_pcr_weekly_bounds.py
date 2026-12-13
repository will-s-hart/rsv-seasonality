#!/usr/bin/env python3
"""Bound weekly test counts conditional on archived centered-three-week averages."""

import argparse
import csv
from datetime import timedelta
from decimal import Decimal, InvalidOperation
import json
from pathlib import Path

from check_surveillance_sources import CDC_EXPORT, load_pins
from summarize_nrevss_assays import load_pinned_groups


WEEK = timedelta(days=7)
HALF_DISPLAY_UNIT = Decimal("0.05")


def interior_test_sums(labels):
    totals = []
    for display in labels[1:-1]:
        total = round(3 * display)
        if abs(display - Decimal(total) / 3) > HALF_DISPLAY_UNIT:
            raise ValueError(f"{display}: interior label cannot be the rounded mean of three integer counts")
        totals.append(total)
    return totals


def count_bounds(sums):
    if not sums:
        raise ValueError("the centered window needs at least one interior sum")
    offsets = [0, 0, 0]
    # Adjacent windows differ only by the counts that enter and leave.
    for previous, current in zip(sums, sums[1:]):
        offsets.append(offsets[-3] + current - previous)
    minimum_seeds = [-min(offsets[phase::3]) for phase in range(3)]
    slack = sums[0] - sum(minimum_seeds)
    if slack < 0:
        raise ValueError("no nonnegative weekly counts can reproduce all interior sums")
    lower = [minimum_seeds[index % 3] + offset for index, offset in enumerate(offsets)]
    # Every unit of slack can be assigned to any one of the three phases.
    return [(minimum, minimum + slack) for minimum in lower]


def capture_bounds(source, values, final):
    days = sorted(values)
    totals = interior_test_sums([values[day][0] for day in days])
    bounds = count_bounds(totals)
    final_counts = [final[day][1] for day in days]
    rows = [
        {"week_end": day.isoformat(), "minimum": low, "maximum": high, "final_export": tests}
        for day, (low, high), tests in zip(days, bounds, final_counts, strict=True)
    ]
    centers = [
        {"center_week_end": day.isoformat(), "archived_sum": total, "final_export_sum": sum(final_counts[i:i + 3])}
        for i, (day, total) in enumerate(zip(days[1:-1], totals, strict=True))
    ]
    return {
        "region": int(source["hhs_region"]),
        "capture_utc": source["capture_utc"],
        "graph_sha256": source["sha256"],
        "interval_width": bounds[0][1] - bounds[0][0],
        "weekly_bounds": rows,
        "interior_centers": centers,
        "incompatible_final_centers": sum(row["archived_sum"] != row["final_export_sum"] for row in centers),
        "final_weeks_outside_individual_bounds": [
            row for row in rows if not row["minimum"] <= row["final_export"] <= row["maximum"]
        ],
    }


def changes_between_captures(earlier, later):
    def changes(capture):
        rows = capture["weekly_bounds"]
        return {
            (first["week_end"], last["week_end"]): last["minimum"] - first["minimum"]
            for first, last in zip(rows, rows[3:])
        }

    left, right = changes(earlier), changes(later)
    shared = sorted(left.keys() & right.keys())
    different = [
        {"first_week_end": start, "last_week_end": end, "earlier_change": left[start, end],
         "later_change": right[start, end]}
        for start, end in shared if left[start, end] != right[start, end]
    ]
    return {
        "region": earlier["region"],
        "earlier_utc": earlier["capture_utc"],
        "later_utc": later["capture_utc"],
        "common_three_week_changes": len(shared),
        "different_three_week_changes": different,
    }


def replay(archive, cdc):
    from check_nrevss_hhs_pcr_graph_labels import graph_sources, read_graph

    sources = sorted(graph_sources(), key=lambda source: (source["hhs_region"], source["capture_utc"]))
    displays = [read_graph(archive, source) for source in sources]
    first, last = min(map(min, displays)), max(map(max, displays))
    calendar = [first + index * WEEK for index in range((last - first) // WEEK + 1)]
    groups, _ = load_pinned_groups(cdc, week_ends=calendar)
    captures = [
        capture_bounds(source, display, groups["PCR", int(source["hhs_region"])])
        for source, display in zip(sources, displays, strict=True)
    ]
    return {
        "conditional_on": "one nonnegative integer weekly test series per graph and a centered three-week mean",
        "final_export_sha256": load_pins()[CDC_EXPORT],
        "captures": captures,
        "adjacent_capture_comparisons": [
            changes_between_captures(earlier, later) for earlier, later in zip(captures, captures[1:])
            if earlier["region"] == later["region"]
        ],
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path, help="directory with pinned SVGs and archived response headers")
    parser.add_argument("cdc_csv", type=Path, help="pinned historical NREVSS export")
    args = parser.parse_args()
    try:
        receipt = replay(args.archive, args.cdc_csv)
    except (OSError, ValueError, KeyError, InvalidOperation, StopIteration, SyntaxError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(receipt, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
