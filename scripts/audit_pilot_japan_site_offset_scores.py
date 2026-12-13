#!/usr/bin/env python3
"""Compare Japan exposure and archived reports at saved training predictions."""

import argparse
from collections import defaultdict
import csv
from datetime import date
from io import StringIO
import json
import math
from pathlib import Path
import tomllib

from check_analysis_inputs import load_manifest
from check_japan_paired_reporting_vintages import ARCHIVE_MANIFEST_SHA256, pinned_table
from check_japan_preliminary_sentinel_sites import archived_rows, parse_pair, site_bounds
from check_japan_preliminary_surveillance import MANIFEST, read_preliminary_counts
from check_surveillance_sources import japan_week_dates
from check_pilot_profile_score_provenance import LAWS, pair_profiles, read_verified
from check_weekly_cutoffs import RETROSPECTIVE_CUTOFFS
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


def archived_training_inputs(directory, expected):
    japan = {key: row for key, row in expected.items() if key[0] in LOCATIONS}
    archived = {}
    late_weeks = set()
    for entry in pinned_table(MANIFEST, ARCHIVE_MANIFEST_SHA256):
        week = entry["week"]
        year, number = int(week[:4]), int(week[-2:])
        start, end = (day.isoformat() for day in japan_week_dates(year, number))
        keys = [(location, start, end) for location in LOCATIONS if (location, start, end) in japan]
        if not keys:
            continue
        content = read_verified(directory, f"{week}.csv", entry["csv_sha256"])
        compiled, counts = read_preliminary_counts(content, year, number)
        posted = date.fromisoformat(entry["archive_posted_on"])
        if compiled.isoformat() != entry["compiled_on"] or not date.fromisoformat(end) <= compiled <= posted:
            raise ValueError(f"{week}: archive dates disagree with the pinned input")
        if posted > RETROSPECTIVE_CUTOFFS[1]:
            late_weeks.add(week)
        _, columns, source = archived_rows(content, year, number)
        for key in keys:
            code = int(key[0][-2:])
            controls = (parse_pair(*source[code][column:column + 2], week) for column in columns[:-1])
            low, high = site_bounds((pair for pair in controls if pair is not None), week)
            if low != high:
                raise ValueError(f"{week}/{key[0]}: archived site denominator has more than one compatible value")
            archived[key] = counts[code], low
    if archived.keys() != japan.keys():
        raise ValueError("the archived counts and site exposures must cover the exact Japan training keys")

    result, coverage = {}, {}
    for location in LOCATIONS:
        local = {key: value for key, value in archived.items() if key[0] == location}
        week_count = len(local)
        site_weeks = sum(sites for _, sites in local.values())
        for key, (count, sites) in local.items():
            result[key] = count, sites * week_count / site_weeks
        coverage[location] = {
            "weeks": week_count,
            "final_cases": sum(int(japan[key]["count"]) for key in local),
            "archived_cases": sum(count for count, _ in local.values()),
            "final_site_weeks": sum(int(japan[key]["denominator"]) for key in local),
            "archived_site_weeks": site_weeks,
            "changed_count_weeks": sum(int(japan[key]["count"]) != count for key, (count, _) in local.items()),
            "changed_site_weeks": sum(int(japan[key]["denominator"]) != sites for key, (_, sites) in local.items()),
        }
    return result, {
        "manifest_sha256": ARCHIVE_MANIFEST_SHA256,
        "archive_weeks_posted_after_training_cutoff": sorted(late_weeks),
        "by_location": coverage,
    }


def compare_fit(content, name, expected, offsets, shape, log_scales, lower, upper, saved_total, *, archived=None):
    original, maximum_error = verify_report(content, name, expected, shape, target="none")
    with_site, without_site = defaultdict(list), defaultdict(list)
    with_archived_count, with_archived_pair = defaultdict(list), defaultdict(list)
    saved_masses = []
    for row in rows(content):
        saved_masses.append(float(row["log_mass"]))
        key = tuple(row[field] for field in INTERVAL_FIELDS)
        if key in offsets:
            count, mean = int(row["count"]), float(row["expected_reports"])
            without_site[key[0]].append((count, mean))
            with_site[key[0]].append((count, mean * offsets[key]))
            if archived is not None:
                archived_count, archived_multiplier = archived[key]
                with_archived_count[key[0]].append((archived_count, mean))
                with_archived_pair[key[0]].append((archived_count, mean * archived_multiplier))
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
        if archived is not None:
            for scenario, weeks in (("archived_count", with_archived_count[location]),
                                    ("archived_pair", with_archived_pair[location])):
                level = fit_reporting_level(weeks, shape, lower - log_scale, upper - log_scale)
                comparison[location][f"refit_{scenario}_minus_saved_baseline"] = (
                    score(weeks, shape, level) - original[location]
                )
                comparison[location][f"{scenario}_log_level_change"] = level
    return comparison, maximum_error


def compare_site_offset(bundle, directory, run_pin, weekly_pin, *, preliminary_archive=None):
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
    adjustments = {
        "baseline_refit": "refit_baseline_minus_saved_baseline",
        "offset_refit": "refit_offset_minus_saved_baseline",
    }
    archived = None
    if preliminary_archive is not None:
        archived, archive_coverage = archived_training_inputs(preliminary_archive, expected)
        adjustments["archived_count_refit"] = "refit_archived_count_minus_saved_baseline"
        adjustments["archived_pair_refit"] = "refit_archived_pair_minus_saved_baseline"
    for law in LAWS:
        fits = {}
        for index, pair in sorted(country_pairs.items()):
            name = f"country-{index}-{law}-reports.csv"
            fit = pair[law]
            saved = fit["exact_loglikelihood"]
            location_scales = {location: scales[index, law, location] for location in LOCATIONS}
            comparison, error = compare_fit(
                read_verified(directory, name, hashes[name]), name, expected, offsets, shape,
                location_scales, lower, upper, saved, archived=archived,
            )
            fits[index] = {
                "coordinate": fit["coordinate"],
                "gradient_maximum": fit["gradient_maximum"],
                "converged": fit["converged"],
                "report_sha256": hashes[name],
                "maximum_baseline_weekly_error": error,
                "by_location": comparison,
                "saved": saved,
                **{scenario: saved + math.fsum(item[field] for item in comparison.values())
                   for scenario, field in adjustments.items()},
            }
        equality_fit = fits[equality[0]]
        penalties[law] = {}
        for scenario in ("saved", *adjustments):
            best = max(fits, key=lambda index: fits[index][scenario])
            penalties[law][scenario] = {
                "best_index": best,
                "best_minus_equality": fits[best][scenario] - equality_fit[scenario],
            }
        results[law] = fits
    receipt = {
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
    if archived is not None:
        receipt["preliminary_archive"] = archive_coverage
    return receipt


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="directory produced by stage_first_panel.py")
    parser.add_argument("directory", type=Path, help="run record and saved country profile members")
    parser.add_argument("--run-sha256", required=True, help="independently supplied run.toml SHA-256")
    parser.add_argument("--preliminary-archive", type=Path, help="pinned preliminary Japan IDWR training CSVs")
    args = parser.parse_args()
    try:
        weekly_pin = load_manifest()["unresolved"]["climate"]["weekly_panel_sha256"]
        receipt = compare_site_offset(
            args.bundle, args.directory, args.run_sha256, weekly_pin, preliminary_archive=args.preliminary_archive,
        )
    except (ArithmeticError, OSError, ValueError, KeyError, TypeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(receipt, indent=2, sort_keys=True, allow_nan=False))


if __name__ == "__main__":
    main()
