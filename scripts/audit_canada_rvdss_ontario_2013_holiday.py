#!/usr/bin/env python3
"""Reconcile Public Health Ontario's 2013 holiday bulletins to the archived federal pairs."""

import argparse
from base64 import b32encode
import csv
from datetime import date
from hashlib import sha1
from pathlib import Path
import re
import subprocess
import sys

import pdfplumber

from audit_canada_rvdss_ontario_bulletins import dates
from check_canada_rvdss_early_regions import LABELS, SUBSET, normalized, pdf_table
from check_canada_rvdss_lab_crosswalk import csv_rows
from check_canada_rvdss_ontario_vintages import ONTARIO, QUEBEC, ontario_pairs
from check_japan_preliminary_sentinel_sites import verified_bytes
from check_surveillance_sources import mmwr_week_code


PHO_SOURCES = SUBSET.parents[1] / "canada-rvdss-ontario-2013-holiday-sources.csv"
EARLIEST_END = date(2013, 12, 14)
MISSING_END = date(2013, 12, 21)
HOLIDAY_END = date(2013, 12, 28)
NEXT_END = date(2014, 1, 4)
SEASON_START = date(2013, 8, 25)
RSV_ROW = re.compile(
    r"^\s*Respiratory syncytial virus\s+([\d,]+)\s+([\d,]+)\s+[\d.]+%"
    r"\s+([\d,]+)\s+([\d,]+)\s+[\d.]+%\s*$", re.M,
)
FIELDS = (
    "week_end", "contributor", "weekly_detections", "weekly_tests",
    "cumulative_detections", "cumulative_tests", "net_detections_beyond_weekly",
    "net_tests_beyond_weekly",
)


def pho_page(path, page):
    return subprocess.check_output(
        ["pdftotext", "-f", page, "-l", page, "-layout", str(path), "-"], encoding="utf-8",
    )


def pho_pairs(path, source, week):
    contents = verified_bytes(path, source["sha256"])
    if b32encode(sha1(contents).digest()).decode("ascii") != source["cdx_digest"]:
        raise ValueError(f"{path.name}: archive payload digest differs")
    page = pho_page(path, source["pdf_page"])
    compact = normalized(page)
    snapshot = date.fromisoformat(source["phac_snapshot_date"])
    if (dates(compact.split("tables as of ", 1)[1])[0] != snapshot
            or dates(compact.split("Table ", 1)[0])[-1] != week
            or "respiratory specimens tested by all methods" not in compact
            or dates(compact.split("Cumulative numbers include counts from ", 1)[1])[0] != SEASON_START):
        raise ValueError(f"{path.name}: national snapshot, assay scope or interval differs")
    ((weekly_positive, weekly_tests, cumulative_positive, cumulative_tests),) = RSV_ROW.findall(page)
    if week == EARLIEST_END:
        cover = normalized(pho_page(path, "1"))
        schedule = ("will not be published on Friday December 27, 2013.",
                    "next publication will be on Friday January 3, 2014",
                    "will include data for surveillance weeks 51 and 52")
        if not all(phrase in cover for phrase in schedule):
            raise ValueError(f"{path.name}: unexpected holiday publication schedule")
    if week == HOLIDAY_END:
        summary = normalized(pho_page(path, "2"))
        statements = (
            "week 51 represent results submitted to the CIRID by four laboratories in Ontario, "
            "three of which were hospital-based laboratories",
            "In Week 52, 14 of Ontario’s 16 participating laboratories submitted results",
        )
        if ("percent positivity (7.8%), which was lower compared to the previous week (10.3%)" not in summary
                or not all(statement in compact for statement in statements)):
            raise ValueError(f"{path.name}: week 51/52 participation or positivity statement differs")
    return tuple(int(value.replace(",", "")) for value in (
        weekly_tests, weekly_positive, cumulative_tests, cumulative_positive,
    ))


def federal_pairs(path, receipt, week):
    verified_bytes(path, receipt["sha256"])
    end, week_code, weekly = pdf_table(path)
    if end != week or week_code != "20" + mmwr_week_code(week):
        raise ValueError(f"{path.name}: inconsistent Table 1 week")
    with pdfplumber.open(path) as doc:
        page = doc.pages[1]
        title, heading, *_ = page.extract_text().splitlines()
        cumulative, = page.extract_tables()
    if title != "Table 2/Tableau 2" or dates(heading) != (SEASON_START, week):
        raise ValueError(f"{path.name}: unexpected Table 2 period")

    pair_tables = []
    for raw in (weekly, cumulative):
        rows = [[normalized(cell) for cell in row] for row in raw]
        for row in rows:
            province = LABELS.get(row[0].casefold())
            if province == "Quebec":
                row[0] = QUEBEC
            if province == "Ontario":
                row[0] = ONTARIO
        aliases = {row[0]: row[0] for row in rows[1:]}
        pairs = ontario_pairs(rows, aliases, path.name)
        if any(tested is None or not 0 <= positive <= tested for tested, positive in pairs.values()):
            raise ValueError(f"{path.name}: invalid Ontario count pair")
        laboratories = [pair for label, pair in pairs.items() if label != ONTARIO]
        if tuple(map(sum, zip(*laboratories))) != pairs[ONTARIO]:
            raise ValueError(f"{path.name}: Ontario rows do not sum to the provincial pair")
        pair_tables.append(pairs)
    return pair_tables


def reconcile(directory):
    sources = csv_rows(PHO_SOURCES)
    if tuple(date.fromisoformat(row["week_end"]) for row in sources) != (EARLIEST_END, HOLIDAY_END, NEXT_END):
        raise ValueError("unexpected Ontario holiday source calendar")
    phac = {row["week_end"]: row for row in csv_rows(SUBSET / "sources.csv")}
    if phac[MISSING_END.isoformat()]["filename"]:
        raise ValueError("week 51 federal source availability changed")
    previous = None
    for source in sources:
        key = source["week_end"]
        day = date.fromisoformat(key)
        weekly, cumulative = federal_pairs(directory / phac[key]["filename"], phac[key], day)
        if weekly.keys() != cumulative.keys() or (previous is not None and previous.keys() != weekly.keys()):
            raise ValueError(f"{key}: changes in Ontario laboratory labels")
        if pho_pairs(directory / source["filename"], source, day) != (*weekly[ONTARIO], *cumulative[ONTARIO]):
            raise ValueError(f"{key}: federal and provincial current or cumulative pairs differ")
        for contributor, (tests, detections) in weekly.items():
            cumulative_tests, cumulative_detections = cumulative[contributor]
            net_detections = net_tests = None
            if previous is not None:
                prior_tests, prior_detections = previous[contributor]
                net_detections = cumulative_detections - prior_detections - detections
                net_tests = cumulative_tests - prior_tests - tests
            yield (day, contributor, detections, tests, cumulative_detections, cumulative_tests,
                   net_detections, net_tests)
        previous = cumulative


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("pdfs", type=Path, help="directory containing pinned PHO bulletins and PHAC PDFs")
    args = parser.parse_args()
    try:
        rows = list(reconcile(args.pdfs))
    except (OSError, ValueError, KeyError, IndexError, csv.Error, subprocess.SubprocessError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
