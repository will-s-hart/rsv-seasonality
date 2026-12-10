#!/usr/bin/env python3
"""Export recorded weekly exposure for a temporal or geographic pilot fold."""

import argparse
import csv
from hashlib import sha256
from io import StringIO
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
PREDICTION_TARGETS = {"none": tuple(SOURCE_EXPOSURE), **TARGETS}
IDENTITY_FIELDS = ("source_id", "region_id", "method", "denominator_kind")
OUTPUT_FIELDS = (
    "location_id", "source_id", "source_version", "source_week_code", "week_start", "week_end",
    "first_model_day", "last_model_day", "strict_period", "denominator_kind", "denominator",
)


def read_staged_weeks(bundle, extra_fields=(), *, weekly_pin=None):
    manifest = json.loads((bundle / "manifest.json").read_text(encoding="utf-8"))
    if manifest["weekly_file"] != "weekly.csv" or manifest["primary_split"] != "strict_period":
        raise ValueError("expected weekly.csv and strict_period from the staged pilot")
    required = WEEK_FIELDS | set(OUTPUT_FIELDS + IDENTITY_FIELDS + extra_fields)
    rows, digest = read_table(bundle / "weekly.csv", required)
    if digest != manifest["weekly_sha256"]:
        raise ValueError("weekly.csv SHA-256 does not match the staging manifest")
    if weekly_pin is not None and digest != weekly_pin:
        raise ValueError("weekly.csv SHA-256 does not match the pinned pilot")
    panel_weeks(rows)
    return sorted(rows, key=lambda row: (row["location_id"], row["week_start"]))


def exposure_record(row):
    location = row["location_id"]
    identity = tuple(row[field] for field in IDENTITY_FIELDS)
    if identity != SOURCE_EXPOSURE[location]:
        raise ValueError(f"{location} {row['week_start']}: unexpected source or exposure")
    denominator = row["denominator"]
    if denominator and not (denominator.isascii() and denominator.isdigit()):
        raise ValueError(f"{location} {row['week_start']}: expected a nonnegative integer exposure")
    return {field: row[field] for field in OUTPUT_FIELDS}


def target_exposure(bundle, target, *, weekly_pin=None):
    locations = PREDICTION_TARGETS[target]
    return [exposure_record(row) for row in read_staged_weeks(bundle, weekly_pin=weekly_pin)
            if row["location_id"] in locations]


def exposure_csv(bundle, target, *, inventory=None):
    weekly_pin = None if inventory is None else inventory["unresolved"]["climate"]["weekly_panel_sha256"]
    rows = target_exposure(bundle, target, weekly_pin=weekly_pin)
    stream = StringIO(newline="")
    writer = csv.DictWriter(stream, fieldnames=OUTPUT_FIELDS, lineterminator="\n")
    writer.writeheader()
    writer.writerows(rows)
    content = stream.getvalue().encode("utf-8")
    if inventory is not None:
        expected = inventory["pilot_prediction_exposure"]["sha256"][target]
        if sha256(content).hexdigest() != expected:
            raise ValueError(f"{target}: exposure CSV SHA-256 does not match the pilot release pin")
    return content


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="directory produced by stage_first_panel.py")
    parser.add_argument("--target", choices=PREDICTION_TARGETS, required=True,
                        help="held location or country, or none for the all-location temporal fold")
    parser.add_argument("--verify-release", action="store_true",
                        help="require the weekly input and exposure output SHA-256 pins from the analysis manifest")
    args = parser.parse_args()
    try:
        inventory = None
        if args.verify_release:
            from check_analysis_inputs import load_manifest

            inventory = load_manifest()
        content = exposure_csv(args.bundle, args.target, inventory=inventory)
    except (ValueError, OSError, KeyError, TypeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    sys.stdout.buffer.write(content)


if __name__ == "__main__":
    main()
