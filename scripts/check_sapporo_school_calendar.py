#!/usr/bin/env python3
"""Compare verified Sapporo term gaps and statutory holidays on native training weeks."""

import argparse
from collections import defaultdict
import csv
from datetime import date, timedelta
from pathlib import Path
import sys

from check_analysis_inputs import load_manifest, verify_sha256
from check_surveillance_sources import japan_week_dates
from export_pilot_target_exposure import read_staged_weeks
from japan_holiday_calendar import SUBSET_FIELDS, read_calendar


DATA = Path(__file__).resolve().parents[1] / "data"
FIRST_SCHEDULED_TERM = date(2013, 4, 8)
HOLIDAYS = DATA / "pilots/japan-holidays"
DAY = timedelta(days=1)
INSTITUTIONS = ("primary", "kindergarten")
CEREMONIES = ("term1_end", "term2_start", "term2_end", "term3_start", "term3_end", "next_year_start")
FIELDS = (
    "diagnosis_year", "diagnosis_week", "week_start", "week_end", "statutory_weekdays",
    "school_year", "default_gap_weekdays", "any_gap_weekdays", "gap_statutory_overlap",
    "additional_gap_weekdays",
    *(f"{institution}_{field}" for institution in INSTITUTIONS for field in
      ("municipal_may_enrolment", "hokkaido_may_enrolment", "municipal_additional_pupil_days",
       "hokkaido_additional_pupil_days_upper")),
)


def schedules():
    groups = defaultdict(dict)
    with (DATA / "sapporo-municipal-term-schedules.csv").open(encoding="utf-8", newline="") as stream:
        for row in csv.DictReader(stream, strict=True):
            dates = [date.fromisoformat(row[field]) for field in CEREMONIES]
            if any(left >= right for left, right in zip(dates, dates[1:])):
                raise ValueError("school term ceremonies must be in date order")
            gaps = {left + i * DAY
                    for left, right in zip(dates[::2], dates[1::2], strict=True)
                    for i in range(1, (right - left).days)
                    if (left + i * DAY).weekday() < 5}
            key = int(row["school_year"]), row["institution"]
            if row["schedule"] in groups[key]:
                raise ValueError(f"{key}: duplicate schedule")
            groups[key][row["schedule"]] = (gaps, int(row["may_enrolment"]), int(row["hokkaido_may_enrolment"]))
    return groups


def pupil_days(group, eligible):
    default, municipal, hokkaido = group["municipal"]
    exceptions = [values for name, values in group.items() if name != "municipal"]
    remainder = municipal - sum(size for _, size, _ in exceptions)
    if not 0 < remainder <= municipal <= hokkaido or any(
        size <= 0 or total != hokkaido for _, size, total in exceptions
    ):
        raise ValueError("invalid May enrolment weights")
    known = len(eligible & default) * remainder
    known += sum(len(eligible & days) * size for days, size, _ in exceptions)
    return municipal, hokkaido, known, known + len(eligible) * (hokkaido - municipal)


def compare(bundle):
    weekly_pin = load_manifest()["unresolved"]["climate"]["weekly_panel_sha256"]
    rows = read_staged_weeks(bundle, ("source_week_code",), weekly_pin=weekly_pin)
    training = [row for row in rows if row["location_id"] == "JP-01" and row["strict_period"] == "train"]
    if len(training) != 207:
        raise ValueError("expected 207 complete Hokkaido training intervals")
    holiday_file = HOLIDAYS / "dates.csv"
    verify_sha256(holiday_file, (HOLIDAYS / "SHA256SUMS").read_text(encoding="ascii").split()[0])
    with holiday_file.open(encoding="utf-8", newline="") as stream:
        holidays = read_calendar(csv.reader(stream, strict=True), SUBSET_FIELDS, date.fromisoformat)
    groups = schedules()
    gaps_by_year = defaultdict(set)
    for (year, _), group in groups.items():
        for gaps, _, _ in group.values():
            gaps_by_year[year].update(gaps)

    output = []
    for row in training:
        year = int(row["source_week_year"])
        week = int(row["source_week_code"].removesuffix("週"))
        start, end = japan_week_dates(year, week)
        if (start.isoformat(), end.isoformat()) != (row["week_start"], row["week_end"]):
            raise ValueError(f"{year} W{week}: diagnosis interval disagrees with the staged panel")
        weekdays = {start + i * DAY for i in range(5)}
        eligible = weekdays - holidays.keys()
        prefix = (year, week, start, end, len(weekdays) - len(eligible))
        if start < FIRST_SCHEDULED_TERM:
            output.append(prefix)
            continue

        # A spring gap after 1 April retains the preceding timetable's May weights.
        active_years = [year for year, days in gaps_by_year.items() if weekdays & days]
        if len(active_years) > 1:
            raise ValueError(f"{start}: term gaps from two school years in one week")
        school_year = active_years[0] if active_years else start.year - int(start.month < 4)
        default_days = set().union(*(groups[school_year, institution]["municipal"][0] for institution in INSTITUTIONS))
        all_days = gaps_by_year[school_year]
        counts = (len(default_days & weekdays), len(all_days & weekdays),
                  len(all_days & weekdays & holidays.keys()), len(all_days & eligible))
        weighted = tuple(value for institution in INSTITUTIONS
                         for value in pupil_days(groups[school_year, institution], eligible))
        output.append((*prefix, school_year, *counts, *weighted))
    return output


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="directory produced by stage_first_panel.py")
    args = parser.parse_args()
    try:
        rows = compare(args.bundle)
    except (OSError, ValueError, KeyError, TypeError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(row + ("",) * (len(FIELDS) - len(row)) for row in rows)


if __name__ == "__main__":
    main()
