#!/usr/bin/env python3
"""Verify a paired zero- and seven-day pilot training score comparison."""

import argparse
import csv
import json
import math
from pathlib import Path
import tomllib

from check_analysis_inputs import load_manifest
from check_pilot_profile_score_provenance import LAWS, read_verified
from check_pilot_training_profile_inputs import check_profile_inputs
from verify_pilot_joint_profile_scores import verify_joint_profile_scores
from verify_pilot_pcr_profile_scores import ABSOLUTE_TOLERANCE, RELATIVE_TOLERANCE


# A documentation-only commit may differ while the producer, model and
# environment digests agree. The lag changes the design directions and fits.
RUN_SPECIFIC_FIELDS = {
    "commit", "lag_days", "binomial_origin", "binomial_origin_score",
    "weak_direction", "weak_singular_value", "weak_rms_per_unit", "output_sha256",
}
REQUIRED_COMMON_FIELDS = {
    "climate_guard", "concentration_bounds", "demography_sha256", "design",
    "environment_sha256", "generation_mass", "history_max", "immunity_time_days",
    "importation_daily_fraction", "japan_delay_mass", "japan_nb2_shape",
    "japan_site_adjustment", "julia", "local_lower_bounds", "local_upper_bounds",
    "maximum_iterations", "optimizer", "pcr_background", "prehistory_days",
    "propagation_end", "propagation_start", "recovery_mass", "screen",
    "script_sha256", "seed", "source_sha256", "starts", "susceptible_parameter",
    "synthetic", "target", "threads", "tracked_changes", "training_only",
    "us_delay_mass", "weather_mean", "weather_sd", "weather_sha256", "weekly_sha256",
}
DIAGNOSTICS = {
    "weak_axis_origin": ("weak", "signed_rms_from_binomial_origin=0"),
    "country_equality": ("country", "coordinate=0"),
    "country_grid_maximum": ("country", None),
}


def matched_settings(zero, seven):
    for lag, run in ((0, zero), (7, seven)):
        if type(run["lag_days"]) is not int or run["lag_days"] != lag:
            raise ValueError(f"run.toml: expected lag_days={lag}")
        if missing := (REQUIRED_COMMON_FIELDS | {"commit", "output_sha256"}) - run.keys():
            raise ValueError(f"lag {lag} run.toml: missing settings: {', '.join(sorted(missing))}")
        if (
            run["target"] != "none" or run["screen"] != "baseline"
            or run["design"] != "mixed" or run["history_max"] != 0.02
            or run["training_only"] is not True or run["synthetic"] is not False
            or run["tracked_changes"] is not False
        ):
            raise ValueError(f"lag {lag} run.toml: expected the clean, wide-history mixed baseline")

    shared = (zero.keys() | seven.keys()) - RUN_SPECIFIC_FIELDS
    different = sorted(
        field for field in shared
        if field not in zero or field not in seven or zero[field] != seven[field]
    )
    if different:
        raise ValueError(f"run.toml: unmatched lag settings: {', '.join(different)}")
    return sorted(shared)


def diagnostic_fit(receipt, path, reason, law):
    indices = [
        pair for pair in receipt["selected_pairs"]
        if pair["path"] == path and reason in pair["selection_reasons"]
    ]
    if len(indices) != 1:
        raise ValueError(f"lag {receipt['lag_days']}: expected one {path} fit for {reason}")
    pair = indices[0]
    fit = pair["fits"][law]
    return {
        "index": pair["index"],
        **{field: fit[field] for field in (
            "coordinate", "signed_rms_from_binomial_origin", "concentration",
            "exact_loglikelihood", "scores_by_location", "converged", "gradient_maximum",
            "reports_sha256", "weekly_sha256",
        )},
    }


def compare_selected_scores(zero, seven):
    comparisons = {}
    for diagnostic, (path, reference) in DIAGNOSTICS.items():
        comparisons[diagnostic] = {}
        for law in LAWS:
            reason = reference or f"maximum_saved_{law}_score"
            near, delayed = (diagnostic_fit(run, path, reason, law) for run in (zero, seven))
            changes = {
                loc: delayed["scores_by_location"][loc] - score
                for loc, score in near["scores_by_location"].items()
            }
            total = math.fsum(changes.values())
            recorded_change = delayed["exact_loglikelihood"] - near["exact_loglikelihood"]
            if not math.isclose(
                total, recorded_change, abs_tol=2 * ABSOLUTE_TOLERANCE, rel_tol=RELATIVE_TOLERANCE,
            ):
                raise ValueError(f"{diagnostic}/{law}: regional changes do not sum to the saved total change")
            comparisons[diagnostic][law] = {
                "lag_zero": near,
                "lag_seven": delayed,
                "lag_seven_minus_zero": {
                    "total": total,
                    "scores_by_location": changes,
                },
            }
    return comparisons


def verify_lag_comparison(bundle, weather, zero_dir, seven_dir, zero_sha, seven_sha, inventory):
    runs = [
        tomllib.loads(read_verified(directory, "run.toml", digest).decode("utf-8"))
        for directory, digest in ((zero_dir, zero_sha), (seven_dir, seven_sha))
    ]
    shared_fields = matched_settings(*runs)
    zero_inputs, seven_inputs = (
        check_profile_inputs(bundle, weather, directory, digest, inventory)
        for directory, digest in ((zero_dir, zero_sha), (seven_dir, seven_sha))
    )
    input_fields = (
        "weather_sha256", "demography_sha256", "training_observations_sha256",
        "training_observations_by_location", "training_key_receipt",
    )
    if any(zero_inputs[field] != seven_inputs[field] for field in input_fields):
        raise ValueError("the lag runs do not use the same verified training inputs")

    weekly_pin = inventory["unresolved"]["climate"]["weekly_panel_sha256"]
    scores = [
        verify_joint_profile_scores(bundle, directory, digest, weekly_pin)
        for directory, digest in ((zero_dir, zero_sha), (seven_dir, seven_sha))
    ]
    return {
        "run_sha256": {"lag_zero": zero_sha, "lag_seven": seven_sha},
        "producer_commit": {"lag_zero": runs[0]["commit"], "lag_seven": runs[1]["commit"]},
        "profiles_sha256": {
            "lag_zero": scores[0]["profiles_sha256"],
            "lag_seven": scores[1]["profiles_sha256"],
        },
        "matched_settings": shared_fields,
        "inputs": {field: zero_inputs[field] for field in input_fields},
        "diagnostics": compare_selected_scores(*scores),
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="pinned first-panel staging directory")
    parser.add_argument("weather", type=Path, help="pinned regional weather_daily.csv")
    parser.add_argument("zero_run", type=Path, help="zero-day pilot training profile directory")
    parser.add_argument("seven_run", type=Path, help="seven-day pilot training profile directory")
    parser.add_argument("--zero-run-sha256", required=True, help="independently published zero-day run digest")
    parser.add_argument("--seven-run-sha256", required=True, help="independently published seven-day run digest")
    args = parser.parse_args()
    try:
        receipt = verify_lag_comparison(
            args.bundle, args.weather, args.zero_run, args.seven_run,
            args.zero_run_sha256, args.seven_run_sha256, load_manifest(),
        )
    except (ArithmeticError, OSError, ValueError, KeyError, TypeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(receipt, indent=2, sort_keys=True, allow_nan=False))


if __name__ == "__main__":
    main()
