#!/usr/bin/env python3
"""Compare the pinned Delphi RVDSS issue rows with the original PHAC weekly counts."""

import argparse
import csv
from datetime import date, datetime, timedelta
from decimal import Decimal
from hashlib import sha256
from io import StringIO
import json
from pathlib import Path
import sys


WINDOWS = {
    "201335-201352": "aebcb67c4c15aa1f635cc22fefff874213be8f2b238e1d3058376aab7de063fd",
    "201401-201453": "aebcb67c4c15aa1f635cc22fefff874213be8f2b238e1d3058376aab7de063fd",
    "201501-201535": "7ef043005302fc0ca3a57ed7067611a5d8c779073e6c448c0349b5dce089e600",
    "201536-201552": "87053a2030420b234324f1fadc3b985906c3a077809b4898e4f2266938a4dbb7",
    "201601-201652": "c36efcedd6f8c88584dc7858eb22dcb61bfc4b02677a3c250b467dc231bf8dfa",
    "201701-201752": "3c022dd2c508d3972bc3b395404ef3b0439408e1de5556e177d3b5026e37a440",
    "201801-201852": "9881a159c1dde58a305ff0e5094e07703c3be844a38fd5e3f11dbb2c749ad106",
    "201901-201952": "52e2524f59d895b0c46220b13332e0c75fab17f6b3d8f404f01e27c4fb4abff8",
}
PHAC_PINS = (
    "e76c040c2d15fae9d94fc3d4bca9bc06ccb35d8b41ea2e61772bb3235fbd506d",
    "c1c5e084ffc6a210ee74e4381051bd77f260a8c39a5a9d89d42856561cea5782",
)
FIELDS = (
    "week_end", "report_week", "phac_tests", "phac_detections", "api_issues",
    "first_issue", "first_tests", "first_detections", "last_issue", "last_tests", "last_detections",
)


def pinned_bytes(path, expected_hash):
    data = path.read_bytes()
    if sha256(data).hexdigest() != expected_hash:
        raise ValueError(f"{path.name}: SHA-256 mismatch")
    return data


def source_counts(paths):
    counts = {}
    for path, pin in zip(paths, PHAC_PINS, strict=True):
        data = pinned_bytes(path, pin)
        for row in csv.DictReader(StringIO(data.decode("utf-8"), newline=""), strict=True):
            if row["geography"] == "Canada":
                end = date.fromisoformat(row["week_end"])
                if end in counts:
                    raise ValueError(f"{end}: duplicate PHAC week")
                counts[end] = int(row["report_week"]), int(row["tests"]), int(row["detections"])
    return counts


def compare(directory, official):
    issues = {}
    for window, pin in WINDOWS.items():
        data = json.loads(pinned_bytes(directory / f"{window}.json", pin), parse_float=Decimal)
        rows = data.get("epidata", [])
        if (data["result"], bool(rows)) not in {(1, True), (-2, False)}:
            raise ValueError(f"{window}: unexpected Delphi response")
        for row in rows:
            end = datetime.strptime(str(row["time_value"]), "%Y%m%d").date()
            issue = datetime.strptime(str(row["issue"]), "%Y%m%d").date()
            if (row["geo_type"], row["geo_value"], row["time_type"]) != ("nation", "ca", "week"):
                raise ValueError(f"{window}: expected national Canada weekly rows")
            if end.weekday() != 5 or issue <= end or row["epiweek"] != official[end][0]:
                raise ValueError(f"{window}: inconsistent reporting week {end} or issue {issue}")
            tests, detections = row["rsv_tests"], row["rsv_positive_tests"]
            if (tests is None) != (detections is None) or (tests is not None and not 0 <= detections <= tests):
                raise ValueError(f"{window}: invalid counts at {end}, issue {issue}")
            week = issues.setdefault(end, {})
            if issue in week:
                raise ValueError(f"{end}: duplicate issue {issue}")
            week[issue] = tests, detections

    dates = sorted(issues)
    if any(b - a != timedelta(days=7) for a, b in zip(dates, dates[1:])):
        raise ValueError("Delphi dates are not consecutive Saturdays")
    for end in dates:
        week = issues[end]
        first, last = min(week), max(week)
        yield end, *official[end], len(week), first, *week[first], last, *week[last]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("api_directory", type=Path, help="directory containing the pinned Delphi JSON responses")
    parser.add_argument("phac_early", type=Path, help="counts.csv from the pinned earlier PHAC regional archive audit")
    parser.add_argument("phac_late", type=Path, help="counts.csv from the pinned later PHAC regional archive audit")
    args = parser.parse_args()
    try:
        rows = list(compare(args.api_directory, source_counts((args.phac_early, args.phac_late))))
    except (OSError, ValueError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
