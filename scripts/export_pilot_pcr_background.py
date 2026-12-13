#!/usr/bin/env python3
"""Export two background-test candidates for the all-location PCR training profile."""

import argparse
import csv
from pathlib import Path
import sys

from audit_pilot_donor_pcr_background import fit_donor
from audit_pilot_pcr_background_years import LOCATIONS, SCREENS, background, midpoint_year
from check_analysis_inputs import load_manifest, verify_sha256
from export_pilot_fit_observations import fit_observations
from verify_pilot_training_keys import CSV_FIELDS


FIELDS = (*CSV_FIELDS, "reported_tests", "background_seasonal_share")


def background_rows(observations):
    for location in LOCATIONS:
        rows = [row for row in observations if row["location_id"] == location]
        years = sorted({midpoint_year(row) for row in rows})
        if years != [2013, 2014, 2015, 2016]:
            raise ValueError(f"{location}: expected training support in all four years")
        for year in years:
            reference = [row for row in rows if midpoint_year(row) != year]
            comparison = [row for row in rows if midpoint_year(row) == year]
            estimates = background(comparison, fit_donor(reference))
            for row, estimate in zip(comparison, estimates, strict=True):
                tests = int(row["denominator"])
                if not 0 < estimate <= tests:
                    raise ValueError(f"{location} {row['week_start']}: invalid background estimate")
                yield "none", location, row["week_start"], row["week_end"], tests, float(estimate)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="directory produced by stage_first_panel.py")
    parser.add_argument("--screen", choices=SCREENS, required=True)
    args = parser.parse_args()
    try:
        pin = load_manifest()["unresolved"]["climate"]["weekly_panel_sha256"]
        verify_sha256(args.bundle / "weekly.csv", pin)
        observations = fit_observations(args.bundle, "none", "training", screen=args.screen)
        rows = list(background_rows(observations))
    except (OSError, ValueError, KeyError, TypeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")

    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
