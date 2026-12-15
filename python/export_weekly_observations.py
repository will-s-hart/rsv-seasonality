#!/usr/bin/env python3
"""Export the audited 2013–2019 RSV weekly observation grid as UTF-8 CSV."""

import argparse
import csv
from datetime import date
from pathlib import Path
import stat
import sys
from tempfile import NamedTemporaryFile
from typing import NamedTuple, Optional

import check_surveillance_sources as audit
from check_weekly_cutoffs import RETROSPECTIVE_CUTOFFS, compare_interval, define_periods


PANEL_COLUMNS = ("label_period", "strict_period", "strict_status", "crossed_cutoffs")


class Observation(NamedTuple):
    source_id: str
    source_version: str
    source_vintage: Optional[date]
    source_calendar: str
    source_week_year: int
    source_week_code: str
    week_start: date
    week_end: date
    region_id: str
    region_label: str
    observation_type: str
    method: Optional[str]
    count: Optional[int]
    denominator_kind: str
    denominator: Optional[int]
    coverage: str
    source_outlier: Optional[int]
    positivity: Optional[float]


def nesid_observations(directory):
    for year in audit.YEARS:
        weeks, sites = audit.read_nesid_sites(directory, year)
        with audit.workbook(directory, year, "8-1") as (names, read_cases):
            for week, code, counts, denominators in audit.nesid_week_counts(
                year, weeks, sites, names, read_cases
            ):
                start, end = audit.japan_week_dates(year, week)
                for region, label in enumerate(audit.NESID_AREAS[1:], start=1):
                    yield Observation(
                        source_id="NESID",
                        source_version=f"final_annual_{year}",
                        source_vintage=None,
                        source_calendar="japan_diagnosis",
                        source_week_year=year,
                        source_week_code=code,
                        week_start=start,
                        week_end=end,
                        region_id=f"{region:02d}",
                        region_label=label,
                        observation_type="rsv_case_notifications",
                        method=None,
                        count=counts[region],
                        denominator_kind="paediatric_sentinel_sites",
                        denominator=denominators[region],
                        coverage="present",
                        source_outlier=None,
                        positivity=None,
                    )


def nrevss_observations(directory):
    groups, codes, _ = audit.read_nrevss(directory)
    week_ends = audit.nrevss_week_ends()
    for (method, region), observations in groups.items():
        for week_end in week_ends:
            start, end = audit.week_dates(week_end)
            code = codes[end]
            values = observations.get(end)
            count, denominator, outlier = values if values is not None else (None, None, None)
            yield Observation(
                source_id="NREVSS:52kb-ccu2",
                source_version="historical_public_use_2022",
                source_vintage=date(2022, 10, 21),
                source_calendar="cdc_mmwr",
                source_week_year=2000 + int(code[:2]),
                source_week_code=code,
                week_start=start,
                week_end=end,
                region_id=str(region),
                region_label=f"HHS Region {region}",
                observation_type="rsv_test_detections",
                method=method,
                count=count,
                denominator_kind="reported_tests",
                denominator=denominator,
                coverage="present" if values is not None else "absent",
                source_outlier=outlier,
                positivity=count / denominator if denominator else None,
            )


def panel_rows(rows, us_regions):
    window_start = RETROSPECTIVE_CUTOFFS[0]
    periods, period_ends = define_periods(*RETROSPECTIVE_CUTOFFS)
    for row in rows:
        if row.source_id != "NESID" and (
            row.method != "PCR" or int(row.region_id) not in us_regions
        ):
            continue
        assignment = compare_interval(
            row.source_week_year, row.week_start, row.week_end, periods, window_start, period_ends,
        )
        yield (
            *row,
            assignment["label_period"], assignment["strict_period"], assignment["strict_status"],
            ",".join(assignment["crossed_cutoffs"]),
        )


def write_observations(directory, stream, panel_regions=None):
    audit.verify_inputs(directory)
    rows = [*nesid_observations(directory), *nrevss_observations(directory)]
    writer = csv.writer(stream, lineterminator="\n")
    if panel_regions is None:
        writer.writerow(Observation._fields)
        writer.writerows(rows)
    else:
        writer.writerow((*Observation._fields, *PANEL_COLUMNS))
        writer.writerows(panel_rows(rows, panel_regions))


def write_output_file(directory, destination, panel_regions=None):
    destination = destination.parent.resolve() / destination.name
    source_paths = {(directory / name).resolve() for name in audit.source_filenames()}
    if destination.resolve() in source_paths:
        raise ValueError(f"{destination}: output destination must not be an audit source file")

    temporary = None
    try:
        with NamedTemporaryFile(
            mode="w", encoding="utf-8", newline="", dir=destination.parent,
            prefix=".weekly-observations-", suffix=".tmp", delete=False,
        ) as stream:
            temporary = Path(stream.name)
            write_observations(directory, stream, panel_regions)

        try:
            mode = destination.lstat().st_mode
        except FileNotFoundError:
            pass  # A new output keeps the temporary file's private permissions.
        else:
            if not stat.S_ISREG(mode):
                raise ValueError(f"{destination}: output destination must be a regular file")
            temporary.chmod(mode & 0o777)
        temporary.replace(destination)
        temporary = None
    finally:
        if temporary is not None:
            temporary.unlink(missing_ok=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path, help="local source directory from the audit note")
    parser.add_argument(
        "-o", "--output", type=Path,
        help="write to a CSV file by atomic replacement (default: write to stdout)",
    )
    parser.add_argument(
        "--panel-us-pcr-regions", metavar="REGION", type=int, choices=audit.HHS_REGIONS, nargs="+",
        help="stage every Japan prefecture and PCR for the listed HHS regions with split assignments",
    )
    args = parser.parse_args()
    panel_regions = None
    if args.panel_us_pcr_regions is not None:
        panel_regions = set(args.panel_us_pcr_regions)
        if len(panel_regions) != len(args.panel_us_pcr_regions):
            parser.error("--panel-us-pcr-regions requires distinct HHS region codes")
    if args.output is None:
        sys.stdout.reconfigure(encoding="utf-8", newline="")
        write_observations(args.directory, sys.stdout, panel_regions)
    else:
        write_output_file(args.directory, args.output, panel_regions)


if __name__ == "__main__":
    main()
