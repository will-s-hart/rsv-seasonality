#!/usr/bin/env python3
"""Reconcile the first training profile's recorded optimizer starts and selected fits."""

import argparse
from collections import defaultdict
import csv
from hashlib import sha256
from io import StringIO
import json
import math
from pathlib import Path
import tomllib


PATHS = ("weak", "country")
LAWS = ("binomial", "beta_binomial")
ORIGIN = ("origin", 0, "binomial")
GRADIENT_LIMIT = 1e-4
# The producer allows each of two selected-fit polishing steps to lose 1e-8.
POLISH_SCORE_TOLERANCE = 2e-8
FINITE_SCORE_MARGIN = 1e-6
SCRIPT_SHA256 = "9102bdee88218520445dff0e6e399af8bc244dbbea747823804344b5ddb4a6af"
PROFILE_FIELDS = (
    "path", "index", "law", "exact_loglikelihood", "fast_minus_exact",
    "concentration", "converged", "gradient_maximum",
)
START_FIELDS = ("path", "index", "law", "start", "fast_loglikelihood", "converged", "gradient_maximum")


def verified_bytes(directory, name, expected):
    data = (directory / name).read_bytes()
    if sha256(data).hexdigest() != expected:
        raise ValueError(f"{name}: SHA-256 mismatch")
    return data


def rows(data, fields, name):
    reader = csv.DictReader(StringIO(data.decode("utf-8"), newline=""), strict=True)
    columns = reader.fieldnames or []
    if len(set(columns)) != len(columns) or not set(fields) <= set(columns):
        raise ValueError(f"{name}: missing or repeated header fields")
    for row in reader:
        if None in row or any(row[field] in (None, "") for field in fields):
            raise ValueError(f"{name} line {reader.line_num}: incomplete record")
        yield row


def fit_record(score, gradient, converged):
    score, gradient = float(score), float(gradient)
    if not math.isfinite(score) or not math.isfinite(gradient) or gradient < 0:
        raise ValueError("invalid optimizer score or gradient")
    if converged not in ("true", "false"):
        raise ValueError("invalid optimizer convergence flag")
    return {"score": score, "gradient": gradient, "converged": converged == "true"}


def profile_fits(data, origin):
    fits = {ORIGIN: origin}
    for row in rows(data, PROFILE_FIELDS, "profiles.csv"):
        path, index, law = row["path"], int(row["index"]), row["law"]
        key = (path, index, law)
        if path not in PATHS or index < 1 or law not in LAWS or key in fits:
            raise ValueError(f"profiles.csv: invalid or repeated fit {key}")
        score = float(row["exact_loglikelihood"]) + float(row["fast_minus_exact"])
        concentration = float(row["concentration"])
        if not concentration > 0 or (law == "binomial" and concentration != math.inf):
            raise ValueError(f"profiles.csv: invalid concentration for {key}")
        fits[key] = {
            **fit_record(score, row["gradient_maximum"], row["converged"]),
            "finite_concentration": math.isfinite(concentration),
        }
    for path in PATHS:
        indices = sorted({index for name, index, _ in fits if name == path})
        if not indices or indices != list(range(1, len(indices) + 1)):
            raise ValueError(f"profiles.csv: missing or nonconsecutive {path} indices")
        if any((path, index, law) not in fits for index in indices for law in LAWS):
            raise ValueError(f"profiles.csv: unpaired laws on {path}")
    return fits


def start_groups(data):
    groups = defaultdict(dict)
    for row in rows(data, START_FIELDS, "multistarts.csv"):
        key = (row["path"], int(row["index"]), row["law"])
        start = int(row["start"])
        if start < 1 or start in groups[key]:
            raise ValueError(f"multistarts.csv: invalid or repeated start {key} {start}")
        groups[key][start] = fit_record(row["fast_loglikelihood"], row["gradient_maximum"], row["converged"])
    return groups


def summarize_fit(key, selected, starts, fits):
    path, index, law = key
    ranked = sorted(starts.values(), key=lambda row: row["score"], reverse=True)
    best = ranked[0]["score"]
    selected_score = selected["score"]
    fallback = law == "beta_binomial" and not selected["finite_concentration"]
    if law == "beta_binomial":
        binomial = fits[path, index, "binomial"]
        if fallback:
            if any(selected[field] != binomial[field] for field in ("score", "gradient", "converged")):
                raise ValueError(f"{key}: binomial-limit fit differs from the paired binomial fit")
            if best - POLISH_SCORE_TOLERANCE > selected_score + FINITE_SCORE_MARGIN:
                raise ValueError(f"{key}: finite start contradicts the binomial-limit selection")
        elif selected_score <= binomial["score"] + FINITE_SCORE_MARGIN:
            raise ValueError(f"{key}: selected finite fit lacks the required score improvement")
    if not fallback and selected_score < best - POLISH_SCORE_TOLERANCE:
        raise ValueError(f"{key}: selected score is below the best initial score beyond polishing tolerance")

    return {
        "path": path,
        "index": index,
        "law": law,
        "starts": len(starts),
        "best_start_ids": [number for number, row in sorted(starts.items()) if row["score"] == best],
        "best_start_score": best,
        "best_vs_second_score_gap": best - ranked[1]["score"] if len(ranked) > 1 else None,
        "optimizer_converged_starts": sum(row["converged"] for row in ranked),
        "starts_meeting_gradient_limit": sum(row["gradient"] <= GRADIENT_LIMIT for row in ranked),
        "optimizer_converged_above_gradient_limit": sum(
            row["converged"] and row["gradient"] > GRADIENT_LIMIT for row in ranked
        ),
        "used_binomial_limit": fallback,
        "selected_fast_score": selected_score,
        "selected_minus_best_start_score": selected_score - best,
        "selected_optimizer_converged": selected["converged"],
        "selected_gradient_maximum": selected["gradient"],
        "selected_meets_gradient_limit": selected["gradient"] <= GRADIENT_LIMIT,
    }


def check_profile_starts(directory, run_sha):
    run = tomllib.loads(verified_bytes(directory, "run.toml", run_sha).decode("utf-8"))
    if run["training_only"] is not True or run["script_sha256"] != SCRIPT_SHA256:
        raise ValueError("run.toml: expected the first training-only profile writer")
    origin_starts = run["starts"]
    if type(origin_starts) is not int or origin_starts < 1:
        raise ValueError("run.toml: expected a positive origin start count")
    hashes = run["output_sha256"]
    names = ("origin.toml", "profiles.csv", "multistarts.csv")
    origin_bytes, profile_bytes, start_bytes = (
        verified_bytes(directory, name, hashes[name]) for name in names
    )
    origin = tomllib.loads(origin_bytes.decode("utf-8"))
    if type(origin["converged"]) is not bool or origin["score"] != run["binomial_origin_score"]:
        raise ValueError("origin.toml: invalid convergence flag or score differs from run.toml")
    origin_fit = fit_record(origin["score"], origin["gradient_maximum"], str(origin["converged"]).lower())
    fits = profile_fits(profile_bytes, origin_fit)
    groups = start_groups(start_bytes)
    if groups.keys() != fits.keys():
        raise ValueError("multistarts.csv: fit keys differ from the origin and profiles")
    origin_scores = [fit["score"] for _, fit in sorted(groups[ORIGIN].items())]
    if origin_scores != sorted(origin_scores, reverse=True):
        raise ValueError("multistarts.csv: origin starts must be ordered by decreasing score")

    summaries = []
    for key in sorted(fits):
        path, index, law = key
        if key == ORIGIN:
            expected = origin_starts
        elif law == "binomial":
            expected = 1 + min(3, origin_starts)
        else:
            previous = fits.get((path, index - 1, law))
            expected = 3 + int(previous is not None and previous["finite_concentration"])
        if set(groups[key]) != set(range(1, expected + 1)):
            raise ValueError(f"multistarts.csv: {key} must have start indices 1 through {expected}")
        summaries.append(summarize_fit(key, fits[key], groups[key], fits))

    return {
        "run_sha256": run_sha,
        "commit": run["commit"],
        "member_sha256": {name: hashes[name] for name in names},
        "gradient_limit": GRADIENT_LIMIT,
        "origin_start_ids_are_score_ranks": True,
        "fits": summaries,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path, help="directory with original producer filenames and contents")
    parser.add_argument("--run-sha256", required=True, help="SHA-256 of run.toml from the producing report")
    args = parser.parse_args()
    try:
        receipt = check_profile_starts(args.directory, args.run_sha256)
    except (ValueError, OSError, KeyError, TypeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(receipt, indent=2, sort_keys=True, allow_nan=False))


if __name__ == "__main__":
    main()
