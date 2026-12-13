#!/usr/bin/env python3
"""Reconcile Ontario's 2015–16 weekly and cumulative RSV surveillance releases."""

import argparse
import csv
from datetime import date, datetime, timedelta
from hashlib import sha256
from pathlib import Path
import re
import subprocess
import sys

from lxml import html

import check_canada_rvdss_early_regions as early
from check_canada_rvdss_lab_crosswalk import csv_rows, label_map
from check_surveillance_sources import mmwr_week_code, require


SEASON_START = date(2015, 8, 30)
WEEKS = [SEASON_START + timedelta(days=6, weeks=i) for i in range(52)]
ONTARIO = "Province of Ontario"
QUEBEC = "Province of Québec"
CUMULATIVE_PINS = early.SUBSET.parents[1] / "canada-rvdss-ontario-cumulative-sources.csv"
PHO_SHA256 = "0851f4251dcadd3ae9d42bcdd3079db16cf4b7db573505fb0eabecf45aaf2047"


def cumulative_rows(path, contents, digest, week, *, season_start=SEASON_START):
    document = html.fromstring(contents, parser=html.HTMLParser(encoding="utf-8"))
    details, = document.xpath('//details[starts-with(normalize-space(summary), "Table 2")]')
    table_bytes = html.tostring(details, encoding="utf-8", with_tail=False)
    require(sha256(table_bytes).hexdigest() == digest, f"{path.name}: Table 2 SHA-256 mismatch")
    heading = early.normalized(details.xpath("string(./summary)"))
    printed = re.findall(r"([A-Za-z]+ \d{1,2}, \d{4})", heading)
    dates = [datetime.strptime(item, "%B %d, %Y").date() for item in printed]
    require(dates == [season_start, week], f"{path.name}: incorrect cumulative date range")
    return [[early.normalized(cell.text_content()) for cell in row.xpath("./th|./td")]
            for row in details.xpath(".//table//tr")]


def ontario_pairs(rows, aliases, label):
    headings = [cell.casefold().replace(".", "") for cell in rows[0]]
    fields = [headings.index(name) for name in ("rsv test", "rsv pos")]
    labels = [row[0] for row in rows]
    first, last = labels.index(QUEBEC) + 1, labels.index(ONTARIO)
    require(last - first == 16, f"{label}: expected 16 Ontario contributors")
    pairs = {}
    for row in rows[first:last + 1]:
        contributor = row[0] if row[0] == ONTARIO else aliases[row[0]]
        require(contributor not in pairs, f"{label}: repeated contributor {contributor!r}")
        tests, detections = [row[index] for index in fields]
        if (tests, detections) == ("N/A", "N/A"):
            pairs[contributor] = (None, None)
        else:
            require(tests.isdecimal() and detections.isdecimal(), f"{label} {contributor}: invalid counts")
            pairs[contributor] = (int(tests), int(detections))
    return pairs


def weekly_status(tests, detections):
    if tests is None:
        return "unavailable"
    if detections > tests:
        return "detections_exceed_tests"
    return "reported" if tests else "zero_tests"


def compare_archives(directory):
    aliases, provinces = label_map()
    ontario_aliases = {label: name for label, name in aliases.items() if provinces[name] == "Ontario"}
    weekly_pins = {date.fromisoformat(row["week_end"]): row for row in csv_rows(early.SUBSET / "sources.csv")}
    cumulative = csv_rows(CUMULATIVE_PINS)
    require([date.fromisoformat(row["week_end"]) for row in cumulative] == WEEKS,
            "Table 2 receipts must cover the 52 consecutive Saturday endings")
    previous, roster = {}, None
    for week, receipt in zip(WEEKS, cumulative, strict=True):
        original = weekly_pins[week]
        path = directory / original["filename"]
        contents = path.read_bytes()
        ending, code, rows = early.html_table(path, contents, original["table1_sha256"])
        require(ending == week and code == "20" + mmwr_week_code(week), f"{path.name}: incorrect weekly date")
        weekly = ontario_pairs(rows, ontario_aliases, f"{week} Table 1")
        total = ontario_pairs(cumulative_rows(path, contents, receipt["table2_sha256"], week),
                              ontario_aliases, f"{week} Table 2")
        if roster is None:
            roster = weekly.keys()
        require(roster == weekly.keys() == total.keys(), f"{week}: contributor labels changed")
        require(all(tests is not None and 0 <= detections <= tests for tests, detections in total.values()),
                f"{week}: invalid cumulative pair")
        yield week, weekly, total, previous
        previous = total


def pho_counts(path):
    contents = path.read_bytes()
    require(sha256(contents).hexdigest() == PHO_SHA256, f"{path.name}: PHO bulletin SHA-256 mismatch")
    text = subprocess.run(["pdftotext", "-f", "10", "-l", "10", "-layout", "-", "-"],
                          input=contents, capture_output=True, check=True).stdout.decode("utf-8")
    require("August 30, 2015 to August 27, 2016" in text and "tested by all methods" in text,
            f"{path.name}: PHO table date range or assay scope changed")
    matches = re.findall(r"^ Respiratory syncytial virus\s+([\d,]+)\s+([\d,]+)\s+[\d.]+%\s*$", text, re.M)
    ((detections, tests),) = matches
    return int(tests.replace(",", "")), int(detections.replace(",", ""))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("phac_reports", type=Path, help="pinned original PHAC HTML reports")
    parser.add_argument("pho_bulletin", type=Path, help="pinned Ontario 2015–16 seasonal bulletin PDF")
    args = parser.parse_args()
    data = list(compare_archives(args.phac_reports))
    require(data[-1][2][ONTARIO] == pho_counts(args.pho_bulletin), "PHO bulletin cumulative Ontario counts differ")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(("week_end", "contributor", "weekly_tests", "weekly_detections", "weekly_status",
                     "cumulative_tests", "cumulative_detections", "net_tests_beyond_weekly",
                     "net_detections_beyond_weekly"))
    for week, weekly, total, previous in data:
        for contributor, (tests, detections) in weekly.items():
            cum_tests, cum_detections = total[contributor]
            old_tests, old_detections = previous.get(contributor, (0, 0))
            writer.writerow((week, contributor, tests, detections, weekly_status(tests, detections),
                             cum_tests, cum_detections, cum_tests - old_tests - (tests or 0),
                             cum_detections - old_detections - (detections or 0)))


if __name__ == "__main__":
    main()
