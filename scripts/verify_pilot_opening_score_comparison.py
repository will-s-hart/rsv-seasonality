#!/usr/bin/env python3
"""Verify the country-equality penalties under two pilot opening-history ceilings."""

import argparse
import csv
import json
import math
from pathlib import Path
import tomllib

from audit_pilot_observation_eligibility import SCREEN_NAMES
from check_analysis_inputs import load_manifest
from check_pilot_profile_score_provenance import LAWS, read_verified
from check_pilot_training_profile_inputs import check_profile_inputs
from check_pilot_weather_join import LAG_DAYS
from verify_pilot_joint_profile_scores import verify_joint_profile_scores
from verify_pilot_lag_score_comparison import REQUIRED_COMMON_FIELDS
from verify_pilot_pcr_profile_scores import ABSOLUTE_TOLERANCE, RELATIVE_TOLERANCE


CEILINGS = {"wide": 0.02, "narrow": 0.005}
RUN_SPECIFIC_FIELDS = {
    "commit", "binomial_origin", "binomial_origin_score", "history_max", "local_upper_bounds", "output_sha256",
}
FIT_FIELDS = (
    "coordinate", "exact_loglikelihood", "scores_by_location", "converged", "gradient_maximum",
    "concentration", "reports_sha256", "weekly_sha256",
)


def matched_settings(wide, narrow, target, screen, lag):
    for (label, ceiling), run in zip(CEILINGS.items(), (wide, narrow)):
        required = REQUIRED_COMMON_FIELDS | {"commit", "lag_days", "binomial_origin", "output_sha256"}
        if missing := required - run.keys():
            raise ValueError(f"{label} run.toml: missing settings: {', '.join(sorted(missing))}")
        if (
            run["target"] != target or run["screen"] != screen
            or type(run["lag_days"]) is not int or run["lag_days"] != lag
            or run["design"] != "mixed" or run["pcr_background"] != "reported_tests"
            or run["training_only"] is not True or run["synthetic"] is not False
            or run["tracked_changes"] is not False or run["history_max"] != ceiling
        ):
            raise ValueError(f"{label} run.toml: expected clean mixed training settings and history_max={ceiling}")
        lower, upper = run["local_lower_bounds"], run["local_upper_bounds"]
        if (len(lower) != 4 or len(upper) != 4
                or not math.isclose(upper[2], math.log(ceiling), rel_tol=0.0, abs_tol=1e-12)):
            raise ValueError(f"{label} run.toml: local opening upper bound disagrees with history_max")

    shared = (wide.keys() | narrow.keys()) - RUN_SPECIFIC_FIELDS
    different = sorted(
        field for field in shared if field not in wide or field not in narrow or wide[field] != narrow[field]
    )
    if any(wide["local_upper_bounds"][i] != narrow["local_upper_bounds"][i] for i in (0, 1, 3)):
        different.append("non-opening local_upper_bounds")
    if different:
        raise ValueError(f"run.toml: unmatched opening settings: {', '.join(different)}")
    return sorted(shared)


def score_change(best, equality, law):
    changes = {
        location: score - equality["scores_by_location"][location]
        for location, score in best["scores_by_location"].items()
    }
    total = math.fsum(changes.values())
    recorded = best["exact_loglikelihood"] - equality["exact_loglikelihood"]
    if not math.isclose(total, recorded, abs_tol=2 * ABSOLUTE_TOLERANCE, rel_tol=RELATIVE_TOLERANCE):
        raise ValueError(f"{law}: regional penalties do not sum to the saved equality penalty")
    return {"total": total, "by_location": changes}


def opening_penalties(receipt):
    pairs = receipt["selected_pairs"]
    equality, = (pair for pair in pairs if "coordinate=0" in pair["selection_reasons"])
    laws = {}
    for law in LAWS:
        equal_fit = equality["fits"][law]
        maxima = []
        for pair in pairs:
            if f"maximum_saved_{law}_score" in pair["selection_reasons"]:
                best = pair["fits"][law]
                maxima.append({
                    "index": pair["index"], **{field: best[field] for field in FIT_FIELDS},
                    "penalty": score_change(best, equal_fit, law),
                })
        laws[law] = {
            "equality": {"index": equality["index"], **{field: equal_fit[field] for field in FIT_FIELDS}},
            "maxima": maxima,
            "penalty": maxima[0]["exact_loglikelihood"] - equal_fit["exact_loglikelihood"],
        }

    binomial, beta = (laws[law] for law in LAWS)
    by_location = None
    if len(binomial["maxima"]) == len(beta["maxima"]) == 1:
        first, second = (law["maxima"][0]["penalty"]["by_location"] for law in (binomial, beta))
        by_location = {location: penalty - second[location] for location, penalty in first.items()}
    return {
        "laws": laws,
        "binomial_minus_beta_binomial_penalty": binomial["penalty"] - beta["penalty"],
        "binomial_minus_beta_binomial_by_location": by_location,
    }


def verify_opening_comparison(bundle, weather, wide_dir, narrow_dir, wide_sha, narrow_sha, *, target, screen, lag):
    from verify_pilot_country_profile_geometry import verify_country_profile_geometry

    sources = {"wide": (wide_dir, wide_sha), "narrow": (narrow_dir, narrow_sha)}
    runs = {
        label: tomllib.loads(read_verified(directory, "run.toml", pin).decode("utf-8"))
        for label, (directory, pin) in sources.items()
    }
    shared_fields = matched_settings(runs["wide"], runs["narrow"], target, screen, lag)
    inventory = load_manifest()
    weekly_pin = inventory["unresolved"]["climate"]["weekly_panel_sha256"]
    openings = {}
    for label, (directory, pin) in sources.items():
        inputs = check_profile_inputs(bundle, weather, directory, pin, inventory, target=target)
        geometry = verify_country_profile_geometry(bundle, weather, directory, pin, target, screen, lag)
        scores = verify_joint_profile_scores(bundle, directory, pin, weekly_pin, target=target, paths=("country",))
        openings[label] = {
            "history_max": CEILINGS[label], "inputs": inputs, "geometry": geometry, **opening_penalties(scores),
        }
    return {
        "target": target, "screen": screen, "lag_days": lag, "matched_settings": shared_fields,
        "openings": openings,
        "narrow_minus_wide_penalty_reduction": (
            openings["narrow"]["binomial_minus_beta_binomial_penalty"]
            - openings["wide"]["binomial_minus_beta_binomial_penalty"]
        ),
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="pinned first-panel staging directory")
    parser.add_argument("weather", type=Path, help="pinned regional weather_daily.csv")
    parser.add_argument("wide_run", type=Path, help="profile directory for opening ceiling 0.020")
    parser.add_argument("narrow_run", type=Path, help="profile directory for opening ceiling 0.005")
    parser.add_argument("--wide-run-sha256", required=True, help="independently published wide run digest")
    parser.add_argument("--narrow-run-sha256", required=True, help="independently published narrow run digest")
    parser.add_argument("--target", choices=("none", "JP-01"), default="JP-01", help="expected held location")
    parser.add_argument("--screen", choices=SCREEN_NAMES, default="baseline", help="expected training screen")
    parser.add_argument("--lag", type=int, choices=range(LAG_DAYS + 1), default=0, help="expected weather lag in days")
    args = parser.parse_args()
    try:
        receipt = verify_opening_comparison(
            args.bundle, args.weather, args.wide_run, args.narrow_run,
            args.wide_run_sha256, args.narrow_run_sha256, target=args.target, screen=args.screen, lag=args.lag,
        )
    except (ArithmeticError, OSError, ValueError, KeyError, TypeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(receipt, indent=2, sort_keys=True, allow_nan=False))


if __name__ == "__main__":
    main()
