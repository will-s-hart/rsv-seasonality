#!/usr/bin/env python3
"""Count Japan diagnosis weeks by archived posting lag and retrospective cutoff."""

import argparse
import csv
from datetime import date, timedelta
from io import StringIO
import json
from pathlib import Path

from check_japan_preliminary_surveillance import MANIFEST, checked_bytes
from check_surveillance_sources import japan_week_dates
from check_weekly_cutoffs import RETROSPECTIVE_CUTOFFS, compare_interval, define_periods, parse_date


RAPID_PIN = "6317548a90841ea8a320fa81b523268dd8e164d3bba648c28496a74a10949496"
BULLETIN_LEDGER = MANIFEST.with_name("japan-idwr-split-bulletin-sources.csv")
BULLETIN_PIN = "d6aa1942b1c6d7de969e78ab8a85f71b93124056529c2a4568b982b8c93024c2"
REVIEW_LAGS = (7, 10, 12, 14, 17)


def read_posting_dates(path, periods, ends):
    entries = list(csv.DictReader(StringIO(checked_bytes(path, RAPID_PIN).decode("utf-8")), strict=True))
    first, _ = japan_week_dates(2013, 1)
    last, _ = japan_week_dates(2019, 52)
    expected = [(first + timedelta(days=i)).isocalendar() for i in range(0, (last - first).days + 1, 7)]
    if [row["week"] for row in entries] != [f"{key.year}-W{key.week:02d}" for key in expected]:
        raise ValueError("rapid posting ledger does not cover the exact 2013–2019 diagnosis calendar")
    for row, key in zip(entries, expected, strict=True):
        start, end = japan_week_dates(key.year, key.week)
        compiled = parse_date(row["compiled_on"])
        posted = parse_date(row["archive_posted_on"])
        if not end <= compiled <= posted:
            raise ValueError(f"{row['week']}: unexpected compilation and notice chronology")
        split = compare_interval(key.year, start, end, periods, RETROSPECTIVE_CUTOFFS[0], ends)
        yield {
            "week": row["week"],
            "diagnosis_start": start,
            "diagnosis_end": end,
            "rapid_notice_date": posted,
            "rapid_lag_days": (posted - end).days,
            "strict_period": split["strict_period"],
        }


def coverage_at_cutoff(cutoff, weeks):
    posted = [row for row in weeks if row["rapid_notice_date"] <= cutoff]
    return {
        "complete_weeks": len(weeks),
        "notice_dated_on_or_before_cutoff": len(posted),
        "latest_diagnosis_week_with_dated_notice": posted[-1]["week"],
        "later_notice_weeks": [row["week"] for row in weeks if row["rapid_notice_date"] > cutoff],
    }


def split_bulletin_dates(path, postings):
    entries = csv.DictReader(StringIO(checked_bytes(path, BULLETIN_PIN).decode("utf-8")), strict=True)
    by_week = {row["week"]: row for row in postings}
    for row in entries:
        if row["kind"] != "bulletin_pdf":
            continue
        issue = parse_date(row["printed_issue_date_local"])
        for label in row["diagnosis_scope"].split("+"):
            posting = by_week[label]
            if issue < posting["diagnosis_end"]:
                raise ValueError(f"{label}: printed issue precedes the end of the diagnosis week")
            yield {
                **posting,
                "bulletin_issue_date": issue,
                "bulletin_lag_days": (issue - posting["diagnosis_end"]).days,
            }


def report(rapid_ledger=MANIFEST, bulletin_ledger=BULLETIN_LEDGER):
    periods, ends = define_periods(*RETROSPECTIVE_CUTOFFS)
    postings = list(read_posting_dates(rapid_ledger, periods, ends))
    results = {}
    for period, _, cutoff in periods:
        current = [row for row in postings if row["strict_period"] == period]
        cumulative = [row for row in postings if row["strict_period"] and row["diagnosis_end"] <= cutoff]
        results[period] = {
            "cutoff_date": cutoff,
            "weeks_with_notice_within_days_of_diagnosis_end": {
                lag: sum(row["rapid_lag_days"] <= lag for row in current) for lag in REVIEW_LAGS
            },
            "ending_period_at_cutoff": coverage_at_cutoff(cutoff, current),
            "cumulative_at_cutoff": coverage_at_cutoff(cutoff, cumulative),
        }
    return {
        "rapid_notice_ledger_sha256": RAPID_PIN,
        "split_bulletin_ledger_sha256": BULLETIN_PIN,
        "archive_weeks": len(postings),
        "unassigned_diagnosis_weeks": [row for row in postings if row["strict_period"] is None],
        "periods": results,
        "selected_internal_boundary_editions": list(split_bulletin_dates(bulletin_ledger, postings)),
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.parse_args()
    try:
        result = report()
    except (OSError, ValueError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(result, default=date.isoformat, indent=2))


if __name__ == "__main__":
    main()
