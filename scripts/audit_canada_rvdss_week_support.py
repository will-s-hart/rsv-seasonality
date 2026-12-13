#!/usr/bin/env python3
"""Project original Ontario and Quebec RSV reporting support onto the pilot calendar."""

import argparse
import csv
from datetime import date, timedelta
from pathlib import Path
import sys

from check_pilot_weather_join import read_table
from check_weekly_cutoffs import RETROSPECTIVE_CUTOFFS, compare_interval, define_periods, parse_date


PILOTS = Path(__file__).resolve().parents[1] / "data" / "pilots"
ARCHIVES = ("canada-rvdss-library-archive", "canada-rvdss-early", "canada-rvdss")
COHORT_SHA256 = "eea96c442335da03dc5b327a451559be94a50e4cf8174f4f827095622cd49e2f"
COHORT_SIZE = {"Ontario": 8, "Quebec": 4}
FIRST_WEEK = date(2013, 1, 5)
FIRST_COHORT_WEEK = date(2015, 9, 5)
MISSING_REPORTS = {date(2013, 12, 21), date(2014, 12, 27)}
WEEKS = [FIRST_WEEK + timedelta(weeks=week) for week in range(365)]
FIELDS = ("week_start", "week_end", "strict_period", "aggregate_archive",
          "ontario_aggregate", "quebec_aggregate", "ontario_fixed_cohort", "quebec_fixed_cohort")


def read_aggregate_pairs():
    archives, support, pairs = {}, {}, {}
    fields = {"week_start", "week_end", "geography", "tests", "detections"}
    for archive in ARCHIVES:
        directory = PILOTS / archive
        rows, digest = read_table(directory / "counts.csv", fields)
        pins = {filename: pin for pin, filename in
                (line.split() for line in (directory / "SHA256SUMS").read_text().splitlines())}
        if digest != pins["counts.csv"]:
            raise ValueError(f"{archive}: counts.csv does not match its committed SHA-256")
        for row in rows:
            province = row["geography"]
            if province not in COHORT_SIZE:
                continue
            day = parse_date(row["week_end"])
            key = day, province
            if day not in WEEKS or parse_date(row["week_start"]) != day - timedelta(days=6):
                raise ValueError(f"{archive}: invalid native week {day}")
            if archives.setdefault(day, archive) != archive or key in support:
                raise ValueError(f"{archive}: overlapping archive or duplicate provincial row for {key}")
            status = row.get("count_status", "reported")
            if status == "reported":
                tests, detections = int(row["tests"]), int(row["detections"])
                if not 0 <= detections <= tests:
                    raise ValueError(f"{key}: incompatible detection and test counts")
                status = "eligible" if tests else "zero_tests"
                pairs[key] = detections, tests
            elif status not in ("row_absent", "counts_unavailable") or row["tests"] or row["detections"]:
                raise ValueError(f"{key}: invalid published count status")
            support[key] = status
    if set(WEEKS) - archives.keys() != MISSING_REPORTS:
        raise ValueError("Original archive dates differ from the two verified missing reports")
    if support.keys() != {(day, province) for day in archives for province in COHORT_SIZE}:
        raise ValueError("An available report lacks provincial support metadata")
    return archives, support, pairs


def read_aggregates():
    archives, support, _ = read_aggregate_pairs()
    return archives, support


def read_cohorts(path):
    rows, digest = read_table(path, {"week_end", "province", "selected_labels", "eligible_phac"})
    if digest != COHORT_SHA256:
        raise ValueError(f"{path.name}: use the pinned weekly PHAC contributor crosswalk")
    support = {}
    for row in rows:
        province = row["province"]
        if province not in COHORT_SIZE:
            continue
        day = parse_date(row["week_end"])
        key = day, province
        size, eligible = int(row["selected_labels"]), int(row["eligible_phac"])
        if size != COHORT_SIZE[province] or not 0 <= eligible <= size or key in support:
            raise ValueError(f"{key}: inconsistent fixed cohort size or support")
        support[key] = "eligible" if eligible == size else "incomplete_cohort"
    if support.keys() != {(day, province) for day in WEEKS if day >= FIRST_COHORT_WEEK
                         for province in COHORT_SIZE}:
        raise ValueError("Fixed cohort dates differ from the verified crosswalk window")
    return support


def audit(crosswalk):
    archives, aggregates = read_aggregates()
    cohorts = read_cohorts(crosswalk)
    periods, ends = define_periods(*RETROSPECTIVE_CUTOFFS)
    rows = []
    for day in WEEKS:
        start = day - timedelta(days=6)
        assignment = compare_interval(day.year, start, day, periods, RETROSPECTIVE_CUTOFFS[0], ends)
        rows.append((
            start, day, assignment["strict_period"] or "unassigned", archives.get(day, "missing_report"),
            *(aggregates.get((day, province), "missing_report") for province in COHORT_SIZE),
            *(cohorts.get((day, province), "outside_cohort_archive") for province in COHORT_SIZE),
        ))
    return rows


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("crosswalk", type=Path, help="pinned weekly output of check_canada_rvdss_lab_crosswalk.py")
    args = parser.parse_args()
    try:
        rows = audit(args.crosswalk)
    except (OSError, ValueError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
