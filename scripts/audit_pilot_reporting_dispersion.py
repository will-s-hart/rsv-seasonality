#!/usr/bin/env python3
"""Compare weekly count dispersion on the four RSV pilot training series."""

import argparse
import csv
from datetime import date, timedelta
from io import StringIO
import json
from pathlib import Path
import platform
import subprocess

import numpy as np
import scipy
from scipy.optimize import minimize
from scipy.special import expit
from scipy.stats import betabinom, binom, nbinom, poisson

import check_surveillance_sources as surveillance
from export_weekly_observations import write_observations


PILOT_LOCATIONS = {
    ("NESID", "01"): "JP-01",
    ("NESID", "47"): "JP-47",
    ("NREVSS:52kb-ccu2", "1"): "hhs1",
    ("NREVSS:52kb-ccu2", "5"): "hhs5",
}
TRAIN_YEARS = (2013, 2014, 2015, 2016)
HARMONICS = (2, 4)
SHAPES = np.geomspace(0.1, 100_000, 49)


def training_rows(directory):
    with StringIO(newline="") as source:
        write_observations(directory, source, panel_regions={1, 5})
        source.seek(0)
        by_location = {name: [] for name in PILOT_LOCATIONS.values()}
        for row in csv.DictReader(source):
            location = PILOT_LOCATIONS.get((row["source_id"], row["region_id"]))
            if location is None or row["strict_period"] != "train":
                continue
            first = date.fromisoformat(row["week_start"])
            last = date.fromisoformat(row["week_end"])
            count, denominator = int(row["count"]), int(row["denominator"])
            if not (
                date(2013, 1, 1) <= first <= last <= date(2016, 12, 31)
                and (last - first).days == 6 and count >= 0 and denominator > 0
                and (location.startswith("JP-") or count <= denominator)
            ):
                raise ValueError(f"invalid training observation for {location} on {first}")
            by_location[location].append((first, count, denominator))
    for location, rows in by_location.items():
        rows.sort()
        expected = 207 if location.startswith("JP-") else 208
        if len(rows) != expected or len({row[0] for row in rows}) != expected:
            raise ValueError(f"unexpected training week support for {location}")
    return by_location


def calendar_design(week_starts, harmonics):
    midpoints = [start + timedelta(days=3) for start in week_starts]
    years = np.array([center.year for center in midpoints])
    phase = 2 * np.pi * np.array([
        (center - date(center.year, 1, 1)).days
        / (date(center.year + 1, 1, 1) - date(center.year, 1, 1)).days
        for center in midpoints
    ])
    columns = [np.ones_like(phase)]
    for harmonic in range(1, harmonics + 1):
        columns.extend((np.cos(harmonic * phase), np.sin(harmonic * phase)))
    return years, np.column_stack(columns)


def fit_calendar(design, count, denominator, japan):
    rate = count.sum() / denominator.sum()
    initial = np.zeros(design.shape[1])
    initial[0] = np.log(rate) if japan else np.log(rate / (1 - rate))

    def objective(coefficients):
        link = design @ coefficients
        if japan:
            mean = denominator * np.exp(link)
            loss = mean - count * link
        else:
            mean = denominator * expit(link)
            loss = denominator * np.logaddexp(0, link) - count * link
        normalizer = denominator.sum()
        return loss.sum() / normalizer, (design.T @ (mean - count)) / normalizer

    fit = minimize(objective, initial, method="L-BFGS-B", jac=True,
                   options={"ftol": 1e-14, "gtol": 1e-10, "maxiter": 2000})
    if not fit.success or np.max(np.abs(fit.jac)) > 1e-7:
        raise RuntimeError(f"calendar mean fit did not converge: {fit.message}")
    return fit.x


def predict(design, denominator, coefficients, japan):
    link = design @ coefficients
    return denominator * np.exp(link) if japan else expit(link)


def count_models(predicted, denominator, japan, shape):
    if japan:
        return poisson(predicted), nbinom(shape, shape / (shape + predicted))
    return binom(denominator, predicted), betabinom(denominator, shape * predicted,
                                                   shape * (1 - predicted))


def audit_location(location, rows):
    dates, counts, denominators = zip(*rows)
    counts, denominators = np.array(counts), np.array(denominators)
    japan = location.startswith("JP-")
    summaries, replay = [], []
    for harmonics in HARMONICS:
        years, design = calendar_design(dates, harmonics)
        for held_year in TRAIN_YEARS:
            held = years == held_year
            train_design, train_count, train_denominator = design[~held], counts[~held], denominators[~held]
            held_design, held_count, held_denominator = design[held], counts[held], denominators[held]
            coefficients = fit_calendar(train_design, train_count, train_denominator, japan)
            train_prediction = predict(train_design, train_denominator, coefficients, japan)
            train_scores = [
                count_models(train_prediction, train_denominator, japan, shape)[1].logpmf(train_count).sum()
                for shape in SHAPES
            ]
            if not np.isfinite(train_scores).all():
                raise RuntimeError(f"nonfinite training score for {location} excluding {held_year}")
            best = int(np.argmax(train_scores))
            shape = SHAPES[best]
            held_prediction = predict(held_design, held_denominator, coefficients, japan)
            baseline, dispersed = count_models(held_prediction, held_denominator, japan, shape)
            base_log = baseline.logpmf(held_count)
            disp_log = dispersed.logpmf(held_count)
            base_low, base_high = baseline.ppf(0.025), baseline.ppf(0.975)
            disp_low, disp_high = dispersed.ppf(0.025), dispersed.ppf(0.975)
            base_inside = (base_low <= held_count) & (held_count <= base_high)
            disp_inside = (disp_low <= held_count) & (held_count <= disp_high)
            if not np.isfinite([base_log, disp_log, base_low, base_high, disp_low, disp_high]).all():
                raise RuntimeError(f"nonfinite held score or interval for {location} in {held_year}")
            summaries.append({
                "location": location, "harmonics": harmonics, "held_year": held_year,
                "fitted_weeks": len(train_count), "held_weeks": len(held_count),
                "shape": shape, "shape_on_grid_boundary": best in (0, len(SHAPES) - 1),
                "baseline_log_score": base_log.sum(), "dispersed_log_score": disp_log.sum(),
                "baseline_covered": int(base_inside.sum()), "dispersed_covered": int(disp_inside.sum()),
            })
            for index, start in enumerate(np.array(dates)[held]):
                replay.append({
                    "location": location, "harmonics": harmonics, "held_year": held_year,
                    "week_start": start.isoformat(), "count": int(held_count[index]),
                    "denominator": int(held_denominator[index]), "prediction": held_prediction[index],
                    "shape": shape, "baseline_log_score": base_log[index],
                    "dispersed_log_score": disp_log[index], "baseline_lower": int(base_low[index]),
                    "baseline_upper": int(base_high[index]), "dispersed_lower": int(disp_low[index]),
                    "dispersed_upper": int(disp_high[index]),
                })
    return summaries, replay


def write_rows(path, rows):
    with path.open("w", encoding="utf-8", newline="") as output:
        writer = csv.DictWriter(output, fieldnames=list(rows[0]), lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("surveillance", type=Path, help="directory of the pinned NESID and NREVSS inputs")
    parser.add_argument("--output", type=Path, required=True, help="new ignored results directory")
    args = parser.parse_args()
    commit = subprocess.check_output(["git", "rev-parse", "HEAD"], text=True).strip()
    dirty = bool(subprocess.check_output(["git", "status", "--porcelain", "--untracked-files=no"]))
    summaries, replay = [], []
    for location, rows in training_rows(args.surveillance).items():
        location_summary, location_replay = audit_location(location, rows)
        summaries.extend(location_summary)
        replay.extend(location_replay)
    output = args.output
    output.mkdir(parents=True)
    write_rows(output / "fold_scores.csv", summaries)
    write_rows(output / "weekly_replay.csv", replay)
    (output / "run.json").write_text(json.dumps({
        "commit": commit, "tracked_changes_at_start": dirty,
        "python": platform.python_version(), "numpy": np.__version__, "scipy": scipy.__version__,
        "source_sha256": surveillance.load_pins(), "train_years": TRAIN_YEARS,
        "harmonics": HARMONICS, "shape_grid": SHAPES.tolist(),
    }, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    print(f"Wrote {len(summaries)} fold scores and {len(replay)} weekly rows to {output}")


if __name__ == "__main__":
    main()
