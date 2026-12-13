#!/usr/bin/env python3
"""Date the Ontario RSV revisions printed around two 2019 reporting gaps."""

import argparse
import csv
from datetime import date, datetime, timedelta
from fractions import Fraction
from hashlib import sha256
from math import ceil, floor
from pathlib import Path
import sys

from lxml import html

from audit_canada_rvdss_ontario_2019_gaps import PROVINCE, SOURCES, WEEKS, audit as audit_tables
from check_canada_rvdss_archive import text
from check_canada_rvdss_lab_crosswalk import csv_rows
from check_surveillance_sources import mmwr_week_code, require


FIGURE_SOURCES = SOURCES.with_name("canada-rvdss-ontario-2019-figure-sources.csv")
FIGURE = {
    "en": ("f3", "Figure 3: Positive Respiratory syncytial virus (RSV) Tests (%) in Canada by Region "
                  "by Week of Report - Text description", ("Week", "Week end", "ON Tests", "RSV %")),
    "fr": ("t3", "Figure 3 : Détection du virus respiratoire syncytial (VRS) au Canada, spécimens "
                  "positifs (%) par région et par semaine de déclaration - Équivalent textuel",
           ("Semaine", "Fin de la semaine", "ON Tests", "VRS %")),
}
FRENCH_OMISSIONS = {
    date(2019, 5, 18): {date(2019, 4, 27)},
    date(2019, 5, 25): {date(2019, 4, 27)},
}
FRENCH_DATE_TYPO = (date(2019, 11, 16), date(2019, 11, 6))
FIELDS = (
    "edition_week_end", "report_week_end", "report_week_code", "en_printed_week_end",
    "fr_printed_week_end", "figure_tests", "en_figure_percent", "fr_figure_percent",
    "figure_detections_min", "figure_detections_max", "change_in_displayed_tests",
    "change_in_inferred_detections", "edition_table1_tests", "edition_table1_detections",
    "edition_tests_beyond_table1", "edition_detections_beyond_table1",
)


def rounding_bounds(tests, percent):
    """Use the displayed precision and include both half-step boundaries."""
    digits = len(percent.partition(".")[2])
    value = Fraction(percent) / 100
    require(0 <= value <= 1 and digits <= 2, f"unexpected figure percentage {percent!r}")
    half_unit = Fraction(1, 200 * 10**digits)
    return max(0, ceil(tests * (value - half_unit))), min(tests, floor(tests * (value + half_unit)))


def read_figure(path, language, week, digest, *, first_week=None, omitted_french_weeks=None):
    document = html.fromstring(path.read_bytes(), parser=html.HTMLParser(encoding="utf-8"))
    table_id, heading, columns = FIGURE[language]
    details, = document.xpath(f'//details[table[@id="{table_id}"]]')
    where = f"{week} {language} RSV figure"
    raw = html.tostring(details, encoding="utf-8", with_tail=False)
    require(sha256(raw).hexdigest() == digest, f"{where}: figure SHA-256 mismatch")
    summary, = details.xpath("./summary")
    require(text(summary) == heading, f"{where}: unexpected figure heading")
    headers = [text(cell) for cell in details.xpath("./table/thead/tr/th")]
    test_col = headers.index(columns[2])
    require(tuple(headers[:2] + headers[test_col:test_col + 2]) == columns,
            f"{where}: unexpected date or Ontario columns")

    first = first_week or WEEKS[week] + timedelta(days=6)
    calendar = [first + timedelta(weeks=index) for index in range((week - first).days // 7 + 1)]
    by_code = {int(mmwr_week_code(day)[2:]): day for day in calendar}
    if language == "fr":
        if omitted_french_weeks is None:
            omitted_french_weeks = FRENCH_OMISSIONS.get(week, set())
        calendar = [day for day in calendar if day not in omitted_french_weeks]
    rows = {}
    for row in details.xpath("./table/tbody/tr"):
        values = [text(cell) for cell in row.xpath("./th|./td")]
        require(len(values) == len(headers), f"{where}: unexpected figure row width")
        day = by_code[int(values[0])]
        raw_day = values[1]
        day_format = "%Y-%m-%d" if raw_day[4] == "-" else "%d-%m-%Y"
        printed_day = datetime.strptime(raw_day, day_format).date()
        known_typo = language == "fr" and day == week and (week, printed_day) == FRENCH_DATE_TYPO
        require((printed_day == day or known_typo) and day not in rows,
                f"{where}: duplicate or mismatched figure date {raw_day!r} at {day}")
        tests = int(values[test_col].replace(" ", ""))
        require(tests >= 0, f"{where}: negative test count")
        percent = values[test_col + 1].replace(",", ".")
        rows[day] = (raw_day, tests, percent, rounding_bounds(tests, percent))
    require(list(rows) == calendar, f"{where}: unexpected season-to-date week coverage")
    return rows


def bilingual_bounds(english, french):
    """Reconcile the bilingual Ontario display once dates have been checked."""
    intervals = {}
    for day, (_, tests, percent, (lower, upper)) in english.items():
        if day in french:
            _, french_tests, french_percent, (fr_lower, fr_upper) = french[day]
            require(tests == french_tests, f"{day}: English and French figure tests differ")
            lower, upper = max(lower, fr_lower), min(upper, fr_upper)
            # Identical rates can have no integer solution at the printed precision.
            require(lower <= upper or Fraction(percent) == Fraction(french_percent),
                    f"{day}: bilingual percentages imply different detection counts")
        intervals[day] = (lower, upper) if lower <= upper else (None, None)
    return intervals


def reconcile(english, french):
    tables = {row[0]: row for row in audit_tables(english, french) if row[1] == PROVINCE}
    ledger = {date.fromisoformat(row["week_end"]): row for row in csv_rows(FIGURE_SOURCES)}
    require(list(ledger) == list(WEEKS), "unexpected edition calendar in figure source ledger")
    previous, previous_fr, previous_intervals = {}, {}, {}
    for week, source in ledger.items():
        filename = f"{week}.html"
        en = read_figure(english / filename, "en", week, source["en_figure3_sha256"])
        fr = read_figure(french / filename, "fr", week, source["fr_figure3_sha256"])
        intervals = bilingual_bounds(en, fr)
        weekly_tests, weekly_positive = tables[week][5:7]
        net = tables[week][-2:]
        current_lower, current_upper = intervals[week]
        require(en[week][1] == weekly_tests and current_lower is not None
                and current_lower <= weekly_positive <= current_upper,
                f"{week}: current Figure 3 pair differs from Table 1")

        changes = {}
        if net[0] is not None:
            for day, prior in previous.items():
                current = en[day]
                changed = prior[1:3] != current[1:3]
                if day in fr and day in previous_fr:
                    changed |= previous_fr[day][1:3] != fr[day][1:3]
                if changed:
                    lower, upper = intervals[day]
                    prior_lower, prior_upper = previous_intervals[day]
                    require(day in fr and day in previous_fr and None not in (lower, prior_lower)
                            and lower == upper and prior_lower == prior_upper,
                            f"{week}: revised pair for {day} lacks exact bilingual support")
                    changes[day] = (current[1] - prior[1], lower - prior_lower)
            total = tuple(sum(change[index] for change in changes.values()) for index in range(2))
            require(total == net, f"{week}: displayed prior-week changes differ from the Table 2 net")

        for day, (printed_day, tests, rate, _) in en.items():
            fr_day, _, fr_rate, _ = fr.get(day, (None, None, None, None))
            table_values = (weekly_tests, weekly_positive, *net) if day == week else (None,) * 4
            yield (week, day, mmwr_week_code(day), printed_day, fr_day, tests, rate, fr_rate,
                   *intervals[day], *changes.get(day, (None, None)), *table_values)
        previous, previous_fr, previous_intervals = en, fr, intervals


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("english", type=Path, help="English PHAC HTML issues as YYYY-MM-DD.html")
    parser.add_argument("french", type=Path, help="French PHAC HTML issues as YYYY-MM-DD.html")
    args = parser.parse_args()
    try:
        rows = list(reconcile(args.english, args.french))
    except (OSError, ValueError, KeyError, IndexError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
