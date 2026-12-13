#!/usr/bin/env python3
"""Compare nested training starting scores from verified saved pilot profiles."""

import argparse
import csv
import json
from math import fsum
from pathlib import Path
import tomllib

from check_analysis_inputs import load_manifest
from check_pilot_profile_score_provenance import LAWS, read_verified
from check_pilot_training_profile_inputs import check_profile_inputs
from verify_pilot_joint_profile_scores import verify_joint_profile_scores


JAPAN = ("JP-01", "JP-47")
US = ("hhs1", "hhs5")
LOCATIONS = (*JAPAN, *US)


def combine(donors):
    return {
        "training_log_score": fsum(donors[loc]["scores_by_location"][loc] for loc in LOCATIONS),
        "donors_by_location": {
            loc: {field: donors[loc][field] for field in ("path", "index", "law", "converged", "gradient_maximum")}
            for loc in LOCATIONS
        },
        "us_concentration": donors[US[0]]["concentration"],
    }


def choose_starts(verified_pairs):
    fits = [
        {**fit, "path": pair["path"], "index": pair["index"], "law": law}
        for pair in verified_pairs for law, fit in pair["fits"].items()
    ]

    def best(candidates, locations):
        return max(candidates, key=lambda fit: fsum(fit["scores_by_location"][loc] for loc in locations))

    japan = best(fits, JAPAN)
    japan_local = {loc: best(fits, (loc,)) for loc in JAPAN}
    summary = {}
    for law in LAWS:
        same_law = [fit for fit in fits if fit["law"] == law]
        mixed = best(same_law, LOCATIONS)
        us = dict.fromkeys(US, best(same_law, US))
        summary[law] = {
            "saved_mixed": combine(dict.fromkeys(LOCATIONS, mixed)),
            "separate_country": combine({**dict.fromkeys(JAPAN, japan), **us}),
            "separate_japan_locations": combine({**japan_local, **us}),
        }
    return summary


def profile_starts(bundle, weather, directory, run_sha, inventory):
    run = tomllib.loads(read_verified(directory, "run.toml", run_sha).decode("utf-8"))
    if run["design"] != "mixed" or run["japan_site_adjustment"] != "none":
        raise ValueError("run.toml: expected mixed fixed features and unadjusted Japan reporting")
    inputs = check_profile_inputs(bundle, weather, directory, run_sha, inventory)
    weekly_pin = inventory["unresolved"]["climate"]["weekly_panel_sha256"]
    receipt = verify_joint_profile_scores(bundle, directory, run_sha, weekly_pin, all_points=True)
    pairs = receipt["selected_pairs"]
    return {
        "run_sha256": run_sha,
        "history_max": receipt["history_max"],
        "lag_days": receipt["lag_days"],
        "screen": receipt["screen"],
        "profiles_sha256": receipt["profiles_sha256"],
        "training_observations_by_location": inputs["training_observations_by_location"],
        "verified_fits": sum(len(pair["fits"]) for pair in pairs),
        "maximum_absolute_weekly_error": max(
            fit["maximum_absolute_weekly_error"] for pair in pairs for fit in pair["fits"].values()
        ),
        "maximum_absolute_total_error": max(
            fit["absolute_total_error"] for pair in pairs for fit in pair["fits"].values()
        ),
        "starting_scores": choose_starts(pairs),
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="staged four-location panel")
    parser.add_argument("weather", type=Path, help="released regional weather_daily.csv")
    parser.add_argument("directory", type=Path, help="pinned mixed training profile with all score members")
    parser.add_argument("--run-sha256", required=True, help="independently published run.toml digest")
    args = parser.parse_args()
    try:
        result = profile_starts(args.bundle, args.weather, args.directory, args.run_sha256, load_manifest())
    except (ArithmeticError, OSError, ValueError, KeyError, TypeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(result, indent=2, sort_keys=True, allow_nan=False))


if __name__ == "__main__":
    main()
