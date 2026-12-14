#!/usr/bin/env python3
"""Check native dates and publication differences in the 2013–14 PHAC catalogue."""

import argparse
import csv
from datetime import date
from io import BytesIO, StringIO
from pathlib import Path
import sys

from openpyxl import load_workbook

from audit_canada_rvdss_2013_holiday import SEASON_START
from audit_canada_rvdss_2013_holiday_figures import GEOGRAPHIES, read_edition
from audit_canada_rvdss_2014_holiday import federal_issue
from check_canada_rvdss_early_regions import SUBSET as EARLY
from check_canada_rvdss_national import (
    CSV_FIELDS,
    SUBSET as NATIONAL,
    XLSX_FIELDS,
    read_receipts,
    saturday_range,
    series,
    verified_source,
)
from check_canada_rvdss_quebec_assays import sum_counts
from check_surveillance_sources import mmwr_week_code


LAST = date(2014, 8, 23)
PREVIOUS_FIRST, PREVIOUS_LAST = date(2012, 9, 1), date(2013, 8, 24)
LEDGER = EARLY.parents[1] / "canada-rvdss-2013-14-catalogue-sources.csv"
FR_XLSX = ("Saison grippale et semaine de déclaration", "Total test VRS", "Tests positifs VRS")
FR_CSV = ("SaisonGrippaleEtSemaineEpidemiologique", "TestsDeRSVEffectues", "TestsPositifsPourLeRSV")
FIELDS = (
    "week_end", "figure_code", "figure_detections", "figure_tests",
    "catalogue_en_code", "catalogue_fr_printed_code", "catalogue_detections", "catalogue_tests",
    "csv_detections", "csv_tests",
    "catalogue_fr_literal_2012_13_week_end", "catalogue_2012_13_detections", "catalogue_2012_13_tests",
)


def workbook(directory, receipt, language):
    data = verified_source(directory, receipt)
    book = load_workbook(BytesIO(data), read_only=True, data_only=True)
    try:
        rows = list(book[language].values)
    finally:
        book.close()
    return rows


def table_pairs(directory, figure_pins):
    figure = read_edition(directory, LAST, figure_pins)
    receipt, = (r for r in read_receipts(EARLY / "sources.csv") if r["week_end"] == str(LAST))
    weekly, cumulative = federal_issue(directory / receipt["filename"], receipt, LAST, season_start=SEASON_START)
    for area in GEOGRAPHIES:
        key = "federal_region", area
        if (figure[LAST][1][area][:2] != weekly[key]
                or sum_counts(row[area][:2] for _, row in figure.values()) != cumulative[key]):
            raise ValueError(f"{area}: close Figure 2 disagrees with Table 1 or 2")
    return {day: row["Canada"][:2] for day, (_, row) in figure.items()}


def reconcile(directory):
    pins = {(r["source"], r["language"]): r for r in read_receipts(LEDGER)}
    figure_pins = {(LAST, lang): pins["figure", lang] for lang in ("en", "fr")}
    figure = table_pairs(directory, figure_pins)
    published = {r["first_year"]: r for r in read_receipts(NATIONAL / "sources.csv")}
    en_rows = workbook(directory, published["2013"], "EN")
    fr_rows = workbook(directory, pins["workbook", "fr"], "FR")
    prior_rows = workbook(directory, published["2012"], "EN")
    en = series(iter(en_rows), XLSX_FIELDS)
    fr = series(iter(fr_rows), FR_XLSX)
    prior = series(iter(prior_rows), XLSX_FIELDS)

    # Compare the early French workbook on both positional and literal week support.
    previous_weeks = saturday_range(PREVIOUS_FIRST, PREVIOUS_LAST)
    native_codes = ["20" + mmwr_week_code(day) for day in figure]
    previous_codes = ["20" + mmwr_week_code(day) for day in previous_weeks]
    if list(en) != native_codes or list(fr) != previous_codes or list(prior) != previous_codes:
        raise ValueError("workbook report codes disagree with the observed source calendars")
    en_data = [row[1:] for row in en_rows if str(row[0]) in en]
    fr_data = [row[1:] for row in fr_rows if str(row[0]) in fr]
    if en_data != fr_data or list(en.values()) != list(fr.values()):
        raise ValueError("English and French workbook contents disagree by row position")

    alternate_en = series(csv.reader(StringIO(verified_source(directory, pins["csv", "en"]).decode("utf-8"))), CSV_FIELDS)
    alternate_fr = series(csv.reader(StringIO(verified_source(directory, pins["csv", "fr"]).decode("cp1252"))), FR_CSV)
    if alternate_en != alternate_fr or list(alternate_en) != native_codes:
        raise ValueError("alternate CSVs disagree by language or native date")

    for (day, (figure_pos, figure_tests)), code, previous_day, previous_code in zip(
        figure.items(), native_codes, previous_weeks, previous_codes, strict=True,
    ):
        workbook_tests, workbook_pos = en[code]
        csv_tests, csv_pos = alternate_en[code]
        previous_tests, previous_pos = prior[previous_code]
        yield (
            day, code, figure_pos, figure_tests, code, previous_code, workbook_pos, workbook_tests,
            csv_pos, csv_tests, previous_day, previous_pos, previous_tests,
        )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sources", type=Path, help="verified closing report and national catalogue files")
    args = parser.parse_args()
    try:
        rows = list(reconcile(args.sources))
    except (OSError, ValueError, KeyError, IndexError, StopIteration, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
