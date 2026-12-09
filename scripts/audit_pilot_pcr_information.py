#!/usr/bin/env python3
"""Compare conditional log-odds information on the pilot PCR training totals."""

import argparse
from collections import Counter
import csv
from functools import cache
import json
from pathlib import Path

import numpy as np
from scipy.special import betaln, digamma, gammaln

from audit_pilot_observation_eligibility import describe_week, eligible_for_screen
from check_analysis_inputs import load_manifest
from export_pilot_target_exposure import read_staged_weeks


LOCATIONS = ("hhs1", "hhs5")
SCREENS = ("baseline", "min_100_tests")
PROBABILITIES = (0.02, 0.10, 0.20)
CONCENTRATIONS = (299, 350, None)


@cache
def log_odds_information(trials, probability, concentration):
    variance = probability * (1 - probability)
    if concentration is None:
        return trials * variance

    positives = np.arange(trials + 1)
    negatives = trials - positives
    alpha = concentration * probability
    beta = concentration * (1 - probability)
    log_choose = gammaln(trials + 1) - gammaln(positives + 1) - gammaln(negatives + 1)
    log_mass = log_choose + betaln(alpha + positives, beta + negatives) - betaln(alpha, beta)
    score = concentration * variance * (
        digamma(alpha + positives) - digamma(alpha) - digamma(beta + negatives) + digamma(beta)
    )
    return float(np.exp(log_mass) @ score**2)


def summarize_information(bundle):
    weekly_pin = load_manifest()["unresolved"]["climate"]["weekly_panel_sha256"]
    weekly = read_staged_weeks(bundle, ("count", "coverage", "source_outlier"), weekly_pin=weekly_pin)
    training = [describe_week(row) for row in weekly
                if row["strict_period"] == "train" and row["location_id"] in LOCATIONS]
    results = []
    for screen in SCREENS:
        by_location = {location: Counter() for location in LOCATIONS}
        for row in training:
            if eligible_for_screen(row, screen):
                by_location[row["location_id"]][row["denominator"]] += 1
        for probability in PROBABILITIES:
            for concentration in CONCENTRATIONS:
                totals = {
                    location: sum(
                        frequency * log_odds_information(trials, probability, concentration)
                        for trials, frequency in distribution.items()
                    )
                    for location, distribution in by_location.items()
                }
                results.append({
                    "screen": screen, "p": probability, "concentration": concentration,
                    "weekly_totals": {
                        location: distribution.total() for location, distribution in by_location.items()
                    },
                    "reported_tests": {
                        location: sum(distribution.elements())
                        for location, distribution in by_location.items()
                    },
                    "information": totals, "region5_share": totals["hhs5"] / sum(totals.values()),
                })
    return {"weekly_sha256": weekly_pin, "results": results}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="directory produced by stage_first_panel.py")
    args = parser.parse_args()
    try:
        receipt = summarize_information(args.bundle)
    except (OSError, ValueError, TypeError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(receipt, sort_keys=True, separators=(",", ":")))


if __name__ == "__main__":
    main()
