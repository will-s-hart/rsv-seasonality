#!/usr/bin/env python3
"""Reconcile the 2016–17 PHAC season-close figure with national and regional counts."""

import argparse
import csv
from datetime import date, timedelta
from hashlib import sha256
from io import StringIO
from pathlib import Path
import sys

from lxml import html

from audit_canada_rvdss_2014_15_season_close import FRENCH_FIELDS, NATIONAL_SHA
from audit_canada_rvdss_2016_17_figure_vintages import FIGURE_HEADERS, GEOGRAPHIES, detection_bounds
from audit_canada_rvdss_quebec_2016_17_province import SEASON
from audit_canada_rvdss_quebec_2016_17_revisions import FIGURE_TITLES, REVISION_PINS
from check_canada_rvdss_early_regions import geographic_counts, html_table, normalized
from check_canada_rvdss_national import CSV_FIELDS, SUBSET as NATIONAL, read_receipts, series, verified_source
from check_canada_rvdss_ontario_vintages import cumulative_rows
from check_surveillance_sources import mmwr_week_code
from compare_canada_rvdss_winter_timing import AGGREGATE_SHA, EARLY_COUNTS, pinned_rows


LEDGER = EARLY_COUNTS.parents[2] / "canada-rvdss-2016-17-season-close-sources.csv"
LAST = SEASON[-1]
AREAS = tuple(name for name, _ in GEOGRAPHIES)
FRENCH_LABELS = dict(zip(("CANADA", "Atlantique", "Province de Québec", "Province de l'Ontario",
                          "Prairies", "Colombie-Britannique", "Territoires"), AREAS, strict=True))
FIGURE_FR = "Détection du virus respiratoire syncytial (VRS) au Canada, tests positifs (%) par région et par semaine de déclaration"
HEADINGS_EN = ("Week", "Week end", "Can Tests", *FIGURE_HEADERS[3:])
HEADINGS_FR = ("Semaine", "Fin de la semaine", "Can Tests", *(
    heading.replace("BC Tests", "CB Tests").replace("RSV%", "VRS%") for heading in FIGURE_HEADERS[3:]
))
FIELDS = ("week_end", "report_week", "geography", "original_detections", "original_tests",
          "close_detections", "close_tests", "catalogue_detections", "catalogue_tests")


def verified_section(section, pin, name):
    content = html.tostring(section, encoding="utf-8", with_tail=False)
    if sha256(content).hexdigest() != pin:
        raise ValueError(f"{name}: SHA-256 mismatch")


def figure_rows(document, titles, headings, pin):
    table, = (node for node in document.xpath("//table[./caption]")
              if normalized(node.xpath("string(./caption)")) in titles)
    verified_section(table, pin, "RSV Figure 2")
    if tuple(normalized(node.text_content()) for node in table.xpath("./thead/tr/th")) != headings:
        raise ValueError("unexpected RSV Figure 2 headers")
    rows = []
    for row, day in zip(table.xpath("./tbody/tr"), SEASON, strict=True):
        code, printed, *fields = [normalized(cell.text_content()).replace(",", ".")
                                  for cell in row.xpath("./td")]
        if date.fromisoformat(printed) != day or int(code) != int(mmwr_week_code(day)[2:]):
            raise ValueError(f"{day}: unexpected Figure 2 date or week label")
        pairs = tuple((int(tests), percent) for tests, percent in zip(fields[::2], fields[1::2], strict=True))
        if len(pairs) != len(AREAS):
            raise ValueError(f"{day}: unexpected Figure 2 row width")
        rows.append(pairs)
    return rows


def french_table(document, number, pin):
    detail, = document.xpath(f'//details[starts-with(normalize-space(summary), "Tableau {number}")]')
    verified_section(detail, pin, f"Tableau {number}")
    columns = [normalized(cell.text_content()) for cell in detail.xpath(".//thead/tr/th")]
    indices = [columns.index(heading) for heading in ("VRS Pos.", "VRS Test")]
    results = {}
    for node in detail.xpath(".//tbody/tr"):
        row = [normalized(cell.text_content()) for cell in node.xpath("./th|./td")]
        if row[0] in FRENCH_LABELS:
            name = FRENCH_LABELS[row[0]]
            if name in results:
                raise ValueError(f"Tableau {number}: duplicate {name} aggregate")
            results[name] = tuple(int(row[index]) for index in indices)
    return results


def english_pairs(rows):
    return {name: (detections, tests) for name, (tests, detections, _) in geographic_counts(rows).items()}


def exact_pairs(week, fields):
    national, *regional = [(tests, *detection_bounds(tests, percent)) for tests, percent in fields]
    tests, low, high = national
    if low is None or any(lo is None or lo != hi for _, lo, hi in regional):
        raise ValueError(f"{week}: unresolved Figure 2 detections")
    detections = sum(lo for _, lo, _ in regional)
    if tests != sum(n for n, _, _ in regional) or not low <= detections <= high:
        raise ValueError(f"{week}: Figure 2 regional sum conflicts with Canada")
    return dict(zip(AREAS, ((detections, tests), *((lo, n) for n, lo, _ in regional)), strict=True))


def catalogue_pairs(directory, french_pin):
    english_pin, = (row for row in read_receipts(NATIONAL / "sources.csv") if row["first_year"] == "2016")
    english = series(csv.reader(StringIO(verified_source(directory, english_pin).decode("utf-8"))), CSV_FIELDS)
    french = series(csv.reader(StringIO(verified_source(directory, french_pin).decode("cp1252"))), FRENCH_FIELDS)
    published = pinned_rows(NATIONAL / "counts.csv", {"report_week", "source_season", "tests", "detections"}, NATIONAL_SHA)
    expected = {row["report_week"]: (int(row["tests"]), int(row["detections"]))
                for row in published if row["source_season"] == "2016–2017"}
    if english != french or english != expected or list(english) != ["20" + mmwr_week_code(day) for day in SEASON]:
        raise ValueError("national catalogue exports, committed counts or native calendar disagree")
    return {key: (positives, tests) for key, (tests, positives) in english.items()}


def original_pairs():
    counts = pinned_rows(EARLY_COUNTS, {"week_end", "report_week", "geography", "tests", "detections"}, AGGREGATE_SHA)
    days = {week.isoformat(): "20" + mmwr_week_code(week) for week in SEASON}
    selected = {}
    for row in counts:
        week, name = row["week_end"], row["geography"]
        if week in days:
            key = week, name
            if key in selected or row["report_week"] != days[week]:
                raise ValueError(f"{week} {name}: conflicting original weekly key")
            selected[key] = int(row["detections"]), int(row["tests"])
    if selected.keys() != {(week, name) for week in days for name in AREAS}:
        raise ValueError("original aggregate support differs from the closing figure calendar")
    return selected


def audit(directory):
    pins = {row["source"]: row for row in read_receipts(LEDGER)}
    weekly_pin, = (row for row in read_receipts(EARLY_COUNTS.with_name("sources.csv"))
                   if row["week_end"] == LAST.isoformat())
    closing_pin, = (row for row in read_receipts(REVISION_PINS) if row["week_end"] == LAST.isoformat())
    english_path = directory / weekly_pin["filename"]
    raw = english_path.read_bytes()
    parser = html.HTMLParser(encoding="utf-8")
    english = html.fromstring(raw, parser=parser)
    french = html.fromstring((directory / pins["figure_fr"]["filename"]).read_bytes(), parser=parser)
    figure_en = figure_rows(english, FIGURE_TITLES, HEADINGS_EN, closing_pin["figure_sha256"])
    figure_fr = figure_rows(french, (FIGURE_FR,), HEADINGS_FR, pins["figure_fr"]["sha256"])
    if figure_en != figure_fr:
        raise ValueError("bilingual Figure 2 pairs differ")
    end, code, table_one = html_table(english_path, raw, weekly_pin["table1_sha256"])
    if end != LAST or code != "20" + mmwr_week_code(LAST):
        raise ValueError("closing Table 1 native key mismatch")
    table_two = cumulative_rows(english_path, raw, closing_pin["table2_sha256"], LAST,
                                season_start=SEASON[0] - timedelta(days=6))
    weekly, cumulative = english_pairs(table_one), english_pairs(table_two)
    if weekly != french_table(french, 1, pins["table1_fr"]["sha256"]) or (
        cumulative != french_table(french, 2, pins["table2_fr"]["sha256"])
    ):
        raise ValueError("bilingual weekly or cumulative aggregates differ")
    closed = [exact_pairs(day, fields) for day, fields in zip(SEASON, figure_en, strict=True)]
    totals = {name: (sum(item[name][0] for item in closed), sum(item[name][1] for item in closed)) for name in AREAS}
    if closed[-1] != weekly or totals != cumulative:
        raise ValueError("Figure 2 conflicts with the closing weekly or cumulative aggregates")
    originals = original_pairs()
    later = catalogue_pairs(directory, pins["catalogue_fr"])
    for day, close in zip(SEASON, closed, strict=True):
        code = "20" + mmwr_week_code(day)
        for name in AREAS:
            yield (day, code, name, *originals[day.isoformat(), name], *close[name],
                   *(later[code] if name == "Canada" else (None, None)))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sources", type=Path, help="closing HTML issues and national catalogue CSVs")
    args = parser.parse_args()
    try:
        rows = list(audit(args.sources))
    except (OSError, ValueError, KeyError, IndexError, StopIteration, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
