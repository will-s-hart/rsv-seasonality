#!/usr/bin/env python3
"""Verify selected score pairs against the first pilot profile's run receipt."""

import argparse
from collections import defaultdict
import csv
from hashlib import sha256
from io import StringIO
import json
import math
from pathlib import Path
import tomllib


LAWS = ("binomial", "beta_binomial")
REFERENCES = {"weak": "signed_rms_from_binomial_origin", "country": "coordinate"}
PROFILE_FIELDS = (
    "path", "index", "law", "coordinate", "signed_rms_from_binomial_origin",
    "exact_loglikelihood", "concentration", "converged", "gradient_maximum",
)


def read_verified(directory, name, expected_sha):
    content = (directory / name).read_bytes()
    if sha256(content).hexdigest() != expected_sha:
        raise ValueError(f"{name}: SHA-256 mismatch")
    return content


def pair_profiles(content):
    reader = csv.DictReader(StringIO(content.decode("utf-8"), newline=""), strict=True)
    fields = reader.fieldnames or []
    if len(set(fields)) != len(fields) or not set(PROFILE_FIELDS) <= set(fields):
        raise ValueError("profiles.csv: missing or duplicate profile fields")

    groups = defaultdict(dict)
    for row in reader:
        if None in row or any(row[field] in (None, "") for field in PROFILE_FIELDS):
            raise ValueError(f"profiles.csv line {reader.line_num}: incomplete profile row")
        path, index, law = row["path"], int(row["index"]), row["law"]
        key = (path, index)
        if path not in REFERENCES or index < 1 or law not in LAWS or law in groups[key]:
            raise ValueError(f"profiles.csv line {reader.line_num}: invalid or repeated profile key")
        numeric_fields = (*REFERENCES.values(), "exact_loglikelihood", "gradient_maximum")
        values = {field: float(row[field]) for field in numeric_fields}
        if not all(map(math.isfinite, values.values())) or values["gradient_maximum"] < 0:
            raise ValueError(f"profiles.csv line {reader.line_num}: invalid coordinate, score or gradient")
        concentration = float(row["concentration"])
        if not concentration > 0 or (law == "binomial" and concentration != math.inf):
            raise ValueError(f"profiles.csv line {reader.line_num}: invalid concentration for {law}")
        if row["converged"] not in {"true", "false"}:
            raise ValueError(f"profiles.csv line {reader.line_num}: invalid convergence flag")
        groups[key][law] = {
            **values,
            "concentration": "inf" if concentration == math.inf else concentration,
            "converged": row["converged"] == "true",
        }

    for key, pair in groups.items():
        coordinates = [tuple(fit[field] for field in REFERENCES.values()) for fit in pair.values()]
        if set(pair) != set(LAWS) or coordinates[0] != coordinates[1]:
            raise ValueError(f"profiles.csv: two laws on the same coordinates required for {key}")
    return groups


def selected_pairs(groups, *, paths=REFERENCES, all_points=False):
    for path in paths:
        reference = REFERENCES[path]
        path_pairs = {index: pair for (name, index), pair in groups.items() if name == path}
        zeros = [index for index, pair in path_pairs.items() if pair["binomial"][reference] == 0]
        if len(zeros) != 1:
            raise ValueError(f"profiles.csv: expected one {path} reference point at {reference}=0")
        reasons = defaultdict(list, {zeros[0]: [f"{reference}=0"]})
        for law in LAWS:
            best = max(pair[law]["exact_loglikelihood"] for pair in path_pairs.values())
            for index, pair in path_pairs.items():
                if pair[law]["exact_loglikelihood"] == best:
                    reasons[index].append(f"maximum_saved_{law}_score")
        for index in sorted(path_pairs if all_points else reasons):
            yield path, index, path_pairs[index], reasons.get(index, [])


def check_score_provenance(directory, run_sha, *, paths=REFERENCES, all_points=False):
    run = tomllib.loads(read_verified(directory, "run.toml", run_sha).decode("utf-8"))
    if run["training_only"] is not True:
        raise ValueError("run.toml: expected a training-only profile")
    hashes = run["output_sha256"]
    profiles = read_verified(directory, "profiles.csv", hashes["profiles.csv"])
    read_verified(directory, "training-keys.csv", hashes["training-keys.csv"])

    selected = []
    groups = pair_profiles(profiles)
    for path, index, pair, reasons in selected_pairs(groups, paths=paths, all_points=all_points):
        files = {}
        for law, fit in pair.items():
            name = f"{path}-{index}-{law}-weekly.csv"
            read_verified(directory, name, hashes[name])
            files[law] = {**fit, "weekly_file": name, "weekly_sha256": hashes[name]}
        selected.append({"path": path, "index": index, "selection_reasons": reasons, "fits": files})
    settings = (
        "commit", "screen", "target", "lag_days", "pcr_background", "history_max", "synthetic",
        "tracked_changes", "weekly_sha256", "weather_sha256",
    )
    return {
        "run_sha256": run_sha,
        **{name: run[name] for name in settings},
        "profiles_sha256": hashes["profiles.csv"],
        "training_keys_sha256": hashes["training-keys.csv"],
        "selected_pairs": selected,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path, help="run record and selected producer CSVs")
    parser.add_argument("--run-sha256", required=True, help="run.toml SHA-256 from the published report")
    args = parser.parse_args()
    try:
        receipt = check_score_provenance(args.directory, args.run_sha256)
    except (OSError, ValueError, KeyError, TypeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(receipt, indent=2, sort_keys=True, allow_nan=False))


if __name__ == "__main__":
    main()
