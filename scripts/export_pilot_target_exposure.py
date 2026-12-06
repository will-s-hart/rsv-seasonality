#!/usr/bin/env python3
"""Export the recorded weekly exposure for a geographic pilot target."""

import argparse
import csv
import json
from pathlib import Path
import sys

from check_pilot_weather_join import WEEK_FIELDS, panel_weeks, read_table


TARGETS = {
    "JP-01": ("JP-01",), "JP-47": ("JP-47",),
    "hhs1": ("hhs1",), "hhs5": ("hhs5",),
    "japan": ("JP-01", "JP-47"), "us": ("hhs1", "hhs5"),
}
SOURCE_EXPOSURE = {
    "JP-01": ("NESID", "01", "", "paediatric_sentinel_sites"),
    "JP-47": ("NESID", "47", "", "paediatric_sentinel_sites"),
    "hhs1": ("NREVSS:52kb-ccu2", "1", "PCR", "reported_tests"),
    "hhs5": ("NREVSS:52kb-ccu2", "5", "PCR", "reported_tests"),
}
IDENTITY_FIELDS = ("source_id", "region_id", "method", "denominator_kind")
OUTPUT_FIELDS = (
    "location_id", "source_id", "source_version", "source_week_code", "week_start", "week_end",
    "first_model_day", "last_model_day", "strict_period", "denominator_kind", "denominator",
)


def target_exposure(bundle, target):
    manifest = json.loads((bundle / "manifest.json").read_text(encoding="utf-8"))
    if manifest["weekly_file"] != "weekly.csv" or manifest["primary_split"] != "strict_period":
        raise ValueError("expected weekly.csv and strict_period from the staged pilot")
    rows, digest = read_table(bundle / "weekly.csv", WEEK_FIELDS | set(OUTPUT_FIELDS + IDENTITY_FIELDS))
    if digest != manifest["weekly_sha256"]:
        raise ValueError("weekly.csv SHA-256 does not match the staging manifest")
    panel_weeks(rows)

    result = []
    for row in sorted(rows, key=lambda row: (row["location_id"], row["week_start"])):
        location = row["location_id"]
        if location not in TARGETS[target]:
            continue
        identity = tuple(row[field] for field in IDENTITY_FIELDS)
        if identity != SOURCE_EXPOSURE[location]:
            raise ValueError(f"{location} {row['week_start']}: unexpected source or exposure")
        if row["denominator"] and (not row["denominator"].isascii() or not row["denominator"].isdigit()):
            raise ValueError(f"{location} {row['week_start']}: expected a nonnegative integer exposure")
        result.append({field: row[field] for field in OUTPUT_FIELDS})
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="directory produced by stage_first_panel.py")
    parser.add_argument("--target", choices=TARGETS, required=True, help="held location or held country")
    args = parser.parse_args()
    try:
        rows = target_exposure(args.bundle, args.target)
    except (ValueError, OSError, KeyError, TypeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.DictWriter(sys.stdout, fieldnames=OUTPUT_FIELDS, lineterminator="\n")
    writer.writeheader()
    writer.writerows(rows)


if __name__ == "__main__":
    main()
