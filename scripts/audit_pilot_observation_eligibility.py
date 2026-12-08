#!/usr/bin/env python3
"""Record retrospective observation support without using the outcome values."""

import argparse
from collections import Counter, defaultdict
import csv
import json
from pathlib import Path

from check_pilot_weather_join import WEEK_FIELDS, panel_weeks, read_table
from summarize_nrevss_assays import MIN_TESTS


EXPOSURE = {
    "JP-01": ("NESID", "01", "", "paediatric_sentinel_sites"),
    "JP-47": ("NESID", "47", "", "paediatric_sentinel_sites"),
    "hhs1": ("NREVSS:52kb-ccu2", "1", "PCR", "reported_tests"),
    "hhs5": ("NREVSS:52kb-ccu2", "5", "PCR", "reported_tests"),
}
KEY_FIELDS = ("location_id", "source_id", "source_version", "source_week_code", "week_start", "week_end")
ROW_FIELDS = set(KEY_FIELDS) | {
    "region_id", "method", "count", "denominator_kind", "denominator", "coverage", "source_outlier",
}
PCR_TEST_SCREENS = {
    minimum: (f"min_{minimum}_tests", f"unflagged_min_{minimum}_tests") for minimum in MIN_TESTS[1:]
}
SCREEN_NAMES = ("baseline", "unflagged", *(name for pair in PCR_TEST_SCREENS.values() for name in pair))


def eligible_for_screen(week, screen):
    screens = week["screens"]
    # Japan retains baseline eligibility under each US PCR sensitivity.
    return screens.get(screen, screens["baseline"])


def describe_week(row):
    location = row["location_id"]
    key = f"{location} {row['week_start']}"
    identity = tuple(row[field] for field in ("source_id", "region_id", "method", "denominator_kind"))
    if identity != EXPOSURE[location]:
        raise ValueError(f"{key}: source, geography, method or denominator kind disagrees with the pilot")

    coverage = row["coverage"]
    flag = row["source_outlier"]
    us = row["method"] == "PCR"
    if coverage not in ("present", "absent") or flag not in (("", "0", "1") if us else ("",)):
        raise ValueError(f"{key}: invalid coverage or source flag")
    denominator = int(row["denominator"]) if row["denominator"] else None
    has_response = bool(row["count"])
    if denominator is not None and denominator < 0:
        raise ValueError(f"{key}: negative denominator")
    if coverage == "absent" and (denominator is not None or has_response or flag):
        raise ValueError(f"{key}: absent source row contains reported values")

    reasons = []
    if not row["strict_period"]:
        reasons.append("crosses_cutoff")
    if coverage == "absent":
        reasons.append("source_absent")
    else:
        if not has_response:
            reasons.append("outcome_missing")
        if denominator is None:
            reasons.append("denominator_missing")
        elif denominator == 0:
            reasons.append("zero_denominator")

    screens = {"baseline": not reasons}
    if us:
        unflagged = not reasons and flag == "0"
        screens["unflagged"] = unflagged
        for minimum, (volume_screen, joint_screen) in PCR_TEST_SCREENS.items():
            above_threshold = not reasons and denominator >= minimum
            screens[volume_screen] = above_threshold
            screens[joint_screen] = unflagged and above_threshold

    return {
        **{field: row[field] for field in KEY_FIELDS},
        "period": row["strict_period"] or "unassigned",
        "denominator_kind": row["denominator_kind"],
        "denominator": denominator,
        "source_outlier": int(flag) if flag else None,
        "baseline_exclusions": reasons,
        "screens": screens,
    }


def audit_observation_support(bundle):
    manifest = json.loads((bundle / "manifest.json").read_text(encoding="utf-8"))
    if manifest["weekly_file"] != "weekly.csv" or manifest["primary_split"] != "strict_period":
        raise ValueError("expected the staged pilot's weekly.csv and strict_period assignments")
    source_rows, digest = read_table(bundle / "weekly.csv", WEEK_FIELDS | ROW_FIELDS)
    if digest != manifest["weekly_sha256"]:
        raise ValueError("weekly.csv SHA-256 does not match the staging manifest")
    panel_weeks(source_rows)

    weeks = [
        describe_week(row)
        for row in sorted(source_rows, key=lambda row: (row["location_id"], row["week_start"]))
    ]
    summary = defaultdict(dict)
    for row in weeks:
        period = summary[row["location_id"]].setdefault(
            row["period"], {"weeks": 0, "retained": Counter(), "baseline_exclusions": Counter()},
        )
        period["weeks"] += 1
        period["retained"].update({name: int(keep) for name, keep in row["screens"].items()})
        period["baseline_exclusions"].update(row["baseline_exclusions"])

    return {"weekly_sha256": digest, "summary": dict(summary), "weeks": weeks}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="directory produced by stage_first_panel.py")
    args = parser.parse_args()
    try:
        result = audit_observation_support(args.bundle)
    except (ValueError, OSError, KeyError, TypeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(result, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
