#!/usr/bin/env python3
"""Reconcile the 7 March 2015 PHAC Figure 2 revisions with the cumulative tables."""

import argparse
import csv
from datetime import date, datetime, timedelta
from pathlib import Path
import sys

import pdfplumber

from audit_canada_rvdss_2014_holiday import federal_issue
from audit_canada_rvdss_2014_holiday_figures import GEOGRAPHIES, candidate_counts, figure_rows
from audit_canada_rvdss_early_cohorts import contributor_pairs
from check_canada_rvdss_early_regions import SUBSET
from check_canada_rvdss_quebec_assays import csv_rows
from check_japan_preliminary_sentinel_sites import verified_bytes
from compare_canada_rvdss_2014_15_winter_vintages import table_rows


LEDGER = SUBSET.parents[1] / "canada-rvdss-2014-15-holiday-revision-sources.csv"
SEASON_START = date(2014, 8, 30)
HOLIDAY = date(2014, 12, 27)
BEFORE = date(2015, 2, 28)
AFTER = date(2015, 3, 7)
SEASON_END = date(2015, 8, 29)
EDITIONS = (BEFORE, AFTER, SEASON_END)
WEEK = timedelta(days=7)
ALBERTA = {"Province of/de l'Alberta": "Alberta"}
FIELDS = ("comparison", "edition_week_end", "report_week_end", "geography", "detections", "tests")


def figure_data(rows, edition):
    data = {}
    last = edition - WEEK if edition == SEASON_END else edition
    expected = [SEASON_START + offset * WEEK for offset in range((last - SEASON_START) // WEEK + 1)]
    for date_expected, (_, printed_date, *cells) in zip(expected, rows, strict=True):
        day = datetime.strptime(printed_date, "%d-%m-%Y").date()
        if day != date_expected:
            raise ValueError(f"{edition}: Figure 2 calendar differs at {printed_date}")
        tested = tuple(map(int, cells[::2]))
        candidates = [candidate_counts(n, p) for n, p in zip(tested, cells[1::2], strict=True)]
        regional = tuple(counts.start for counts in candidates[1:])
        if (any(len(counts) != 1 for counts in candidates[1:])
                or sum(regional) not in candidates[0] or sum(tested[1:]) != tested[0]):
            raise ValueError(f"{edition}, {day}: Figure 2 regions cannot reproduce Canada")
        data[day] = dict(zip(GEOGRAPHIES, zip((sum(regional), *regional), tested, strict=True), strict=True))
    return data


def load_figures(directory):
    records = csv_rows(LEDGER)
    expected = [(edition.isoformat(), lang) for edition in EDITIONS for lang in ("en", "fr")]
    if [(item["edition_week_end"], item["language"]) for item in records] != expected:
        raise ValueError("expected English and French pins for each audited edition")
    raw = {}
    for record in records:
        edition = date.fromisoformat(record["edition_week_end"])
        language = record["language"]
        contents = verified_bytes(directory / record["filename"], record["sha256"])
        # The 7 March archive links the figure id from its caption. The other editions put the id on the table.
        raw[edition, language] = (
            figure_rows(contents, language, edition) if edition == AFTER
            else table_rows(contents, edition, language)
        )
    figures = {}
    for edition in EDITIONS:
        if raw[edition, "en"] != raw[edition, "fr"]:
            raise ValueError(f"{edition}: English and French Figure 2 contents differ")
        figures[edition] = figure_data(raw[edition, "en"], edition)
    return figures


def difference(new, old):
    return tuple(after - before for after, before in zip(new, old, strict=True))


def figure_sum(figure, area):
    return tuple(map(sum, zip(*(counts[area] for counts in figure.values()), strict=True)))


def alberta_pairs(path, edition):
    result = []
    with pdfplumber.open(path) as pdf:
        for page in pdf.pages[:2]:
            table, = page.extract_tables()
            tests, detections = contributor_pairs(table, ALBERTA, edition)["Alberta"]
            result.append((detections, tests))
    return tuple(result)


def audit(directory):
    figures = load_figures(directory)
    pins = {pin["week_end"]: pin for pin in csv_rows(SUBSET / "sources.csv")}
    if pins[HOLIDAY.isoformat()]["source_status"] != "http_404":
        raise ValueError("the original holiday Table 1 source status changed")
    published = {}
    alberta = {}
    for edition in EDITIONS:
        pin = pins[edition.isoformat()]
        path = directory / pin["filename"]
        weekly, cumulative = federal_issue(path, pin, edition)
        published[edition] = weekly, cumulative
        if edition != SEASON_END:
            if figures[edition][edition] != {area: weekly["federal_region", area] for area in GEOGRAPHIES}:
                raise ValueError(f"{edition}: same-issue Figure 2 row and Table 1 differ")
            alberta[edition] = alberta_pairs(path, edition)
    for edition in EDITIONS:
        weekly, cumulative = published[edition]
        for area in GEOGRAPHIES:
            key = "federal_region", area
            yield "figure_holiday_pair", edition, HOLIDAY, area, *figures[edition][HOLIDAY][area]
            total = figure_sum(figures[edition], area)
            if edition == SEASON_END:
                total = tuple(current + omitted for current, omitted in zip(total, weekly[key], strict=True))
            gap = difference(total, cumulative[key])
            if edition == AFTER and gap != (0, 0):
                raise ValueError(f"{edition}, {area}: Figure 2 does not reconcile with Table 2")
            yield "figure_minus_cumulative", edition, None, area, *gap
    for day in figures[BEFORE]:
        for area in GEOGRAPHIES:
            revised = difference(figures[AFTER][day][area], figures[BEFORE][day][area])
            if revised != (0, 0):
                yield "figure_pair_revision", AFTER, day, area, *revised
    after_weekly, after_cumulative = published[AFTER]
    _, before_cumulative = published[BEFORE]
    for area in GEOGRAPHIES:
        key = "federal_region", area
        net = difference(difference(after_cumulative[key], before_cumulative[key]), after_weekly[key])
        yield "cumulative_net_beyond_current_week", AFTER, None, area, *net
    weekly, after_total = alberta[AFTER]
    _, before_total = alberta[BEFORE]
    net = difference(difference(after_total, before_total), weekly)
    yield "cumulative_net_beyond_current_week", AFTER, None, "Alberta", *net


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sources", type=Path, help="pinned Figure 2 captures and three original PHAC PDFs")
    args = parser.parse_args()
    try:
        rows = list(audit(args.sources))
    except (OSError, ValueError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
