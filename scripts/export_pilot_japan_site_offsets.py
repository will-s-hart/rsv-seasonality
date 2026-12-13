#!/usr/bin/env python3
"""Export a designated-site exposure candidate for the Japan training likelihood."""

import argparse
import csv
from pathlib import Path
import sys

from audit_pilot_observation_eligibility import describe_week, eligible_for_screen
from check_analysis_inputs import load_manifest
from export_pilot_target_exposure import read_staged_weeks
from verify_pilot_training_keys import CSV_FIELDS


LOCATIONS = ("JP-01", "JP-47")
FIELDS = (*CSV_FIELDS, "designated_sites", "training_site_weeks", "training_weeks", "site_multiplier")


def offset_rows(bundle, weekly_pin):
    rows = read_staged_weeks(bundle, ("count", "coverage", "source_outlier"), weekly_pin=weekly_pin)
    for location in LOCATIONS:
        retained = []
        for row in rows:
            if row["location_id"] == location and row["strict_period"] == "train":
                week = describe_week(row)
                if eligible_for_screen(week, "baseline"):
                    retained.append((row["week_start"], row["week_end"], week["denominator"]))
        if not retained:
            raise ValueError(f"{location}: no eligible complete training intervals")
        weeks = len(retained)
        site_weeks = sum(sites for _, _, sites in retained)
        for start, end, sites in retained:
            yield "none", location, start, end, sites, site_weeks, weeks, sites * weeks / site_weeks


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="directory produced by stage_first_panel.py")
    args = parser.parse_args()
    try:
        pin = load_manifest()["unresolved"]["climate"]["weekly_panel_sha256"]
        rows = list(offset_rows(args.bundle, pin))
    except (OSError, ValueError, KeyError, TypeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")

    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
