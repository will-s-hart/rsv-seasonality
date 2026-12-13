#!/usr/bin/env python3
"""Bound native-week test-count differences underlying the December 2019 CDC charts."""

import argparse
from collections import Counter
from datetime import date
import json
from pathlib import Path

from check_nrevss_hhs_pcr_weekly_bounds import count_bounds, interior_test_sums
from reconstruct_nrevss_pcr_dashboard_weeks import read_legacy, replay as reconstruct_tables


DECEMBER_EDITION = "20191214"
AUGUST_EDITION = "20200806"


def compare_weekly_tests(days, bounds, comparison):
    """Find the fewest differences across joint integer solutions of the chart sums."""
    slack = bounds[0][1] - bounds[0][0]
    shared = [(i, day, low, high, comparison[day])
              for i, (day, (low, high)) in enumerate(zip(days, bounds, strict=True))
              if day in comparison]
    if not shared:
        raise ValueError("the two releases have no shared weeks")

    # Every raw series is the per-week minima plus one offset for each phase.
    # An offset matches a comparison week if it equals comparison minus minimum.
    targets = [Counter() for _ in range(3)]
    phase_minima, phase_maxima = [0] * 3, [slack] * 3
    outside = []
    for i, day, low, high, observed in shared:
        target = observed - low
        phase = i % 3
        phase_minima[phase] = max(phase_minima[phase], target)
        phase_maxima[phase] = min(phase_maxima[phase], target)
        if 0 <= target <= slack:
            targets[phase][target] += 1
        else:
            outside.append({"week_ending": day.isoformat(), "minimum": low,
                            "maximum": high, "comparison": observed})

    # An optimum matching at least two phases has two offsets in the targets.
    # At most one matching phase can be represented with a zero in another phase.
    admissible = [set(matches) | {0} for matches in targets]
    max_matches = 0
    witness = (0, 0, slack)
    for first, second in ((0, 1), (0, 2), (1, 2)):
        for left in admissible[first]:
            for right in admissible[second]:
                remainder = slack - left - right
                if remainder < 0:
                    continue
                offsets = [0] * 3
                offsets[first], offsets[second], offsets[3 - first - second] = left, right, remainder
                matches = sum(counts[offset] for counts, offset in zip(targets, offsets))
                candidate = tuple(offsets)
                if matches > max_matches or (matches == max_matches and candidate < witness):
                    max_matches, witness = matches, candidate

    return {
        "first_common_week": shared[0][1].isoformat(),
        "last_common_week": shared[-1][1].isoformat(),
        "common_weeks": len(shared),
        "minimum_different_weeks": len(shared) - max_matches,
        "one_minimum_witness_offsets": witness,
        "individually_incompatible_weeks": outside,
        "chart_can_be_at_most_comparison_on_all_weeks": (
            min(phase_maxima) >= 0 and sum(phase_maxima) >= slack
        ),
        "chart_can_be_at_least_comparison_on_all_weeks": sum(phase_minima) <= slack,
    }


def audit(graphs, tables, cdc_csv):
    from check_nrevss_hhs_pcr_graph_labels import graph_sources, read_graph

    legacy = read_legacy(cdc_csv)
    reconstructed = reconstruct_tables(tables, cdc_csv)
    august = {c["hhs_region"]: c for c in reconstructed["captures"]
              if c["capture_utc"].startswith(AUGUST_EDITION)}
    comparison = []
    for graph in graph_sources():
        if not graph["capture_utc"].startswith(DECEMBER_EDITION):
            continue
        region = int(graph["hhs_region"])
        labels = read_graph(graphs, graph)
        days = sorted(labels)
        bounds = count_bounds(interior_test_sums([labels[day][0] for day in days]))
        final = {day: legacy["PCR", region][day][1] for day in days}
        later = {date.fromisoformat(row["week_ending"]): row["tests"]
                 for row in august[region]["weekly_pairs"]}
        comparison.append({
            "region": region,
            "chart_capture_utc": graph["capture_utc"],
            "later_capture_utc": august[region]["capture_utc"],
            "first_chart_week": days[0].isoformat(),
            "offset_total": bounds[0][1] - bounds[0][0],
            "final_export_full_chart": compare_weekly_tests(days, bounds, final),
            "final_export_shared_later_weeks": compare_weekly_tests(
                days, bounds, {day: final[day] for day in final.keys() & later.keys()}
            ),
            "later_dashboard_shared_weeks": compare_weekly_tests(days, bounds, later),
        })
    return sorted(comparison, key=lambda row: row["region"])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("graphs", type=Path, help="two pinned December SVGs and origin header receipts")
    parser.add_argument("tables", type=Path, help="nine pinned precise numeric table captures")
    parser.add_argument("cdc_csv", type=Path, help="pinned historical NREVSS public-use CSV")
    args = parser.parse_args()
    print(json.dumps(audit(args.graphs, args.tables, args.cdc_csv), indent=2))


if __name__ == "__main__":
    main()
