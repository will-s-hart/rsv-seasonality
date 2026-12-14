#!/usr/bin/env python3
"""Verify minimum native-week test revisions between archived CDC dashboard editions."""

import argparse
from collections import Counter
from dataclasses import dataclass
from datetime import date
from itertools import product
import json
from pathlib import Path

from check_nrevss_hhs_pcr_weekly_bounds import count_bounds, interior_test_sums
from reconstruct_nrevss_pcr_dashboard_weeks import read_legacy, replay as reconstruct_tables


@dataclass
class WeeklyCounts:
    minimum: dict[date, int]
    offset_sum: int
    max_offset: tuple[int, int, int]

    def interval(self, day):
        start = self.minimum[day]
        return [start, start + self.max_offset[phase(day)]]


def phase(day):
    return (day.toordinal() // 7) % 3


def chart_counts(labels, two_week_end):
    days = sorted(labels)
    test_labels = [labels[day][0] for day in days]
    bounds = count_bounds(interior_test_sums(test_labels))
    minimum = {day: low for day, (low, _) in zip(days, bounds, strict=True)}
    offset_sum = bounds[0][1] - bounds[0][0]
    if not two_week_end:
        return WeeklyCounts(minimum, offset_sum, (offset_sum,) * 3)

    # The final two weeks share two phases. Their sum fixes the third offset.
    last_sum = 2 * test_labels[-1]
    if last_sum != int(last_sum):
        raise ValueError("the right-edge label is incompatible with a two-week test mean")
    omitted = 3 - phase(days[-2]) - phase(days[-1])
    fixed = offset_sum - int(last_sum) + minimum[days[-2]] + minimum[days[-1]]
    if not 0 <= fixed <= offset_sum:
        raise ValueError("the right-edge test sum is incompatible with the interior sums")
    minimum = {day: count + (fixed if phase(day) == omitted else 0)
               for day, count in minimum.items()}
    offset_sum -= fixed
    max_offset = tuple(0 if i == omitted else offset_sum for i in range(3))
    return WeeklyCounts(minimum, offset_sum, max_offset)


def match_possible(earlier, later, differences):
    """Check whether the specified later-minus-earlier offsets can coexist."""
    match_low = match_high = change = earlier_free = later_free = 0
    for earlier_cap, later_cap, difference in zip(earlier.max_offset, later.max_offset, differences):
        if difference is None:
            earlier_free += earlier_cap
            later_free += later_cap
            continue
        low = max(0, -difference)
        high = min(earlier_cap, later_cap - difference)
        if low > high:
            return False
        match_low += low
        match_high += high
        change += difference

    # The subtotal of earlier offsets in constrained phases must satisfy both
    # budgets. Each unconstrained subtotal can take every integer up to its cap.
    return max(match_low, earlier.offset_sum - earlier_free, later.offset_sum - change - later_free) <= min(
        match_high, earlier.offset_sum, later.offset_sum - change
    )


def compare(earlier, later):
    days = sorted(earlier.minimum.keys() & later.minimum.keys())
    if not days:
        raise ValueError("the two editions have no shared weeks")
    matches = [Counter() for _ in range(3)]
    required = [None] * 3
    first_forced = None
    for day in days:
        index = phase(day)
        difference = earlier.minimum[day] - later.minimum[day]
        matches[index][difference] += 1
        if first_forced is None:
            if required[index] not in (None, difference):
                first_forced = day
            else:
                required[index] = difference
                if not match_possible(earlier, later, required):
                    first_forced = day

    # Any solution matches weeks associated with at most one offset difference
    # per phase. Try each such difference, or leave that phase unconstrained.
    most_matches = max(
        sum(counts[difference] for counts, difference in zip(matches, choices))
        for choices in product(*[(None, *counts) for counts in matches])
        if match_possible(earlier, later, choices)
    )
    return {
        "first_common_week": days[0].isoformat(),
        "last_common_week": days[-1].isoformat(),
        "common_weeks": len(days),
        "minimum_different_weeks": len(days) - most_matches,
        "latest_guaranteed_date_of_first_difference": first_forced.isoformat() if first_forced else None,
        "earlier_tests_at_last_common_week": earlier.interval(days[-1]),
        "later_tests_at_last_common_week": later.interval(days[-1]),
    }


def fixed_counts(tests):
    return WeeklyCounts(tests, 0, (0, 0, 0))


def audit(graph_directory, table_directory, cdc_csv):
    from check_nrevss_hhs_pcr_graph_labels import graph_sources, read_graph

    sources = graph_sources()
    legacy = read_legacy(cdc_csv)
    tables = reconstruct_tables(table_directory, cdc_csv)["captures"]
    controls = [row for row in tables if all(row["last_display_matches_two_week_mean"].values())]
    if len(controls) != len(tables):
        raise ValueError("the precise tables do not all support the two-week endpoint sensitivity")

    results = []
    for region in (1, 5):
        earlier, later = [next(source for source in sources if int(source["hhs_region"]) == region
                               and source["capture_utc"].startswith(edition))
                          for edition in ("20191214", "20200311")]
        december_labels = read_graph(graph_directory, earlier)
        march_labels = read_graph(graph_directory, later)
        august = next(row for row in tables if row["hhs_region"] == region
                      and row["capture_utc"].startswith("20200806"))
        august_counts = fixed_counts({date.fromisoformat(row["week_ending"]): row["tests"]
                                     for row in august["weekly_pairs"]})
        final_counts = fixed_counts({day: legacy["PCR", region][day][1] for day in december_labels})

        comparisons = {}
        for label, two_week_end in (("interior_only", False), ("two_week_right_edge", True)):
            december = chart_counts(december_labels, two_week_end)
            march = chart_counts(march_labels, two_week_end)
            comparisons[label] = {
                "march_dashboard": compare(december, march),
                "august_dashboard": compare(december, august_counts),
                "public_use_export": compare(december, final_counts),
            }
        results.append({"hhs_region": region, "december_capture_utc": earlier["capture_utc"],
                        "march_capture_utc": later["capture_utc"],
                        "august_capture_utc": august["capture_utc"], "comparisons": comparisons})
    return {"two_week_endpoint_controls": len(controls), "regions": results}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("graphs", type=Path, help="four pinned SVGs and archived origin header receipts")
    parser.add_argument("tables", type=Path, help="nine pinned precise HTML tables")
    parser.add_argument("cdc_csv", type=Path, help="pinned historical NREVSS public-use CSV")
    args = parser.parse_args()
    try:
        result = audit(args.graphs, args.tables, args.cdc_csv)
    except (OSError, ValueError, KeyError, StopIteration) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(result, indent=2))


if __name__ == "__main__":
    main()
