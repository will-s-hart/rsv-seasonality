#!/usr/bin/env python3
"""Check calendar transport within countries on earlier pilot training weeks."""

import argparse
from datetime import date, timedelta
import json
from pathlib import Path
import platform
import subprocess

import numpy as np
import scipy
from scipy.optimize import minimize_scalar

from audit_pilot_reporting_dispersion import (
    HARMONICS, SHAPES, calendar_design, count_models, fit_calendar, predict, training_rows, write_rows,
)
from check_surveillance_sources import load_pins


DONORS = {"JP-01": "JP-47", "JP-47": "JP-01", "hhs1": "hhs5", "hhs5": "hhs1"}
CHECK_YEARS = (2015, 2016)
OFFSETS = np.linspace(-4, 4, 81)


def fit_offset(score):
    scores = np.array([score(offset) for offset in OFFSETS])
    best = int(np.argmax(scores))
    if not np.isfinite(scores).all() or best in (0, len(OFFSETS) - 1):
        raise ValueError("target offset is nonfinite or outside the diagnostic bracket")
    fit = minimize_scalar(lambda value: -score(value), method="bounded",
                          bounds=(OFFSETS[best - 1], OFFSETS[best + 1]),
                          options={"xatol": 1e-10})
    if not fit.success or not np.isfinite(fit.fun) or -fit.fun + 1e-9 < scores[best]:
        raise RuntimeError("target offset fit did not reproduce the grid maximum")
    return fit.x


def compare_target(target, target_rows, donor_rows):
    starts, observed, exposure = zip(*target_rows)
    donor_starts, donor_observed, donor_exposure = zip(*donor_rows)
    if starts != donor_starts:
        raise ValueError(f"{target}: donor and target trial weeks disagree")
    observed, exposure = np.array(observed), np.array(exposure)
    donor_observed, donor_exposure = np.array(donor_observed), np.array(donor_exposure)
    japan = target.startswith("JP-")
    ends = [start + timedelta(days=6) for start in starts]
    summaries, details = [], []
    for harmonics in HARMONICS:
        _, design = calendar_design(starts, harmonics)
        for year in CHECK_YEARS:
            opening, cutoff = date(year, 1, 1), date(year, 12, 31)
            fit_weeks = np.array([end < opening for end in ends])
            score_weeks = np.array([start >= opening and end <= cutoff for start, end in zip(starts, ends)])
            donor_counts, donor_denom = donor_observed[fit_weeks], donor_exposure[fit_weeks]
            coefficients = fit_calendar(design[fit_weeks], donor_counts, donor_denom, japan)
            donor_values = predict(design[fit_weeks], donor_denom, coefficients, japan)
            shape_scores = [count_models(donor_values, donor_denom, japan, shape)[1].logpmf(donor_counts).sum()
                            for shape in SHAPES]
            shape = SHAPES[np.argmax(shape_scores)]

            def fitted_distribution(mask, offset):
                adjusted = coefficients.copy()
                adjusted[0] += offset
                values = predict(design[mask], exposure[mask], adjusted, japan)
                return count_models(values, exposure[mask], japan, shape)[1], values

            def prior_log_score(offset):
                distribution, _ = fitted_distribution(fit_weeks, offset)
                return distribution.logpmf(observed[fit_weeks]).sum()

            shift = fit_offset(prior_log_score)
            blind, blind_values = fitted_distribution(score_weeks, 0)
            calibrated, calibrated_values = fitted_distribution(score_weeks, shift)
            blind_log = blind.logpmf(observed[score_weeks])
            calibrated_log = calibrated.logpmf(observed[score_weeks])
            if not np.isfinite([blind_log, calibrated_log]).all():
                raise RuntimeError(f"{target}: nonfinite calendar scores in {year}")
            summaries.append({
                "target": target, "donor": DONORS[target], "harmonics": harmonics, "year": year,
                "fit_weeks": int(fit_weeks.sum()), "score_weeks": int(score_weeks.sum()),
                "donor_shape": shape, "target_multiplier": np.exp(shift),
                "blind_log_score": blind_log.sum(), "calibrated_log_score": calibrated_log.sum(),
                "calibrated_minus_blind_per_week": np.mean(calibrated_log - blind_log),
            })
            for index, row in enumerate(np.flatnonzero(score_weeks)):
                details.append({
                    "target": target, "harmonics": harmonics, "year": year,
                    "week_start": starts[row], "week_end": ends[row], "count": observed[row],
                    "denominator": exposure[row], "blind_mean_or_probability": blind_values[index],
                    "calibrated_mean_or_probability": calibrated_values[index],
                    "blind_log_score": blind_log[index], "calibrated_log_score": calibrated_log[index],
                })
    return summaries, details


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("surveillance", type=Path, help="directory of the pinned surveillance files")
    parser.add_argument("--output", type=Path, required=True, help="new ignored results directory")
    args = parser.parse_args()
    rows = training_rows(args.surveillance)
    summaries, details = [], []
    for target, donor in DONORS.items():
        result, weekly = compare_target(target, rows[target], rows[donor])
        summaries.extend(result)
        details.extend(weekly)
    args.output.mkdir()
    write_rows(args.output / "fold_scores.csv", summaries)
    write_rows(args.output / "weekly_replay.csv", details)
    (args.output / "run.json").write_text(json.dumps({
        "commit": subprocess.check_output(["git", "rev-parse", "HEAD"], text=True).strip(),
        "python": platform.python_version(), "scipy": scipy.__version__, "numpy": np.__version__,
        "source_sha256": load_pins(), "check_years": CHECK_YEARS, "harmonics": HARMONICS,
        "shape_grid": SHAPES.tolist(), "target_offset_grid": OFFSETS.tolist(),
    }, indent=2, sort_keys=True) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
