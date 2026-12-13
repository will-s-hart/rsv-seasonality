#!/usr/bin/env python3
"""Compare two PCR background columns at saved training predictions."""

import argparse
import csv
from hashlib import sha256
from io import StringIO
import json
import math
from pathlib import Path
import tomllib

import numpy as np
import scipy
from scipy.optimize import minimize_scalar
from scipy.special import betaln, expit, gammaln, logit, log_expit

from check_analysis_inputs import load_manifest, verify_sha256
from export_pilot_fit_observations import fit_observations
from verify_pilot_training_keys import CSV_FIELDS, INTERVAL_FIELDS


REFERENCE = {"weak": "signed_rms_from_binomial_origin", "country": "coordinate"}
LAWS = {"binomial", "beta_binomial"}
OPTIMIZATION_BOUNDS = (-2.0, 2.0)


def verified_bytes(path, pin):
    data = path.read_bytes()
    if sha256(data).hexdigest() != pin:
        raise ValueError(f"{path.name}: SHA-256 mismatch")
    return data


def csv_rows(data):
    return csv.DictReader(StringIO(data.decode("utf-8"), newline=""), strict=True)


def interval_rows(data, expected, name, *, check_counts=False):
    indexed = {}
    for row in csv_rows(data):
        key = tuple(row[field] for field in CSV_FIELDS)
        if key in indexed or key not in expected:
            raise ValueError(f"{name}: repeated or unexpected training interval {key}")
        tests, positives = expected[key]
        if int(row["reported_tests"]) != tests or (
            check_counts and int(row["reported_positives"]) != positives
        ):
            raise ValueError(f"{name}: counts differ from the staged training panel on {key}")
        indexed[key] = row
    if indexed.keys() != expected.keys():
        raise ValueError(f"{name}: incomplete PCR training support")
    return indexed


def score_level(tests, positives, log_odds, concentration):
    negatives = tests - positives
    log_choose = gammaln(tests + 1) - gammaln(positives + 1) - gammaln(negatives + 1)

    def weekly(log_level):
        odds = log_odds + log_level
        if math.isinf(concentration):
            return log_choose + positives * log_expit(odds) + negatives * log_expit(-odds)
        alpha = concentration * expit(odds)
        beta = concentration * expit(-odds)
        return log_choose + betaln(positives + alpha, negatives + beta) - betaln(alpha, beta)

    # Check the declared bounds on a grid and refine within the best grid point's neighbours.
    grid = np.linspace(*OPTIMIZATION_BOUNDS, 101)
    scores = np.array([weekly(level).sum() for level in grid])
    nearest = int(np.argmax(scores))
    if nearest in (0, len(grid) - 1) or not np.isfinite(scores).all():
        raise ValueError("reporting-level fit could not be bracketed on the declared grid")
    fit = minimize_scalar(
        lambda level: -float(weekly(level).sum()),
        bounds=(grid[nearest - 1], grid[nearest + 1]), method="bounded",
        options={"xatol": 1e-9},
    )
    if not fit.success or -fit.fun + 1e-8 < scores[nearest]:
        raise ValueError("reporting-level fit failed to refine the grid maximum")
    return weekly(0.0), float(fit.x), -float(fit.fun)


def compare(directory, run_pin, panel, offsets, offset_pin):
    run = tomllib.loads(verified_bytes(directory / "run.toml", run_pin).decode("utf-8"))
    weekly_pin = load_manifest()["unresolved"]["climate"]["weekly_panel_sha256"]
    if (run["training_only"] is not True or run["target"] != "none" or run["screen"] != "baseline"
            or run["pcr_background"] != "reported_tests" or run["weekly_sha256"] != weekly_pin):
        raise ValueError("run.toml: expected the all-location reported-test baseline on the pinned panel")

    verify_sha256(panel / "weekly.csv", weekly_pin)
    observed = fit_observations(panel, "none", "training", screen="baseline")
    expected = {
        ("none", *(row[field] for field in INTERVAL_FIELDS)): (int(row["denominator"]), int(row["count"]))
        for row in observed if row["denominator_kind"] == "reported_tests"
    }
    background_rows = interval_rows(verified_bytes(offsets, offset_pin), expected, offsets.name)
    hashes = run["output_sha256"]
    profile_bytes = verified_bytes(directory / "profiles.csv", hashes["profiles.csv"])
    references = {}
    for row in csv_rows(profile_bytes):
        path, law = row["path"], row["law"]
        if path not in REFERENCE or law not in LAWS:
            raise ValueError("profiles.csv: unexpected profile path or law")
        if float(row[REFERENCE[path]]) == 0.0:
            if (path, law) in references:
                raise ValueError(f"profiles.csv: repeated reference for {path} and {law}")
            references[path, law] = row
    if references.keys() != {(path, law) for path in REFERENCE for law in LAWS}:
        raise ValueError("profiles.csv: expected both laws at both reference coordinates")
    for path in REFERENCE:
        binomial, beta = (references[path, law] for law in ("binomial", "beta_binomial"))
        if binomial["index"] != beta["index"] or float(binomial["coordinate"]) != float(beta["coordinate"]):
            raise ValueError(f"profiles.csv: mismatched reference pair for {path}")

    results = []
    for (path, law), fit in sorted(references.items()):
        index = int(fit["index"])
        concentration = float(fit["concentration"])
        if index < 1 or not concentration > 0 or (law == "binomial" and not math.isinf(concentration)):
            raise ValueError(f"profiles.csv: invalid reference index or concentration for {path} and {law}")
        name = f"{path}-{index}-{law}-weekly.csv"
        scores = interval_rows(
            verified_bytes(directory / name, hashes[name]), expected, name, check_counts=True,
        )
        for location in ("hhs1", "hhs5"):
            keys = sorted(key for key in expected if key[1] == location)
            tests, positives = np.array([expected[key] for key in keys]).T
            probability = np.array([float(scores[key]["probability"]) for key in keys])
            seasonal = np.array([float(background_rows[key]["background_seasonal_share"]) for key in keys])
            if not (np.all((0 < probability) & (probability < 1))
                    and np.all((0 < seasonal) & (seasonal <= tests))):
                raise ValueError("expected interior probabilities and positive seasonal backgrounds")
            baseline_odds = logit(probability)
            baseline, baseline_level, baseline_score = score_level(tests, positives, baseline_odds, concentration)
            emitted = np.array([float(scores[key]["log_mass"]) for key in keys])
            error = float(np.max(np.abs(emitted - baseline)))
            if not error <= 1e-7:
                raise ValueError(f"{name}: baseline log masses do not reproduce for {location}")
            seasonal_odds = baseline_odds + np.log(tests / seasonal)
            alternative, seasonal_level, seasonal_score = score_level(tests, positives, seasonal_odds, concentration)
            results.append({
                "path": path, "index": index, "law": law, "location_id": location,
                "weekly_sha256": hashes[name], "weeks": len(keys), "reported_tests": int(tests.sum()),
                "concentration": "inf" if math.isinf(concentration) else concentration,
                "max_baseline_weekly_error": error,
                "seasonal_minus_baseline_saved_level": float((alternative - baseline).sum()),
                "seasonal_minus_baseline_refitted_level": seasonal_score - baseline_score,
                "baseline_log_level": baseline_level, "seasonal_log_level": seasonal_level,
            })
    return {
        "run_sha256": run_pin, "panel_sha256": weekly_pin, "offset_sha256": offset_pin,
        "bounds_for_log_level": OPTIMIZATION_BOUNDS, "numpy": np.__version__, "scipy": scipy.__version__,
        "comparisons": results,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("profile_directory", type=Path)
    parser.add_argument("panel", type=Path)
    parser.add_argument("seasonal_offsets", type=Path)
    parser.add_argument("--run-sha256", required=True)
    parser.add_argument("--offset-sha256", required=True)
    args = parser.parse_args()
    try:
        receipt = compare(args.profile_directory, args.run_sha256, args.panel, args.seasonal_offsets, args.offset_sha256)
    except (ValueError, OSError, TypeError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(receipt, indent=2, sort_keys=True, allow_nan=False))


if __name__ == "__main__":
    main()
