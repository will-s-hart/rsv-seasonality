#!/usr/bin/env python3
"""Reconcile the Ontario bulletin and federal season totals on their printed weeks."""

import argparse
import csv
from datetime import date, datetime, timedelta
from hashlib import sha256
from pathlib import Path
import re
import subprocess
import sys

from lxml import html
import pdfplumber

import audit_canada_rvdss_week_support as support
import check_canada_rvdss_early_regions as early
from check_canada_rvdss_lab_crosswalk import csv_rows


BULLETINS = support.PILOTS.parent / "canada-rvdss-ontario-seasonal-bulletins.csv"
DEFAULT_SEASONS = ("2013-14", "2014-15", "2018-19")
FEDERAL_HTML_TABLE_PINS = {
    ("2017-08-26", 2): "9e98ab4fde7e8c205eb7250f0a98805337d07add52fd496c44f690c32d904959",
    ("2018-08-25", 2): "dc2ed95ea6fa14a47ae927ea4258775f67bb353cfbd8894e3df517829b082fd0",
    ("2018-09-01", 1): "7852dc2c5016bf8825fa060f20564002902972a6377e7a361a7a8da1534bb20b",
    ("2019-08-24", 2): "4a9ac91c8a7f924474859ac415a1a85009177aa159a3ff3f4e977716383b3587",
    ("2019-08-31", 1): "be58108719769d2847716162db2ca534f22be38686f73c76c7fcf6d46f577bb3",
}
DATES = re.compile(r"[A-Za-z]+ \d{1,2}, \d{4}")
FIELDS = ("season", "start", "end", "expected_weeks", "observed_weeks", "original_tests", "original_detections",
          "phac_cumulative_end", "phac_cumulative_tests", "phac_cumulative_detections",
          "extra_week_tests", "extra_week_detections", "pho_tests", "pho_detections")


def dates(text):
    return tuple(datetime.strptime(value, "%B %d, %Y").date() for value in DATES.findall(text))


def bulletin_pair(directory, receipt):
    path = directory / receipt["filename"]
    contents = path.read_bytes()
    if sha256(contents).hexdigest() != receipt["sha256"]:
        raise ValueError(f"{path.name}: PHO bulletin SHA-256 mismatch")
    page = receipt["page"]
    text = subprocess.run(["pdftotext", "-f", page, "-l", page, "-layout", "-", "-"],
                          input=contents, capture_output=True, check=True).stdout.decode("utf-8")
    table, = re.findall(r"Table 2\. .*?Respiratory syncytial virus[^\n]*", text, re.S)
    start, end = (date.fromisoformat(receipt[field]) for field in ("report_start", "report_end"))
    if dates(table) != (start, end) or "tested by all methods" not in table:
        raise ValueError(f"{path.name}: incorrect dates or assay scope in Ontario Table 2")
    _, snapshot_note = " ".join(text.split()).split("tables as of ", maxsplit=1)
    if dates(snapshot_note)[0] != date.fromisoformat(receipt["source_snapshot_date"]):
        raise ValueError(f"{path.name}: PHO Table 2 source snapshot date differs from the receipt")
    detected, tested = re.search(r"Respiratory syncytial virus\s+([\d,]+)\s+([\d,]+)", table).groups()
    return start, end, (int(tested.replace(",", "")), int(detected.replace(",", "")))


def federal_pdf(directory, receipt):
    path = directory / receipt["filename"]
    if sha256(path.read_bytes()).hexdigest() != receipt["sha256"]:
        raise ValueError(f"{path.name}: federal PDF SHA-256 mismatch")
    with pdfplumber.open(path) as document:
        page = document.pages[1]
        title, heading, *_ = page.extract_text().splitlines()
        table, = page.extract_tables()
    if title != "Table 2/Tableau 2":
        raise ValueError(f"{path.name}: missing federal Table 2 title")
    return dates(heading), early.geographic_counts(table)["Ontario"][:2]


def federal_html(directory, receipt, table_number, accept_equivalent_html):
    path = directory / f'{receipt["week_end"]}.html'
    contents = path.read_bytes()
    if sha256(contents).hexdigest() != receipt["sha256"] and not accept_equivalent_html:
        raise ValueError(f"{path.name}: federal HTML SHA-256 mismatch")
    doc = html.fromstring(contents, parser=html.HTMLParser(encoding="utf-8"))
    table, = doc.xpath(f'//details[starts-with(normalize-space(summary), "Table {table_number}:")]')
    table_bytes = html.tostring(table, encoding="utf-8", with_tail=False)
    if sha256(table_bytes).hexdigest() != FEDERAL_HTML_TABLE_PINS[receipt["week_end"], table_number]:
        raise ValueError(f"{path.name}: federal Table {table_number} SHA-256 mismatch")
    rows = [[early.normalized(cell.text_content()) for cell in row.xpath("./th|./td")]
            for row in table.xpath(".//tr")]
    heading = dates(table.xpath("string(./summary)"))
    tested = ("RSV Test", "RSV Tested")
    positive = ("RSV Pos.", "RSV Positive")
    test_column, = (i for i, name in enumerate(rows[0]) if name in tested)
    positive_column, = (i for i, name in enumerate(rows[0]) if name in positive)
    ontario, = [line for line in rows[1:] if line[0] == "Province of Ontario"]
    return heading, (int(ontario[test_column]), int(ontario[positive_column]))


def original_weekly_pairs():
    support.read_aggregates()  # Verifies each counts file digest and checks the reconciled Saturday keys.
    records = {}
    for archive in support.ARCHIVES:
        for item in csv_rows(support.PILOTS / archive / "counts.csv"):
            if item["geography"] == "Ontario":
                week = date.fromisoformat(item["week_end"])
                records[week] = int(item["tests"]), int(item["detections"])
    return records


def audit(pho_directory, pdf_directory, html_directory, accept_equivalent_html=False,
          seasons=DEFAULT_SEASONS):
    weekly = original_weekly_pairs()
    early_pins = csv_rows(early.SUBSET / "sources.csv")
    pdf_pins = {row["week_end"]: row for row in early_pins if row["filename"].endswith(".pdf")}
    html_pins = {row["week_end"]: row for row in csv_rows(support.PILOTS / "canada-rvdss" / "sources.csv")}
    html_pins.update((row["week_end"], row) for row in early_pins if row["filename"].endswith(".html"))
    bulletins = {row["season"]: row for row in csv_rows(BULLETINS)}
    for season in seasons:
        bulletin = bulletins[season]
        start, end, province_total = bulletin_pair(pho_directory, bulletin)
        federal_end = date.fromisoformat(bulletin["phac_cumulative_end"])
        federal_key = federal_end.isoformat()
        extra = 0, 0
        if federal_key in pdf_pins:
            bounds, federal = federal_pdf(pdf_directory, pdf_pins[federal_key])
        else:
            bounds, federal = federal_html(html_directory, html_pins[federal_key], 2,
                                           accept_equivalent_html)
        if end != federal_end:
            if end - federal_end != timedelta(days=7):
                raise ValueError(f"{season}: expected exactly one additional Ontario week")
            extra_bounds, extra = federal_html(html_directory, html_pins[end.isoformat()], 1,
                                               accept_equivalent_html)
            if extra_bounds != (end,) or extra != weekly[end]:
                raise ValueError(f"{end}: additional Ontario week differs from its original PHAC pair")
        if bounds != (start, federal_end) or tuple(a + b for a, b in zip(federal, extra)) != province_total:
            raise ValueError(f"{season}: incompatible periods or Ontario count totals")
        weeks = [start + timedelta(days=6, weeks=n) for n in range((end - start).days // 7 + 1)]
        if weeks[-1] != end or end.weekday() != 5:
            raise ValueError(f"{season}: Table 2 bounds must cover whole Sunday–Saturday weeks")
        observations = [weekly[week] for week in weeks if week in weekly]
        tests, detections = map(sum, zip(*observations))
        yield (season, start, end, len(weeks), len(observations), tests, detections,
               federal_end, *federal, *extra, *province_total)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("pho_bulletins", type=Path, help="pinned Public Health Ontario bulletin PDFs")
    parser.add_argument("phac_pdfs", type=Path, help="pinned historical federal PDF releases")
    parser.add_argument("phac_html", type=Path, help="pinned federal HTML releases")
    parser.add_argument("--accept-equivalent-html", action="store_true",
                        help="accept refreshed page wrappers with the same pinned federal Table 1 or Table 2")
    parser.add_argument("--season", nargs="+", choices=tuple(row["season"] for row in csv_rows(BULLETINS)),
                        default=DEFAULT_SEASONS, help="season summaries to check (default: 2013-14 2014-15 2018-19)")
    args = parser.parse_args()
    try:
        rows = list(audit(args.pho_bulletins, args.phac_pdfs, args.phac_html,
                          args.accept_equivalent_html, args.season))
    except (OSError, ValueError, KeyError, IndexError, csv.Error, subprocess.SubprocessError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
