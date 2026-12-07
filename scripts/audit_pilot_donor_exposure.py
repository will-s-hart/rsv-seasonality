#!/usr/bin/env python3
"""Compare donor and target exposure on paired complete pilot training weeks."""

import argparse
import csv
import json
from pathlib import Path
from statistics import median

from check_pilot_weather_join import WEEK_FIELDS, panel_weeks, read_table
from export_pilot_target_exposure import IDENTITY_FIELDS, OUTPUT_FIELDS, TARGETS, exposure_record
from summarize_nrevss_assays import MIN_TESTS


def training_exposure(bundle):
    manifest = json.loads((bundle / "manifest.json").read_text(encoding="utf-8"))
    if manifest["weekly_file"] != "weekly.csv" or manifest["primary_split"] != "strict_period":
        raise ValueError("expected weekly.csv and strict_period from the staged pilot")
    required = WEEK_FIELDS | set(OUTPUT_FIELDS + IDENTITY_FIELDS)
    rows, digest = read_table(bundle / "weekly.csv", required)
    if digest != manifest["weekly_sha256"]:
        raise ValueError("weekly.csv SHA-256 does not match the staging manifest")
    panel_weeks(rows)
    weeks = {location: {} for country in ("japan", "us") for location in TARGETS[country]}
    for row in rows:
        if row["strict_period"] == "train":
            exposure = exposure_record(row)
            interval = (exposure["week_start"], exposure["week_end"])
            denominator = exposure["denominator"]
            weeks[exposure["location_id"]][interval] = int(denominator) if denominator else None
    return weeks, digest


def support_summary(pairs, minimum):
    donor_weeks = target_weeks = 0
    retained = []
    for donor, target in pairs:
        donor_ok = donor is not None and donor >= minimum
        target_ok = target is not None and target >= minimum
        donor_weeks += donor_ok
        target_weeks += target_ok
        if donor_ok and target_ok:
            retained.append((donor, target))

    donor_total = sum(donor for donor, _ in retained)
    target_total = sum(target for _, target in retained)
    ratios = [target / donor for donor, target in retained]
    paired_weeks = len(retained)
    return {
        "paired_weeks": paired_weeks,
        "donor_only_weeks": donor_weeks - paired_weeks,
        "target_only_weeks": target_weeks - paired_weeks,
        "neither_weeks": len(pairs) - donor_weeks - target_weeks + paired_weeks,
        "paired_donor_total": donor_total,
        "paired_target_total": target_total,
        "target_to_donor_pooled": target_total / donor_total if ratios else None,
        "target_to_donor_weekly": {
            "minimum": min(ratios), "median": median(ratios), "maximum": max(ratios),
        } if ratios else None,
    }


def compare_exposure(weeks, donor, target, denominator_kind, thresholds):
    donor_weeks, target_weeks = weeks[donor], weeks[target]
    intervals = sorted(donor_weeks.keys() & target_weeks.keys())
    groups = {"all_training": intervals}
    for interval in intervals:
        groups.setdefault(interval[0][:4], []).append(interval)

    return {
        "donor": donor,
        "target": target,
        "denominator_kind": denominator_kind,
        "donor_unmatched_intervals": sorted(donor_weeks.keys() - target_weeks.keys()),
        "target_unmatched_intervals": sorted(target_weeks.keys() - donor_weeks.keys()),
        "training_windows": {
            label: {
                "common_native_weeks": len(group),
                "exposure_screens": {
                    f"min_{minimum}": support_summary(
                        [(donor_weeks[interval], target_weeks[interval]) for interval in group], minimum,
                    ) for minimum in thresholds
                },
            } for label, group in groups.items()
        },
    }


def audit_donor_exposure(bundle):
    weeks, digest = training_exposure(bundle)
    comparisons = {}
    for country, kind, thresholds in (
        ("japan", "paediatric_sentinel_sites", (1,)),
        ("us", "reported_tests", MIN_TESTS),
    ):
        first, second = TARGETS[country]
        for donor, target in ((first, second), (second, first)):
            comparisons[target] = compare_exposure(weeks, donor, target, kind, thresholds)
    return {"weekly_sha256": digest, "within_country_target_folds": comparisons}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="directory produced by stage_first_panel.py")
    args = parser.parse_args()
    try:
        receipt = audit_donor_exposure(args.bundle)
    except (ValueError, OSError, KeyError, TypeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(receipt, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
