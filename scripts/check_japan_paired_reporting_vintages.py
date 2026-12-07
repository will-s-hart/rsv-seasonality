#!/usr/bin/env python3
"""Pair archived RSV notifications with their archived pediatric site denominators."""

import argparse
import csv
from collections import defaultdict
from datetime import date
from hashlib import sha256
from io import StringIO
from pathlib import Path
import sys
from typing import NamedTuple

import check_surveillance_sources as audit
from check_weekly_cutoffs import RETROSPECTIVE_CUTOFFS, compare_interval, define_periods
from export_weekly_observations import nesid_observations


ARCHIVE_MANIFEST_SHA256 = "6317548a90841ea8a320fa81b523268dd8e164d3bba648c28496a74a10949496"
SITE_REPLAY_SHA256 = "d0a128ad5b09f3756df9d49a633cc9ec52feff03159decfef15fcba09d527b0a"
PILOT_CODES = ("01", "47")
ARCHIVE_AREAS = ["総数", *(label.split("(")[0] for label in audit.NESID_AREAS[1:])]


class PairedWeek(NamedTuple):
    prefecture_code: str
    week: str
    diagnosis_start: date
    diagnosis_end: date
    archive_compiled_on: date
    archive_posted_on: date
    strict_period: str | None
    strict_status: str
    posted_after_period_end: bool | None
    archived_cases: int
    archived_sites_min: int
    archived_sites_max: int
    final_cases: int
    final_sites: int


def checked_bytes(path, expected):
    data = path.read_bytes()
    audit.require(sha256(data).hexdigest() == expected, f"{path.name}: SHA-256 mismatch")
    return data


def pinned_table(path, expected):
    return csv.DictReader(StringIO(checked_bytes(path, expected).decode("utf-8"), newline=""))


def archived_counts(path, expected):
    data = checked_bytes(path, expected).decode("cp932")
    rows = list(csv.reader(StringIO(data, newline="")))
    column = rows[2].index(audit.RSV)
    audit.require(rows[3][column:column + 2] == ["報告", "定当"], f"{path.name}: wrong RSV columns")
    areas = [row for row in rows[4:] if any(row)]
    audit.require([row[0] for row in areas] == ARCHIVE_AREAS, f"{path.name}: wrong area labels")
    counts = [0 if row[column] == "-" else int(row[column]) for row in areas]
    audit.require(min(counts) >= 0 and counts[0] == sum(counts[1:]), f"{path.name}: invalid RSV totals")
    return counts


def paired_weeks(preliminary_dir, final_dir, manifest, site_replay):
    entries = list(pinned_table(manifest, ARCHIVE_MANIFEST_SHA256))
    sites = {
        (row["week"], row["prefecture_code"]): row
        for row in pinned_table(site_replay, SITE_REPLAY_SHA256)
        if row["prefecture_code"] in PILOT_CODES
    }
    audit.verify_inputs(final_dir)
    final = {}
    for row in nesid_observations(final_dir):
        if row.region_id in PILOT_CODES:
            key = f"{row.source_week_year}-W{row.week_end.isocalendar().week:02d}"
            final[key, row.region_id] = row
    expected_keys = {(entry["week"], code) for entry in entries for code in PILOT_CODES}
    audit.require(final.keys() == sites.keys() == expected_keys, "archived and final pilot keys differ")

    window_start = RETROSPECTIVE_CUTOFFS[0]
    periods, period_ends = define_periods(*RETROSPECTIVE_CUTOFFS)
    last_day = {period: end for period, _, end in periods}
    for entry in entries:
        week = entry["week"]
        counts = archived_counts(preliminary_dir / f"{week}.csv", entry["csv_sha256"])
        compiled = date.fromisoformat(entry["compiled_on"])
        posted = date.fromisoformat(entry["archive_posted_on"])
        for code in PILOT_CODES:
            observed = final[week, code]
            site = sites[week, code]
            dates = tuple(date.fromisoformat(site[field]) for field in (
                "diagnosis_start", "diagnosis_end", "compiled", "archive_posted",
            ))
            audit.require(dates == (observed.week_start, observed.week_end, compiled, posted),
                          f"{week}/{code}: vintage or diagnosis dates differ")
            low, high = int(site["archived_sites_min"]), int(site["archived_sites_max"])
            audit.require(0 < low <= high and int(site["final_sites"]) == observed.denominator,
                          f"{week}/{code}: site counts disagree")
            assignment = compare_interval(observed.source_week_year, observed.week_start,
                                          observed.week_end, periods, window_start, period_ends)
            period = assignment["strict_period"]
            late = None if period is None else posted > last_day[period]
            yield PairedWeek(code, week, observed.week_start, observed.week_end, compiled, posted,
                             period, assignment["strict_status"], late, counts[int(code)], low, high,
                             observed.count, observed.denominator)


SUMMARY_COLUMNS = (
    "prefecture_code", "strict_period", "weeks", "archived_cases", "final_cases",
    "archived_sites_min", "archived_sites_max", "final_sites", "archived_rate_min_per_100",
    "archived_rate_max_per_100", "archived_cases_final_sites_per_100", "final_rate_per_100",
    "changed_notification_weeks", "final_sites_outside_archive_interval_weeks", "late_posting_weeks",
)


def summarize(rows):
    groups = defaultdict(list)
    for row in rows:
        groups[row.prefecture_code, row.strict_period or "unassigned"].append(row)
    for (code, period), weeks in sorted(groups.items()):
        archived = sum(row.archived_cases for row in weeks)
        final = sum(row.final_cases for row in weeks)
        low = sum(row.archived_sites_min for row in weeks)
        high = sum(row.archived_sites_max for row in weeks)
        sites = sum(row.final_sites for row in weeks)
        yield (code, period, len(weeks), archived, final, low, high, sites,
               100 * archived / high, 100 * archived / low, 100 * archived / sites, 100 * final / sites,
               sum(row.archived_cases != row.final_cases for row in weeks),
               sum(not row.archived_sites_min <= row.final_sites <= row.archived_sites_max for row in weeks),
               None if period == "unassigned" else sum(row.posted_after_period_end for row in weeks))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("preliminary_dir", type=Path, help="pinned weekly preliminary IDWR CSVs")
    parser.add_argument("final_dir", type=Path, help="pinned final surveillance inputs")
    parser.add_argument("archive_manifest", type=Path, help="pinned preliminary archive manifest from PR 56")
    parser.add_argument("site_replay", type=Path, help="pinned site replay CSV from PR 94")
    parser.add_argument("--summary", action="store_true", help="summarize matched weeks by period")
    args = parser.parse_args()
    rows = list(paired_weeks(args.preliminary_dir, args.final_dir, args.archive_manifest, args.site_replay))
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(SUMMARY_COLUMNS if args.summary else PairedWeek._fields)
    writer.writerows(summarize(rows) if args.summary else rows)


if __name__ == "__main__":
    main()
