"""Validate the Julia export before profiling synthetic opening trajectories."""

import csv
from itertools import product
import math
import tomllib


LOCATIONS = ("us_northeast_synthetic", "us_midwest_synthetic")
WEIGHT_PAIRS = ((-0.125, -0.125), (-0.25, 0.0), (0.0, -0.25))
OPENING_STATES = {
    "reference": ((0.45, 1e-5),),
    "native_fit": tuple(product((value / 10 for value in range(2, 10)), (1e-6, 1e-5, 1e-4, 1e-3, 5e-3))),
}
GROUP_FIELDS = ("location", "temperature_weight", "joint_weight", "opening_rule")
STATE_FIELDS = ("susceptible_fraction", "prehistory_daily_fraction", "intercept", "tuning_daily_rmse")
TRAIN_WEEKS, TUNE_WEEKS = 208, 52


def read_weeks(path):
    groups = {}
    with path.open(newline="") as source:
        for row in csv.DictReader(source):
            positives, tests = int(row["positives"]), int(row["tests"])
            if not tests > 0 or not 0 <= positives <= tests:
                raise ValueError(f"invalid synthetic observation on {row['week_start']}")
            groups.setdefault(row["location"], []).append((row["week_start"], row["split"], positives, tests))
    if groups.keys() != set(LOCATIONS):
        raise ValueError("expected the two synthetic US locations")
    for location, rows in groups.items():
        dates, splits, _, _ = zip(*rows)
        if list(dates) != sorted(set(dates)) or splits != ("train",) * TRAIN_WEEKS + ("tune",) * TUNE_WEEKS:
            raise ValueError(f"expected 208 training and 52 tuning weeks in order for {location}")
    return groups


def read_grid_controls(path, seed):
    with path.open("rb") as source:
        controls = tomllib.load(source)
    values = controls.get("intercept_grid")
    if (controls.get("synthetic") is not True or not isinstance(values, list) or len(values) < 2
            or any(type(value) not in (float, int) or not math.isfinite(value) for value in values)):
        raise ValueError(f"{path}: expected synthetic run controls with a finite intercept grid")
    # Julia's write_csv uses %.10g for trajectory values.
    intercepts = tuple(float(format(value, ".10g")) for value in values)
    if list(intercepts) != sorted(set(intercepts)):
        raise ValueError(f"{path}: intercept grid must have distinct increasing exported values")
    if "seed_weight_pairs" not in controls:
        return intercepts, WEIGHT_PAIRS
    declared = controls["seed_weight_pairs"]
    weights = declared.get(seed) if isinstance(declared, dict) else None
    if (not isinstance(weights, list) or len(weights) != 23
            or any(not isinstance(pair, list) or len(pair) != 2
                   or any(type(value) not in (float, int) or not math.isfinite(value) for value in pair)
                   for pair in weights)):
        raise ValueError(f"{path}: expected 23 finite readout pairs for seed {seed}")
    pairs = tuple(tuple(float(format(value, ".10g")) for value in pair) for pair in weights)
    if len(set(pairs)) != len(pairs) or not set(WEIGHT_PAIRS).issubset(pairs):
        raise ValueError(f"{path}: readout pairs must be distinct and include the three equal-sum pairs")
    return intercepts, pairs


def read_grid(path, weeks, intercepts, weight_pairs=WEIGHT_PAIRS):
    """Return groups after every expected state–intercept tuple has been seen once."""
    expected_states = {rule: {(*state, intercept) for state in states for intercept in intercepts}
                       for rule, states in OPENING_STATES.items()}
    expected_groups = {(*pair, rule) for pair, rule in product(weight_pairs, OPENING_STATES)}
    groups = {}
    labels = GROUP_FIELDS + STATE_FIELDS
    with path.open(newline="") as source:
        reader = csv.reader(source)
        header = tuple(next(reader, ()))
        dates = header[len(labels):]
        if header[:len(labels)] != labels:
            raise ValueError("unexpected trajectory metadata columns")
        if any(tuple(row[0] for row in rows) != dates for rows in weeks.values()):
            raise ValueError("trajectory columns must match the training and tuning week dates")
        for row in reader:
            if len(row) != len(header):
                raise ValueError(f"{path}:{reader.line_num}: incomplete trajectory row")
            location, temperature, joint, rule = row[:len(GROUP_FIELDS)]
            configuration = (float(temperature), float(joint), rule)
            key = (location, *configuration)
            if location not in weeks or configuration not in expected_groups:
                raise ValueError(f"unexpected trajectory group {key}")
            label, entries = groups.setdefault(key, (tuple(row[:len(GROUP_FIELDS)]), {}))
            state = tuple(map(float, row[len(GROUP_FIELDS):len(GROUP_FIELDS) + 3]))
            if label != tuple(row[:len(GROUP_FIELDS)]) or state not in expected_states[rule] or state in entries:
                raise ValueError(f"unexpected or duplicate state–intercept {state} for {key}")
            entries[state] = row[len(GROUP_FIELDS):]
    for location, (temperature, joint), rule in product(LOCATIONS, weight_pairs, OPENING_STATES):
        group = (location, temperature, joint, rule)
        _, entries = groups.get(group, (None, {}))
        missing = len(expected_states[rule]) - len(entries)
        if missing:
            raise ValueError(f"{group}: missing {missing} expected state–intercept rows")
    return [(label, list(entries.values())) for label, entries in groups.values()]
