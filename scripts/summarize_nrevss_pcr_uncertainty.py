#!/usr/bin/env python3
"""Check binomial uncertainty for annual aggregate NREVSS PCR positivity."""

import argparse
from collections import defaultdict
import csv
from math import fsum, sqrt
from pathlib import Path
import sys

import check_surveillance_sources as audit
from summarize_nrevss_assays import decimal, load_pinned_groups
from summarize_nrevss_weighting import calendar_weeks, eligible


MIN_TESTS = 100
LAGS = (0, 3, 7)


def annual_supports(groups, years, regions):
    baseline = {}
    screened = {}
    for year in years:
        baseline[year] = cells = {}
        for ordinal, saturday in enumerate(calendar_weeks(year)):
            for region in regions:
                row = groups["PCR", region].get(saturday)
                if eligible(row):
                    cells[region, ordinal] = row
        screened[year] = {key: row for key, row in cells.items()
                          if row[1] >= MIN_TESTS and not row[2]}

    matched = set.intersection(*(set(cells) for cells in baseline.values()))
    matched_screened = set.intersection(*(set(cells) for cells in screened.values()))
    for year, cells in baseline.items():
        yield year, {
            "baseline": cells,
            "matched_calendar": {key: row for key, row in cells.items() if key in matched},
            "screened": screened[year],
            "matched_screened": {key: row for key, row in cells.items() if key in matched_screened},
        }


def region_totals(cells):
    positives = defaultdict(int)
    tests = defaultdict(int)
    for (region, _), (positive, count, _) in cells.items():
        positives[region] += positive
        tests[region] += count
    return positives, tests


def allocation_dispersion(cells, block_weeks):
    """Pearson allocation score with the exact finite-population correction."""
    blocks = defaultdict(list)
    for (region, ordinal), (positive, tests, _) in cells.items():
        blocks[region, ordinal // block_weeks].append((positive, tests))

    contributions = []
    degrees = 0
    for rows in blocks.values():
        positives = sum(positive for positive, _ in rows)
        tests = sum(count for _, count in rows)
        if len(rows) < 2 or positives in (0, tests):
            continue
        rate = positives / tests
        scale = rate * (1 - rate) * tests / (tests - 1)
        contributions.append(fsum((positive - count * rate) ** 2 / (count * scale)
                                   for positive, count in rows))
        degrees += len(rows) - 1
    return (fsum(contributions) / degrees if degrees else None), degrees


def bartlett_se(scores, lag):
    variance = fsum(score ** 2 for score in scores)
    for offset in range(1, lag + 1):
        covariance = fsum(a * b for a, b in zip(scores, scores[offset:]))
        variance += 2 * (1 - offset / (lag + 1)) * covariance
    return sqrt(max(0, variance))


def summarize(cells, week_count, reference):
    region_positives, region_tests = region_totals(cells)
    audit.require(region_tests.keys() == reference.keys(), "Annual support must retain every region")
    detections = sum(region_positives.values())
    tests = sum(region_tests.values())
    pooled = detections / tests
    rates = {region: region_positives[region] / region_tests[region] for region in reference}
    fixed = fsum(weight * rates[region] for region, weight in reference.items())
    pooled_scores = [0.0] * week_count
    fixed_scores = [0.0] * week_count
    for (region, ordinal), (positive, count, _) in cells.items():
        pooled_scores[ordinal] += (positive - pooled * count) / tests
        fixed_scores[ordinal] += (reference[region] * (positive - rates[region] * count)
                                  / region_tests[region])

    output = {
        "retained_rows": len(cells),
        "retained_weeks": len({ordinal for _, ordinal in cells}),
        "retained_flagged_rows": sum(row[2] for row in cells.values()),
        "retained_tests": tests,
        "pooled_pct": 100 * pooled,
        "fixed_region_mix_pct": 100 * fixed,
        "fixed_minus_pooled_pp": 100 * (fixed - pooled),
        "pooled_binomial_se_pp": 100 * sqrt(pooled * (1 - pooled) / tests),
        "fixed_binomial_se_pp": 100 * sqrt(fsum(
            weight ** 2 * rates[region] * (1 - rates[region]) / region_tests[region]
            for region, weight in reference.items())),
    }
    for width in (2, 4):
        dispersion, degrees = allocation_dispersion(cells, width)
        output[f"allocation_{width}wk_q_per_df"] = dispersion
        output[f"allocation_{width}wk_df"] = degrees
    for lag in LAGS:
        output[f"pooled_hac_lag{lag}_se_pp"] = 100 * bartlett_se(pooled_scores, lag)
        output[f"fixed_hac_lag{lag}_se_pp"] = 100 * bartlett_se(fixed_scores, lag)
    return output


def annual_summaries(groups, years, regions):
    by_year = dict(annual_supports(groups, years, regions))
    yearly_shares = []
    for supports in by_year.values():
        _, region_tests = region_totals(supports["baseline"])
        total = sum(region_tests.values())
        yearly_shares.append({region: region_tests[region] / total for region in regions})
    reference = {region: fsum(shares[region] for shares in yearly_shares) / len(by_year)
                 for region in regions}

    for year, supports in by_year.items():
        baseline_tests = sum(row[1] for row in supports["baseline"].values())
        for name, cells in supports.items():
            summary = summarize(cells, len(calendar_weeks(year)), reference)
            yield {
                "calendar_year": year,
                "support": name,
                **summary,
                "baseline_tests_retained_pct": 100 * summary["retained_tests"] / baseline_tests,
            }


def write_summary(path, output):
    groups, _ = load_pinned_groups(path)
    summaries = list(annual_summaries(groups, audit.YEARS, audit.HHS_REGIONS))
    writer = csv.DictWriter(output, fieldnames=summaries[0], lineterminator="\n")
    writer.writeheader()
    for summary in summaries:
        writer.writerow({key: decimal(value) if isinstance(value, float) else value
                         for key, value in summary.items()})


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("csv", type=Path, help="original nrevss.csv matching the repository SHA-256 pin")
    args = parser.parse_args()
    try:
        write_summary(args.csv, sys.stdout)
    except (OSError, ValueError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")


if __name__ == "__main__":
    main()
