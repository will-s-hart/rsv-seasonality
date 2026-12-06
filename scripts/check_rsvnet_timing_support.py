#!/usr/bin/env python3
"""Audit RSV-NET coverage on the historical NREVSS calendar without reading rates."""

import argparse
from collections import Counter, defaultdict
import csv
from datetime import timedelta
from hashlib import sha256
from io import StringIO
import json
from pathlib import Path

from check_weekly_cutoffs import (
    RETROSPECTIVE_CUTOFFS, compare_interval, define_periods, parse_date,
)
from summarize_nrevss_assays import load_pinned_groups


SEASONS = ("2016-17", "2017-18", "2018-19", "2019-20")
AGE_GROUPS = ("≥18 years (Adults)", "0-17 years (Children)", "0-4 years", "All")
REGION_STATES = {
    1: ("CT", "ME", "MA", "NH", "RI", "VT"),
    5: ("IL", "IN", "MI", "MN", "OH", "WI"),
}
PROJECTION = ("season", "date", "state", "age_category", "records", "non_null_estimates")
WEEK = timedelta(days=7)


def read_support(data):
    reader = csv.DictReader(StringIO(data.decode("utf-8"), newline=""), strict=True)
    if tuple(reader.fieldnames or ()) != PROJECTION:
        raise ValueError("expected the ordered RSV-NET coverage projection without rate values")
    series = defaultdict(dict)
    for row in reader:
        if None in row or None in row.values() or not row["state"]:
            raise ValueError(f"incomplete RSV-NET coverage row at line {reader.line_num}")
        season, state, age = (row[field] for field in ("season", "state", "age_category"))
        end = parse_date(row["date"])
        if season not in SEASONS or age not in AGE_GROUPS or end.weekday() != 5:
            raise ValueError(f"unexpected season, age group or week ending in {row}")
        weeks = series[season, state, age]
        if end in weeks or row["records"] != "1" or row["non_null_estimates"] not in {"0", "1"}:
            raise ValueError(f"expected one RSV-NET source row for each week and stratum: {row}")
        weeks[end] = row["non_null_estimates"] == "1"

    for season in SEASONS:
        baseline = sorted(series.get((season, "RSV-NET", AGE_GROUPS[0]), ()))
        if not baseline or any(b - a != WEEK for a, b in zip(baseline, baseline[1:])):
            raise ValueError(f"missing or interrupted reference calendar for {season}")
        for (key_season, state, age), weeks in series.items():
            if key_season == season and sorted(weeks) != baseline:
                raise ValueError(f"weekly coverage for {season} {state} {age} differs from the network")
    return series


def paired_support(series, groups, codes):
    periods, cutoffs = define_periods(*RETROSPECTIVE_CUTOFFS)
    window_start = RETROSPECTIVE_CUTOFFS[0]
    for region, states in REGION_STATES.items():
        for (season, state, age), weeks in sorted(series.items()):
            if state not in states:
                continue
            counts = Counter()
            pcr_weeks = groups["PCR", region]
            for end, rate_field_present in weeks.items():
                if not rate_field_present:
                    counts["null_rate_fields"] += 1
                elif end not in pcr_weeks:
                    counts["outside_nrevss_panel"] += 1
                else:
                    start = end - timedelta(days=6)
                    period = compare_interval(2000 + int(codes[end][:2]), start, end,
                                              periods, window_start, cutoffs)
                    counts[period["strict_period"] or period["strict_status"]] += 1
            yield {
                "region": region, "state": state, "season": season, "age_group": age,
                "first_week_end": min(weeks).isoformat(), "last_week_end": max(weeks).isoformat(),
                "source_weeks": len(weeks),
                **{category: counts[category] for category in (
                    "train", "tune", "holdout", "crosses_cutoff", "outside_nrevss_panel",
                    "null_rate_fields",
                )},
            }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("rsvnet", type=Path, help="ordered RSV-NET coverage CSV projection")
    parser.add_argument("nrevss", type=Path, help="original NREVSS CSV matching the repository pin")
    args = parser.parse_args()
    try:
        data = args.rsvnet.read_bytes()
        series = read_support(data)
        groups, codes = load_pinned_groups(args.nrevss)
        result = {
            "rsvnet_projection_sha256": sha256(data).hexdigest(),
            "projection_rows": sum(map(len, series.values())),
            "non_null_rate_fields": sum(sum(weeks.values()) for weeks in series.values()),
            "pilot_state_strata": list(paired_support(series, groups, codes)),
        }
    except (OSError, ValueError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(result, indent=2, ensure_ascii=False))


if __name__ == "__main__":
    main()
