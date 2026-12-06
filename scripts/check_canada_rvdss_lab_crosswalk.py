#!/usr/bin/env python3
"""Compare original PHAC RVDSS lab rows with paired Delphi snapshot records."""

import argparse
import csv
from datetime import date, timedelta
from decimal import Decimal, InvalidOperation
from hashlib import sha256
from io import StringIO
from pathlib import Path
import subprocess
import sys

import check_canada_rvdss_archive as late
import check_canada_rvdss_early_regions as early
from check_surveillance_sources import mmwr_week_code


FIRST = date(2015, 9, 5)
LAST = date(2019, 12, 28)
WEEKS = [FIRST + timedelta(weeks=i) for i in range((LAST - FIRST).days // 7 + 1)]
TRAIN_END = date(2016, 12, 31)
TUNE_END = date(2017, 12, 31)
LABELS = Path(__file__).resolve().parents[1] / "data/canada-rvdss-lab-labels.csv"
SIGNALS = ("rsv_tests", "rsv_positive_tests")


def csv_rows(path):
    with path.open(encoding="utf-8", newline="") as stream:
        return list(csv.DictReader(stream, strict=True))


def label_map():
    aliases, provinces = {}, {}
    for row in csv_rows(LABELS):
        alias, label, province = row["phac_label"], row["api_label"], row["province"]
        if alias in aliases or provinces.setdefault(label, province) != province:
            raise ValueError(f"ambiguous PHAC label {alias!r}")
        aliases[alias] = label
    return aliases, provinces


def published_pairs(early_directory, late_directory, aliases):
    reports, seen_weeks = {}, []
    for receipt in csv_rows(early.SUBSET / "sources.csv"):
        week = date.fromisoformat(receipt["week_end"])
        if week < FIRST:
            continue
        path = early_directory / receipt["filename"]
        # The existing Table 1 pin permits newer wrappers when the table matches.
        ending, code, table = early.html_table(path, path.read_bytes(), receipt["table1_sha256"])
        if ending != week or code != "20" + mmwr_week_code(week):
            raise ValueError(f"{path.name}: Table 1 date or week code mismatch")
        headings = [cell.casefold().replace(".", "") for cell in table[0]]
        read_phac_rows(reports, week, table[1:], headings.index("rsv test"), headings.index("rsv pos"), aliases)
        seen_weeks.append(week)
    for receipt in csv_rows(late.SOURCES):
        week = date.fromisoformat(receipt["week_end"])
        path = late_directory / f'{week}.{receipt["format"]}'
        if sha256(path.read_bytes()).hexdigest() != receipt["sha256"]:
            raise ValueError(f"{path.name}: source SHA-256 mismatch")
        reader = {"html": late.html_rows, "pdf": late.pdf_rows}[receipt["format"]]
        heading, table, tests, detections = reader(path)
        late.reporting_week(heading, week)
        read_phac_rows(reports, week, table, tests, detections, aliases)
        seen_weeks.append(week)
    if seen_weeks != WEEKS:
        raise ValueError("PHAC archives do not cover the expected Saturday calendar")
    return reports


def read_phac_rows(reports, week, table, tests, detections, aliases):
    for row in table:
        if not row or row[0] not in aliases:
            continue
        key = week, aliases[row[0]]
        if key in reports:
            raise ValueError(f"{week}: duplicate PHAC contributor {key[1]!r}")
        pair = tuple(int(cell) if cell.isdecimal() else None for cell in (row[tests], row[detections]))
        reports[key] = row[0], pair


def snapshot_pairs(directory, pins, expected_labels):
    signals = {}
    for receipt in csv_rows(pins):
        if receipt["geo_type"] != "lab":
            continue
        signal = receipt["signal"]
        if signal not in SIGNALS or signal in signals or receipt["snapshot_date"] != "2020-01-15":
            raise ValueError(f"unexpected lab snapshot receipt for {signal}")
        path = directory / receipt["filename"]
        data = path.read_bytes()
        if sha256(data).hexdigest() != receipt["sha256"]:
            raise ValueError(f"{path.name}: source SHA-256 mismatch")
        records = {}
        for row in csv.DictReader(StringIO(data.decode("utf-8"), newline=""), strict=True):
            week = date.fromisoformat(row["reference_time"])
            key = week, row["geo_value"]
            value = Decimal(row["value"])
            if (row["geo_type"] != "lab" or row["signal"] != signal or row["fill_method"] != "source"
                    or not row["report_time"] or week not in WEEKS or key in records
                    or not value.is_finite() or value < 0):
                raise ValueError(f"{path.name}: invalid or duplicate snapshot row for {key}")
            records[key] = row["report_time"], value
        signals[signal] = records
    tests, detections = (signals[signal] for signal in SIGNALS)
    if tests.keys() != detections.keys() or {label for _, label in tests} != set(expected_labels):
        raise ValueError("API lab signals disagree on date or contributor keys")
    result = {}
    for key, (issue, denominator) in tests.items():
        detection_issue, positive = detections[key]
        if issue != detection_issue:
            raise ValueError(f"{key}: API tests and detections have different issue timestamps")
        result[key] = issue, (denominator, positive)
    return result


def eligible(pair):
    tests, detections = pair
    return tests is not None and detections is not None and tests > 0 and 0 <= detections <= tests


def write_pairs(writer, phac, api, provinces):
    writer.writerow(("week_end", "province", "api_label", "phac_label", "phac_tests", "phac_detections",
                     "api_issue", "api_tests", "api_detections"))
    for week, label in sorted(phac.keys() | api.keys()):
        published_label, published_pair = phac.get((week, label), ("", (None, None)))
        issued_at, api_pair = api.get((week, label), ("", (None, None)))
        writer.writerow((week, provinces[label], label, published_label, *published_pair, issued_at, *api_pair))


def write_weekly(writer, phac, api, provinces):
    writer.writerow(("week_end", "period", "province", "selected_labels", "eligible_phac",
                     "eligible_api", "eligible_both", "matching_eligible_pairs"))
    retained = {label for label in provinces
                if all(eligible(api.get((week, label), ("", (None, None)))[1])
                       for week in WEEKS if week <= TRAIN_END)}
    for week in WEEKS:
        period = "train" if week <= TRAIN_END else "tune" if week <= TUNE_END else "holdout"
        for province in sorted(set(provinces.values())):
            labels = sorted(label for label in retained if provinces[label] == province)
            published = {label: phac[(week, label)][1] for label in labels
                         if (week, label) in phac and eligible(phac[(week, label)][1])}
            snapshot = {label: api[(week, label)][1] for label in labels
                        if (week, label) in api and eligible(api[(week, label)][1])}
            common = published.keys() & snapshot.keys()
            writer.writerow((week, period, province, len(labels), len(published), len(snapshot),
                             len(common), sum(published[label] == snapshot[label] for label in common)))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("early", type=Path, help="original PHAC reports through August 2017")
    parser.add_argument("late", type=Path, help="original PHAC reports from September 2017")
    parser.add_argument("snapshot", type=Path, help="pinned Delphi V5 CSV directory")
    parser.add_argument("pins", type=Path, help="Delphi snapshot receipt from PR 105")
    parser.add_argument("--by", choices=("week", "pair"), default="week")
    args = parser.parse_args()
    try:
        aliases, provinces = label_map()
        phac = published_pairs(args.early, args.late, aliases)
        api = snapshot_pairs(args.snapshot, args.pins, provinces)
    except (ValueError, OSError, KeyError, IndexError, InvalidOperation, csv.Error, subprocess.SubprocessError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    write = write_weekly if args.by == "week" else write_pairs
    write(csv.writer(sys.stdout, lineterminator="\n"), phac, api, provinces)


if __name__ == "__main__":
    main()
