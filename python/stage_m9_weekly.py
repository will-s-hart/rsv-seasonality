#!/usr/bin/env python3
"""Stage 2013–2017 weekly RSV surveillance for the M9 analysis bundle."""

import argparse
import csv
from datetime import date, timedelta
from pathlib import Path
import sys
from tempfile import NamedTemporaryFile
from unicodedata import normalize

import check_surveillance_sources as native


LOCATIONS = Path(__file__).resolve().parents[1] / "data" / "m9" / "locations.csv"
FIRST_YEAR = 2013
LAST_YEAR = 2017
YEARS = range(FIRST_YEAR, LAST_YEAR + 1)
CDC_FIELDS = {"repweekcode", "repweekdate", "hhs_region", "rsvpos", "rsvtest", "outlier"}
WEEKLY_FIELDS = (
    "location_id", "week_start", "week_end", "source_week_year", "source_week_code",
    "count", "denominator", "source_outlier", "coverage", "split",
)
SUPPRESSED = {"*", "suppressed"}
ONE_WEEK = timedelta(days=7)
SPLITS = (
    ("train", date(FIRST_YEAR, 1, 1), date(2016, 12, 31)),
    ("tune", date(LAST_YEAR, 1, 1), date(LAST_YEAR, 12, 31)),
)


def parse_number(value, label):
    if isinstance(value, str):
        value = value.strip().casefold()
        if value in SUPPRESSED:
            return None, True
        if value == "":
            return None, False
        if value.isascii() and value.isdecimal():
            value = int(value)
    if value is None:
        return None, False
    return native.integer_counts([value], label)[0], False


def read_cdc(path, week_ends):
    observations = {}
    regions = {str(region) for region in native.HHS_REGIONS}
    with path.open(encoding="utf-8-sig", newline="") as stream:
        reader = csv.DictReader(stream, strict=True)
        fields = reader.fieldnames or []
        native.require(
            len(fields) == len(CDC_FIELDS) and set(fields) == CDC_FIELDS,
            "expected the six-column 2013–2017 CDC PCR export",
        )
        for row in reader:
            label = f"{path.name}:{reader.line_num}"
            native.require(None not in row and None not in row.values(), f"{label}: malformed row")
            region = row["hhs_region"]
            native.require(region in regions, f"{label}: invalid HHS region")
            end = native.nrevss_report_week(row["repweekdate"], row["repweekcode"])
            native.require(end in week_ends, f"{label}: expected a 2013–2017 MMWR week")
            key = region, end
            native.require(key not in observations, f"{label}: duplicate region and week")
            observations[key] = row["rsvpos"], row["rsvtest"], row["outlier"]
    return observations


def read_nesid_cases(directory, year, weeks):
    with native.workbook(directory, year, "8-1") as (names, read_cases):
        return {
            week: (code, native.nesid_case_values(read_cases, code, f"{year} week {week}"))
            for week, code in native.nesid_case_weeks(year, weeks, names)
        }


def japan_weeks(directory):
    unmatched = (None,) * len(native.NESID_AREAS)
    for year in YEARS:
        start, _ = native.japan_week_dates(year, 1)
        next_start, _ = native.japan_week_dates(year + 1, 1)
        weeks = (next_start - start) // ONE_WEEK
        sites = None
        if directory is not None and (directory / native.workbook_name(year, "14-1")).is_file():
            _, sites = native.read_nesid_sites(directory, year)
        cases = {}
        if directory is not None and (directory / native.workbook_name(year, "8-1")).is_file():
            cases = read_nesid_cases(directory, year, weeks)
        for week in range(1, weeks + 1):
            start, end = native.japan_week_dates(year, week)
            code, counts = cases.get(week, ("", unmatched))
            denominators = unmatched
            if sites is not None:
                denominators = native.nesid_site_values(sites, week)
                code = code or sites[4][week + 2].partition("週")[0] + "週"
            yield start, end, year, code, counts, denominators, bool(cases) or sites is not None


def weekly_row(location, start, end, year, code, values):
    split = next((name for name, first, last in SPLITS if first <= start and end <= last), "")
    count = denominator = outlier = None
    coverage = "absent"
    if values is not None:
        label = f"{location} {start}"
        count, count_suppressed = parse_number(values[0], f"{label} positives or cases")
        denominator, denom_suppressed = parse_number(values[1], f"{label} exposure")
        outlier, _ = parse_number(values[2], f"{label} outlier flag")
        if location.startswith("hhs"):
            native.require(outlier in (None, 0, 1), f"{label}: invalid outlier flag")
            if count is not None and denominator is not None:
                native.require(count <= denominator, f"{label}: positives exceed tests")
        if count_suppressed or denom_suppressed:
            coverage = "suppressed"
        elif count is None or denominator is None:
            coverage = "incomplete"
        else:
            coverage = "present"
    return location, start, end, year, code, count, denominator, outlier, coverage, split


def read_nesid_pilot_exports(paths):
    observations = {}
    fields = {
        "location_id", "source_id", "source_version", "week_start", "week_end",
        "source_week_code", "strict_period", "denominator_kind", "denominator", "count",
    }
    for path in paths:
        with path.open(encoding="utf-8-sig", newline="") as stream:
            reader = csv.DictReader(stream, strict=True)
            native.require(fields <= set(reader.fieldnames or ()), f"{path.name}: incomplete pilot header")
            for row in reader:
                location = row["location_id"]
                if location not in {"JP-01", "JP-47"}:
                    continue
                start = date.fromisoformat(row["week_start"])
                end = date.fromisoformat(row["week_end"])
                year, week, _ = start.isocalendar()
                label = f"{path.name}: {location} {start}"
                native.require(
                    year in YEARS and (start, end) == native.japan_week_dates(year, week),
                    f"{label}: expected a native 2013–2017 week",
                )
                native.require(
                    row["source_id"] == "NESID" and row["source_version"] == f"final_annual_{year}"
                    and row["denominator_kind"] == "paediatric_sentinel_sites",
                    f"{label}: expected the final annual NESID observation",
                )
                code = row["source_week_code"]
                native.require(normalize("NFKC", code) == f"{week}週", f"{label}: inconsistent week label")
                values = row["count"], row["denominator"], None
                observation = weekly_row(location, start, end, year, code, values)
                native.require(
                    observation[-1] and observation[-1] == row["strict_period"]
                    and observation[-2] == "present" and observation[6] > 0,
                    f"{label}: expected an eligible training or tuning observation",
                )
                key = location, start
                native.require(key not in observations, f"{label}: duplicate pilot observation")
                observations[key] = observation
    return observations


def weekly_rows(cdc_path, nesid_dir, nesid_pilot_exports=(), *, locations=LOCATIONS):
    first_end = native.mmwr_year_start(FIRST_YEAR) + timedelta(days=6)
    last_end = native.mmwr_year_start(LAST_YEAR + 1) - timedelta(days=1)
    cdc_ends = tuple(
        first_end + week * ONE_WEEK for week in range((last_end - first_end) // ONE_WEEK + 1)
    )
    cdc = read_cdc(cdc_path, set(cdc_ends))
    japan = list(japan_weeks(nesid_dir))
    pilot = read_nesid_pilot_exports(nesid_pilot_exports)

    with locations.open(encoding="utf-8", newline="") as stream:
        for location in csv.DictReader(stream):
            location_id = location["location_id"]
            region = location["source_region_id"]
            if location["source_calendar"] == "japan_diagnosis":
                index = int(region)
                for start, end, year, code, counts, sites, published in japan:
                    if not published and (location_id, start) in pilot:
                        yield pilot[location_id, start]
                    else:
                        values = (counts[index], sites[index], None) if published else None
                        yield weekly_row(location_id, start, end, year, code, values)
            else:
                for end in cdc_ends:
                    start, _ = native.week_dates(end)
                    code = native.mmwr_week_code(end)
                    yield weekly_row(
                        location_id, start, end, 2000 + int(code[:2]), code, cdc.get((region, end)),
                    )


def stage_weekly(cdc_path, nesid_dir, output, nesid_pilot_exports=(), *, locations=LOCATIONS):
    japan_paths = [] if nesid_dir is None else [
        nesid_dir / native.workbook_name(year, table)
        for year in YEARS for table in ("8-1", "14-1")
    ]
    inputs = [cdc_path, locations, *japan_paths, *nesid_pilot_exports]
    native.require(
        output.resolve() not in {path.resolve() for path in inputs},
        "output must be separate from the source files",
    )
    output.parent.mkdir(parents=True, exist_ok=True)
    temporary = None
    try:
        with NamedTemporaryFile(
            mode="w", dir=output.parent, encoding="utf-8", newline="", delete=False,
        ) as stream:
            temporary = Path(stream.name)
            writer = csv.writer(stream, lineterminator="\n")
            writer.writerow(WEEKLY_FIELDS)
            writer.writerows(weekly_rows(cdc_path, nesid_dir, nesid_pilot_exports, locations=locations))
        temporary.replace(output)
    finally:
        if temporary is not None:
            temporary.unlink(missing_ok=True)

    missing = [path.name for path in japan_paths if not path.is_file()]
    if nesid_dir is None:
        print("Weekly surveillance: Japan workbooks were not supplied.", file=sys.stderr)
    elif missing:
        print(f"Weekly surveillance: missing NESID workbooks: {', '.join(missing)}", file=sys.stderr)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cdc-pcr", required=True, type=Path, help="filtered historical PCR CSV")
    parser.add_argument("--nesid-dir", type=Path, help="directory of finalized NESID annual workbooks")
    parser.add_argument("--nesid-pilot-export", action="append", default=[], type=Path,
                        help="training or tuning export for the two pilot prefectures")
    parser.add_argument("--locations", type=Path, default=LOCATIONS, help="bundle geography CSV")
    parser.add_argument("--output", required=True, type=Path, help="path for the staged weekly CSV")
    args = parser.parse_args()
    try:
        stage_weekly(args.cdc_pcr, args.nesid_dir, args.output,
                     args.nesid_pilot_export, locations=args.locations)
    except (ValueError, OSError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")


if __name__ == "__main__":
    main()
