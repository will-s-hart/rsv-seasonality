#!/usr/bin/env python3
"""Compare historical NREVSS testing volumes around US holidays."""

import argparse
from calendar import SATURDAY, THURSDAY
import csv
from datetime import date, timedelta
from fractions import Fraction
from pathlib import Path
from statistics import median, quantiles
import sys

import check_surveillance_sources as audit
from summarize_nrevss_assays import decimal, load_pinned_groups


WEEK = timedelta(days=7)
REGION_SETS = {"all": audit.HHS_REGIONS, "1_2_5": (1, 2, 5)}
REFERENCES = ("both", "before", "after")
MEASURES = ("total_tests", "negative_tests")


def saturday(day):
    return day + timedelta(days=(SATURDAY - day.weekday()) % 7)


def holiday_windows():
    reporting_weeks = audit.nrevss_week_ends()
    first, last = reporting_weeks[0], reporting_weeks[-1]
    windows = {"thanksgiving": [], "year_end": []}
    for year in audit.YEARS:
        nov1 = date(year, 11, 1)
        first_thursday = nov1 + timedelta(days=(THURSDAY - nov1.weekday()) % 7)
        thanksgiving = saturday(first_thursday + 3 * WEEK)
        christmas = saturday(date(year, 12, 25))
        new_year = saturday(date(year + 1, 1, 1))
        candidates = {
            "thanksgiving": ((thanksgiving - WEEK,), (thanksgiving,), (thanksgiving + WEEK,)),
            "year_end": (
                (christmas - 2 * WEEK, christmas - WEEK),
                (christmas, new_year),
                (new_year + WEEK, new_year + 2 * WEEK),
            ),
        }
        for name, (before, holiday, after) in candidates.items():
            if first <= before[0] and after[-1] <= last:
                windows[name].append((before, holiday, after))
    return windows


def window_counts(groups, method, regions, windows):
    complete = []
    absent, zero_tests = 0, 0
    for region in regions:
        source = groups[method, region]
        for before, holiday, after in windows:
            days = before + holiday + after
            rows = [source.get(day) for day in days]
            if any(row is None for row in rows):
                absent += 1
            elif any(tests == 0 for _, tests, _ in rows):
                zero_tests += 1
            else:
                before_rows = rows[:len(before)]
                after_rows = rows[-len(after):]
                complete.append((before_rows, rows[len(before):-len(after)], after_rows))
    return complete, absent, zero_tests


def differences(windows, measure, reference):
    changes, unflagged = [], []
    negative_only = measure == "negative_tests"
    for before, holiday, after in windows:
        controls = {"both": before + after, "before": before, "after": after}[reference]
        window_total = sum(tests - (positive if negative_only else 0)
                           for positive, tests, _ in holiday)
        control_total = sum(tests - (positive if negative_only else 0)
                            for positive, tests, _ in controls)
        if control_total:
            difference = 100 * (Fraction(window_total * len(controls), control_total * len(holiday)) - 1)
            changes.append(difference)
            if not any(flag for _, _, flag in before + holiday + after):
                unflagged.append(difference)
    return changes, unflagged


def summaries(groups):
    windows_by_name = holiday_windows()
    for method in audit.NREVSS_METHODS:
        for name, windows in windows_by_name.items():
            for region_set, regions in REGION_SETS.items():
                complete, absent, zero_tests = window_counts(groups, method, regions, windows)
                for measure in MEASURES:
                    for reference in REFERENCES:
                        changes, unflagged = differences(complete, measure, reference)
                        q25, q50, q75 = (None, None, None)
                        if len(changes) > 1:
                            q25, q50, q75 = quantiles(changes, n=4, method="inclusive")
                        elif changes:
                            q25 = q50 = q75 = changes[0]
                        yield {
                            "method": method, "holiday_window": name, "region_set": region_set,
                            "measure": measure, "reference": reference,
                            "expected_region_years": len(regions) * len(windows),
                            "absent_region_years": absent, "zero_test_region_years": zero_tests,
                            "zero_reference_region_years": len(complete) - len(changes),
                            "retained_region_years": len(changes),
                            "lower_region_years": sum(value < 0 for value in changes),
                            "change_pct_q25": q25, "change_pct_median": q50, "change_pct_q75": q75,
                            "unflagged_region_years": len(unflagged),
                            "unflagged_change_pct_median": median(unflagged) if unflagged else None,
                        }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("csv", type=Path, help="historical nrevss.csv matching the project SHA-256 pin")
    args = parser.parse_args()
    try:
        groups, _ = load_pinned_groups(args.csv)
        results = list(summaries(groups))
        writer = csv.DictWriter(sys.stdout, fieldnames=results[0], lineterminator="\n")
        writer.writeheader()
        for result in results:
            writer.writerow({key: decimal(value) if isinstance(value, Fraction) else value
                             for key, value in result.items()})
    except (OSError, ValueError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")


if __name__ == "__main__":
    main()
