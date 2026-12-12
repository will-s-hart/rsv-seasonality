#!/usr/bin/env python3
"""Compare Japan site exposure at saved country-profile training predictions."""

import argparse
from collections import defaultdict
import csv
from io import StringIO
import json
import math
from pathlib import Path
import tomllib

from check_analysis_inputs import load_manifest
from check_pilot_profile_score_provenance import LAWS, pair_profiles, read_verified
from export_pilot_fit_observations import fit_observations
from export_pilot_japan_site_offsets import LOCATIONS, offset_rows
from verify_pilot_japan_profile_scores import nb2_log_mass, verify_report
from verify_pilot_pcr_profile_scores import ABSOLUTE_TOLERANCE, RELATIVE_TOLERANCE
from verify_pilot_training_keys import INTERVAL_FIELDS, verify_training_keys


def rows(content):
    return csv.DictReader(StringIO(content.decode("utf-8"), newline=""), strict=True)


def score(weeks, shape, level):
    multiplier = math.exp(level)
    return math.fsum(nb2_log_mass(count, mean * multiplier, shape) for count, mean in weeks)


def fit_reporting_level(weeks, shape, lower, upper):
    # The NB2 score derivative in the log reporting multiplier decreases with the fitted mean.
    def derivative(level):
        multiplier = math.exp(level)
        return math.fsum(shape * (count - mean * multiplier) / (shape + mean * multiplier)
                         for count, mean in weeks)

    if derivative(lower) <= 0:
        return lower
    if derivative(upper) >= 0:
        return upper
    for _ in range(60):
        middle = (lower + upper) / 2
        if derivative(middle) > 0:
            lower = middle
        else:
            upper = middle
    return (lower + upper) / 2


def reporting_scales(content, country_pairs):
    result = {}
    for row in rows(content):
        if row["path"] != "country" or row["location_id"] not in LOCATIONS:
            continue
        key = (int(row["index"]), row["law"], row["location_id"])
        reporting_scale = float(row["reporting_scale"])
        if key in result or not math.isfinite(reporting_scale) or reporting_scale <= 0:
            raise ValueError(f"parameters.csv: invalid or repeated reporting scale for {key}")
        result[key] = math.log(reporting_scale)
    expected = {(index, law, location) for index in country_pairs for law in LAWS for location in LOCATIONS}
    if result.keys() != expected:
        raise ValueError("parameters.csv: country reporting scales are missing or unexpected")
    return result


def compare_fit(content, name, expected, offsets, shape, log_scales, lower, upper, saved_total):
    original, maximum_error = verify_report(content, name, expected, shape)
    with_site, without_site = defaultdict(list), defaultdict(list)
    saved_masses = []
    for row in rows(content):
        saved_masses.append(float(row["log_mass"]))
        key = tuple(row[field] for field in INTERVAL_FIELDS)
        if key in offsets:
            count, mean = int(row["count"]), float(row["expected_reports"])
            without_site[key[0]].append((count, mean))
            with_site[key[0]].append((count, mean * offsets[key]))
    if not math.isclose(math.fsum(saved_masses), saved_total,
                        rel_tol=RELATIVE_TOLERANCE, abs_tol=ABSOLUTE_TOLERANCE):
        raise ValueError(f"{name}: saved weekly masses do not sum to profiles.csv")

    comparison = {}
    for location in LOCATIONS:
        baseline, adjusted = without_site[location], with_site[location]
        log_scale = log_scales[location]
        if not lower - 1e-12 <= log_scale <= upper + 1e-12:
            raise ValueError(f"{name}: {location} reporting scale falls outside the recorded bounds")
        baseline_level = fit_reporting_level(baseline, shape, lower - log_scale, upper - log_scale)
        adjusted_level = fit_reporting_level(adjusted, shape, lower - log_scale, upper - log_scale)
        comparison[location] = {
            "saved_level_offset_minus_baseline": score(adjusted, shape, 0.0) - original[location],
            "refit_baseline_minus_saved_baseline": score(baseline, shape, baseline_level) - original[location],
            "refit_offset_minus_saved_baseline": score(adjusted, shape, adjusted_level) - original[location],
            "baseline_log_level_change": baseline_level,
            "offset_log_level_change": adjusted_level,
        }
    return comparison, maximum_error


def compare_site_offset(bundle, directory, run_pin, weekly_pin):
    run = tomllib.loads(read_verified(directory, "run.toml", run_pin).decode("utf-8"))
    if (run["target"] != "none" or run["screen"] != "baseline" or run["training_only"] is not True
            or run["synthetic"] is not False or run["japan_site_adjustment"] != "none"
            or run["pcr_background"] != "reported_tests" or run["weekly_sha256"] != weekly_pin):
        raise ValueError("run.toml: expected the pinned all-location training baseline without a site offset")
    shape = run["japan_nb2_shape"]
    lower, upper = run["local_lower_bounds"][3], run["local_upper_bounds"][3]
    if not all(map(math.isfinite, (shape, lower, upper))) or shape <= 0 or lower >= upper:
        raise ValueError("run.toml: invalid NB2 shape or reporting bounds")
    hashes = run["output_sha256"]
    keys = verify_training_keys(
        bundle, directory / "training-keys.csv", "baseline", weekly_pin, target="none",
    )
    if keys["training_keys_sha256"] != hashes["training-keys.csv"]:
        raise ValueError("training-keys.csv: SHA-256 mismatch")
    expected = {
        tuple(row[field] for field in INTERVAL_FIELDS): row
        for row in fit_observations(bundle, "none", "training", screen="baseline", weekly_pin=weekly_pin)
    }
    offsets = {
        row[1:4]: row[-1] for row in offset_rows(bundle, weekly_pin)
    }
    pairs = pair_profiles(read_verified(directory, "profiles.csv", hashes["profiles.csv"]))
    country_pairs = {index: fit for (path, index), fit in pairs.items() if path == "country"}
    equality = [index for index, pair in country_pairs.items() if pair["binomial"]["coordinate"] == 0.0]
    if len(equality) != 1 or len(country_pairs) < 2:
        raise ValueError("profiles.csv: expected one country equality point and separate contrast points")
    scales = reporting_scales(read_verified(directory, "parameters.csv", hashes["parameters.csv"]), country_pairs)

    results, penalties = {}, {}
    scenarios = ("saved", "baseline_refit", "offset_refit")
    for law in LAWS:
        fits = {}
        for index, pair in sorted(country_pairs.items()):
            name = f"country-{index}-{law}-reports.csv"
            fit = pair[law]
            saved = fit["exact_loglikelihood"]
            location_scales = {location: scales[index, law, location] for location in LOCATIONS}
            comparison, error = compare_fit(
                read_verified(directory, name, hashes[name]), name, expected, offsets, shape,
                location_scales, lower, upper, saved,
            )
            fits[index] = {
                "coordinate": fit["coordinate"],
                "gradient_maximum": fit["gradient_maximum"],
                "converged": fit["converged"],
                "report_sha256": hashes[name],
                "maximum_baseline_weekly_error": error,
                "by_location": comparison,
                "saved": saved,
                "baseline_refit": saved + math.fsum(
                    item["refit_baseline_minus_saved_baseline"] for item in comparison.values()
                ),
                "offset_refit": saved + math.fsum(
                    item["refit_offset_minus_saved_baseline"] for item in comparison.values()
                ),
            }
        equality_fit = fits[equality[0]]
        penalties[law] = {}
        for scenario in scenarios:
            best = max(fits, key=lambda index: fits[index][scenario])
            penalties[law][scenario] = {
                "best_index": best,
                "best_minus_equality": fits[best][scenario] - equality_fit[scenario],
            }
        results[law] = fits
    return {
        "run_sha256": run_pin,
        "weekly_sha256": weekly_pin,
        "training_keys_sha256": keys["training_keys_sha256"],
        "profiles_sha256": hashes["profiles.csv"],
        "parameters_sha256": hashes["parameters.csv"],
        "shape": shape,
        "history_max": run["history_max"],
        "japan_training_weeks": len(offsets),
        "equality_index": equality[0],
        "fits": results,
        "equality_penalties": penalties,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="directory produced by stage_first_panel.py")
    parser.add_argument("directory", type=Path, help="run record and saved country profile members")
    parser.add_argument("--run-sha256", required=True, help="independently supplied run.toml SHA-256")
    args = parser.parse_args()
    try:
        weekly_pin = load_manifest()["unresolved"]["climate"]["weekly_panel_sha256"]
        receipt = compare_site_offset(args.bundle, args.directory, args.run_sha256, weekly_pin)
    except (ArithmeticError, OSError, ValueError, KeyError, TypeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(receipt, indent=2, sort_keys=True, allow_nan=False))


if __name__ == "__main__":
    main()
