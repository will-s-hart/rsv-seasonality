#!/usr/bin/env python3
"""Compare the original bilingual Ontario RSV tables around two 2019 reporting gaps."""

import argparse
import csv
from datetime import date, timedelta
from hashlib import sha256
from pathlib import Path
import sys

from lxml import html

from check_canada_rvdss_archive import SUBSET, reporting_week, text
from check_canada_rvdss_lab_crosswalk import csv_rows, label_map
from check_canada_rvdss_ontario_vintages import weekly_status
from check_surveillance_sources import mmwr_week_code, require


SOURCES = SUBSET.parents[1] / "canada-rvdss-ontario-2019-gap-sources.csv"
SEASONS = {date(2019, 5, 18): date(2018, 8, 26), date(2019, 11, 9): date(2019, 8, 25)}
WEEKS = {
    focus + timedelta(weeks=offset): start
    for focus, start in SEASONS.items() for offset in (-1, 0, 1)
}
OMISSION_DATE = date(2019, 11, 9)
PROVINCE = "Ontario"
LANGUAGES = {
    "en": ("Table", "Province of Québec", "Province of Ontario", "Flu Tested", "RSV Tested", "RSV Positive",
           "This week's RVDSS report does not contain data from the Public Health Ontario Laboratory."),
    "fr": ("Tableau", "Province de Québec", "Province de l'Ontario", "Grippe Test", "VRS Test", "VRS Positive",
           "Le rapport RVDSS de cette semaine ne contient pas de données du laboratoire de Santé publique Ontario."),
}
FIELDS = (
    "week_end", "contributor", "printed_label", "reporting_group", "weekly_status", "weekly_tests",
    "weekly_detections", "weekly_flu_tests", "all_weekly_virus_cells_unreported", "pho_omission_notice",
    "cumulative_tests", "cumulative_detections", "net_tests_beyond_weekly", "net_detections_beyond_weekly",
)


def numeric_pair(tests, detections, where):
    if (tests, detections) == ("N.R.", "N.R."):
        return None, None
    require(tests.isdecimal() and detections.isdecimal(), f"{where}: invalid RSV pair")
    tests, detections = int(tests), int(detections)
    require(0 <= detections <= tests, f"{where}: incompatible RSV pair")
    return tests, detections


def published_ontario(document, language, table, receipt, week, aliases, *, first_week=None):
    prefix, quebec, ontario, flu, tested, positive, notice = LANGUAGES[language]
    details, = document.xpath(f'//details[starts-with(normalize-space(summary), "{prefix} {table}")]')
    digest = sha256(html.tostring(details, encoding="utf-8", with_tail=False)).hexdigest()
    where = f"{week} {language} table {table}"
    require(digest == receipt[f"{language}_table{table}_sha256"], f"{where}: table SHA-256 mismatch")
    code = "20" + mmwr_week_code(week)
    summary, = details.xpath("./summary")
    heading = text(summary)
    if table == 1 and language == "en":
        reporting_week(heading, week)
    elif table == 2:
        first_code = "20" + mmwr_week_code(first_week or WEEKS[week] + timedelta(days=6))
        require(heading.endswith(f" {first_code}-{code})"), f"{where}: cumulative season code differs")
    else:
        require(heading.endswith(f" {code})"), f"{where}: native week code differs")
    omission = any(text(p) == notice for p in details.xpath(".//tfoot//p"))
    require(omission == (week == OMISSION_DATE), f"{where}: unexpected PHO notice status")

    headers, = details.xpath(".//thead/tr")
    columns = [text(cell) for cell in headers.xpath("./th")]
    flu_col, test_col, pos_col = (columns.index(name) for name in (flu, tested, positive))
    body = [[text(cell) for cell in row.xpath("./th|./td")] for row in details.xpath(".//tbody/tr")]
    labels = [row[0] for row in body]
    first, last = labels.index(quebec) + 1, labels.index(ontario)
    require(last - first == 16, f"{where}: expected 16 Ontario contributor rows")
    records = {}
    for row in body[first:last + 1]:
        label = row[0] if row[0] != ontario else PROVINCE
        key = aliases[label] if label != PROVINCE else PROVINCE
        require(key not in records, f"{where}: duplicate contributor {key!r}")
        tests, detections = numeric_pair(row[test_col], row[pos_col], f"{where} {label}")
        flu_value = row[flu_col]
        require(flu_value.isdecimal() or flu_value == "N.R.", f"{where}: invalid flu denominator")
        influenza_tests = int(flu_value) if flu_value.isdecimal() else None
        all_unreported = all(value == "N.R." for value in row[1:])
        records[key] = (label, tests, detections, influenza_tests, all_unreported)
    province_pair = records[PROVINCE][1:3]
    numeric_rows = [row[1:3] for key, row in records.items() if key != PROVINCE and row[1] is not None]
    require(tuple(map(sum, zip(*numeric_rows))) == province_pair, f"{where}: contributor sums differ from province")
    require(table == 1 or len(numeric_rows) == 16, f"{where}: a cumulative pair is unavailable")
    return records


def audit(english, french):
    aliases, provinces = label_map()
    aliases = {alias: key for alias, key in aliases.items() if provinces[key] == PROVINCE}
    reports = csv_rows(SOURCES)
    require([date.fromisoformat(row["week_end"]) for row in reports] == list(WEEKS),
            "source manifest differs from the six native issue dates")
    rows, previous, previous_week = [], {}, None
    for receipt, week in zip(reports, WEEKS, strict=True):
        parsed = []
        for language, directory in (("en", english), ("fr", french)):
            path = directory / f"{week}.html"
            document = html.fromstring(path.read_bytes(), parser=html.HTMLParser(encoding="utf-8"))
            parsed.append([published_ontario(document, language, table, receipt, week, aliases) for table in (1, 2)])
        require(parsed[0] == parsed[1], f"{week}: English and French Ontario counts or status differ")
        weekly, cumulative = parsed[0]
        require(weekly.keys() == cumulative.keys(), f"{week}: weekly and cumulative rosters differ")
        adjacent = previous_week is not None and week - previous_week == timedelta(weeks=1)
        if adjacent:
            require(previous.keys() == cumulative.keys(), f"{week}: cumulative roster differs across issues")
        for key, (label, tests, detections, influenza_tests, all_unreported) in weekly.items():
            group = "pho" if "P.H.L." in label or "P.H.O.L." in label else "hospital"
            if key == PROVINCE:
                group = "province"
            cumulative_tests, cumulative_detections = cumulative[key][1:3]
            # Missing weekly pairs remain blank in the receipt. They add zero only to the printed-row accounting.
            net_tests = cumulative_tests - previous[key][1] - (tests or 0) if adjacent else None
            net_detections = cumulative_detections - previous[key][2] - (detections or 0) if adjacent else None
            rows.append((
                week, key, label, group, weekly_status(tests, detections), tests, detections, influenza_tests,
                all_unreported, week == OMISSION_DATE, cumulative_tests, cumulative_detections,
                net_tests, net_detections,
            ))
        previous, previous_week = cumulative, week
    return rows


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("english", type=Path, help="English PHAC HTML issues as YYYY-MM-DD.html")
    parser.add_argument("french", type=Path, help="French PHAC HTML issues as YYYY-MM-DD.html")
    args = parser.parse_args()
    try:
        rows = audit(args.english, args.french)
    except (OSError, ValueError, KeyError, IndexError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
