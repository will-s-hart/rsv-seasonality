#!/usr/bin/env python3
"""Check contributor and issue-date support in the pinned Delphi V5 RSV snapshot."""

import argparse
from collections import Counter, defaultdict
import csv
from datetime import date, timedelta
from decimal import Decimal
from hashlib import sha256
from io import StringIO
from pathlib import Path
import sys


SOURCES = Path(__file__).resolve().parents[1] / "data" / "canada-rvdss-lab-sources.csv"
FIRST = date(2015, 9, 5)
LAST = date(2019, 12, 28)
TRAIN_END = date(2016, 12, 31)
TUNE_END = date(2017, 12, 31)


def read_sources(directory):
    fields = {}
    with SOURCES.open(encoding="utf-8", newline="") as stream:
        for receipt in csv.DictReader(stream):
            path = directory / receipt["filename"]
            data = path.read_bytes()
            if sha256(data).hexdigest() != receipt["sha256"]:
                raise ValueError(f"{path.name}: SHA-256 mismatch")
            records = {}
            for row in csv.DictReader(StringIO(data.decode("utf-8"), newline="")):
                key = (date.fromisoformat(row["reference_time"]), row["geo_value"], row["report_time"])
                value = Decimal(row["value"])
                if (row["geo_type"] != receipt["geo_type"] or row["signal"] != receipt["signal"]
                        or row["fill_method"] != "source" or key in records
                        or not value.is_finite() or value < 0):
                    raise ValueError(f"{path.name}: invalid or duplicate snapshot row for {key}")
                records[key] = value
            fields[receipt["geo_type"], receipt["signal"]] = records
    return fields


def status(tests, detections):
    if detections > tests:
        return "inconsistent_pair"
    return "positive_tests" if tests > 0 else "zero_tests"


def period(day):
    if day <= TRAIN_END:
        return "train"
    if day <= TUNE_END:
        return "tune"
    return "holdout"


def lab_support(tests, detections):
    if tests.keys() != detections.keys():
        raise ValueError("lab-level tests and detections have different issue keys")
    days = [FIRST + timedelta(weeks=offset) for offset in range((LAST - FIRST).days // 7 + 1)]
    week_status = {day: {} for day in days}
    for key, denominator in tests.items():
        day, label, _ = key
        if day not in week_status or label in week_status[day]:
            raise ValueError(f"unexpected or duplicate lab date for {label} on {day}")
        week_status[day][label] = status(denominator, detections[key])

    labels = sorted({label for _, label, _ in tests})
    positive_days = defaultdict(set)
    for day, by_label in week_status.items():
        for label, support in by_label.items():
            if support == "positive_tests":
                positive_days[label].add(day)
    training = {day for day in days if period(day) == "train"}
    retained = {label for label in labels if training <= positive_days[label]}
    return week_status, labels, positive_days, retained


def write_weekly(writer, weeks, retained):
    writer.writerow(("week_end", "period", "published_labels", "positive_tests", "zero_tests",
                     "inconsistent_pair", "training_cohort_positive_tests"))
    for day, labels in weeks.items():
        counts = Counter(labels.values())
        supported = sum(label in retained and state == "positive_tests" for label, state in labels.items())
        writer.writerow((day, period(day), len(labels), counts["positive_tests"], counts["zero_tests"],
                         counts["inconsistent_pair"], supported))


def write_labels(writer, weeks, labels, positive_days, retained):
    writer.writerow(("label", "selected_from_training", "published_weeks", "zero_test_weeks",
                     "inconsistent_pair_weeks", "positive_train_weeks", "positive_tune_weeks",
                     "positive_holdout_weeks"))
    for label in labels:
        counts = Counter(by_label[label] for by_label in weeks.values() if label in by_label)
        positive = Counter(period(day) for day in positive_days[label])
        writer.writerow((label, label in retained, counts.total(), counts["zero_tests"],
                         counts["inconsistent_pair"], positive["train"], positive["tune"], positive["holdout"]))


def write_province_issues(writer, tests, detections):
    writer.writerow(("week_end", "province", "test_issue", "detection_issue"))
    test_issues = {(day, geo): issue for day, geo, issue in tests}
    detection_issues = {(day, geo): issue for day, geo, issue in detections}
    if (len(test_issues) != len(tests) or len(detection_issues) != len(detections)
            or test_issues.keys() != detection_issues.keys()):
        raise ValueError("province snapshot has unmatched or duplicate province-date keys")
    for key, issue in sorted(test_issues.items()):
        if issue != detection_issues[key]:
            writer.writerow((*key, issue, detection_issues[key]))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path, help="pinned Delphi V5 snapshot captures")
    parser.add_argument("--by", choices=("week", "label", "province-issue"), default="week")
    args = parser.parse_args()
    fields = read_sources(args.directory)
    writer = csv.writer(sys.stdout, lineterminator="\n")
    if args.by == "province-issue":
        write_province_issues(writer, fields["province", "rsv_tests"], fields["province", "rsv_positive_tests"])
    else:
        weeks, labels, positive_days, retained = lab_support(fields["lab", "rsv_tests"],
                                                             fields["lab", "rsv_positive_tests"])
        if args.by == "label":
            write_labels(writer, weeks, labels, positive_days, retained)
        else:
            write_weekly(writer, weeks, retained)


if __name__ == "__main__":
    main()
