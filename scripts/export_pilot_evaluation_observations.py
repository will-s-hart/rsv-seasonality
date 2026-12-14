#!/usr/bin/env python3
"""Export the released observations on a common pilot evaluation calendar."""

import argparse
import csv
from hashlib import sha256
from io import StringIO
from pathlib import Path
import sys

from audit_pilot_observation_eligibility import SCREEN_NAMES
from check_analysis_inputs import load_manifest
from export_pilot_fit_observations import FOLDS, write_observations
from export_pilot_target_exposure import PREDICTION_TARGETS, exposure_record, read_staged_weeks
from verify_pilot_evaluation_keys import read_evaluation_support


def evaluation_observations_csv(bundle, evaluation_exposure, target, screen, inventory):
    expected, _, weekly_digest, _ = read_evaluation_support(
        evaluation_exposure, target, screen, inventory,
    )
    locations = PREDICTION_TARGETS[target]
    observations = []
    for row in read_staged_weeks(bundle, ("count",), weekly_pin=weekly_digest):
        key = row["location_id"], row["week_start"], row["week_end"]
        if key not in expected:
            continue
        if row["strict_period"] != "holdout" or row["location_id"] not in locations:
            raise ValueError(f"{row['location_id']} {row['week_start']}: outside the fold's evaluation period")
        record = exposure_record(row)
        count, denominator = row["count"], record["denominator"]
        if not (count.isascii() and count.isdigit() and denominator and int(denominator) > 0):
            raise ValueError(f"{row['location_id']} {row['week_start']}: missing or invalid evaluation observation")
        if record["denominator_kind"] == "reported_tests" and int(count) > int(denominator):
            raise ValueError(f"{row['location_id']} {row['week_start']}: PCR detections exceed reported tests")
        observations.append({**record, "count": count})
    if len(observations) != len(expected):
        raise ValueError("weekly panel: missing common evaluation intervals")

    output = StringIO(newline="")
    write_observations(output, observations)
    return output.getvalue().encode("utf-8")


def verify_evaluation_observations(bundle, evaluation_exposure, observations, target, screen, inventory):
    expected = evaluation_observations_csv(bundle, evaluation_exposure, target, screen, inventory)
    if observations.read_bytes() != expected:
        raise ValueError(f"{observations.name}: rows disagree with the released evaluation observations")
    return sha256(expected).hexdigest()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="released staged weekly panel")
    parser.add_argument("evaluation_exposure", type=Path, help="released common evaluation exposure receipt")
    parser.add_argument("--target", choices=FOLDS, required=True)
    parser.add_argument("--screen", choices=SCREEN_NAMES, required=True)
    args = parser.parse_args()
    try:
        content = evaluation_observations_csv(
            args.bundle, args.evaluation_exposure, args.target, args.screen, load_manifest(),
        )
    except (OSError, ValueError, KeyError, TypeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    sys.stdout.buffer.write(content)


if __name__ == "__main__":
    main()
