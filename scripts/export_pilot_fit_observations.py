#!/usr/bin/env python3
"""Export the observations for one fitting or tuning role in a retrospective pilot fold."""

import argparse
import csv
from pathlib import Path
import sys

from export_pilot_target_exposure import (
    OUTPUT_FIELDS, SOURCE_EXPOSURE, TARGETS, exposure_record, read_staged_weeks,
)


FOLDS = {"none": (), **TARGETS}
PERIODS = {"training": "train", "tuning": "tune", "calibration": "train"}
FIELDS = (*OUTPUT_FIELDS, "count")


def fold_locations(target):
    held = set(FOLDS[target])
    return SOURCE_EXPOSURE.keys() - held, held


def fit_support(target, purpose):
    retained, held = fold_locations(target)
    if purpose == "calibration" and not held:
        raise ValueError("calibration requires a held location or country")
    return (held if purpose == "calibration" else retained), PERIODS[purpose]


def fit_observations(bundle, target, purpose):
    locations, period = fit_support(target, purpose)

    observations = []
    for row in read_staged_weeks(bundle, ("count",)):
        if row["strict_period"] != period or row["location_id"] not in locations:
            continue
        exposure = exposure_record(row)
        count = row["count"]
        denominator = exposure["denominator"]
        week = f"{row['location_id']} {row['week_start']}"
        if count and not (count.isascii() and count.isdigit()):
            raise ValueError(f"{week}: expected a nonnegative integer count")
        if exposure["denominator_kind"] == "reported_tests" and count and denominator:
            if int(count) > int(denominator):
                raise ValueError(f"{week}: PCR detections exceed reported tests")
        observations.append({**exposure, "count": count})
    return observations


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="directory produced by stage_first_panel.py")
    parser.add_argument("--target", choices=FOLDS, required=True, help="held location or country, or none")
    parser.add_argument("--purpose", choices=PERIODS, required=True)
    args = parser.parse_args()
    try:
        rows = fit_observations(args.bundle, args.target, args.purpose)
    except (ValueError, OSError, KeyError, TypeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.DictWriter(sys.stdout, fieldnames=FIELDS, lineterminator="\n")
    writer.writeheader()
    writer.writerows(rows)


if __name__ == "__main__":
    main()
