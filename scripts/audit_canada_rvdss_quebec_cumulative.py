#!/usr/bin/env python3
"""Reconcile Quebec's original 2015–16 weekly and cumulative RSV issues."""

import argparse
import csv
from pathlib import Path
from subprocess import SubprocessError
import sys

from audit_canada_rvdss_quebec_2015_16_season import audit as audit_weekly
from check_canada_rvdss_ontario_vintages import CUMULATIVE_PINS, cumulative_rows
from check_canada_rvdss_quebec_assays import (
    FIELDS as WEEKLY_FIELDS,
    GEOGRAPHIES,
    PHAC_LEDGER,
    csv_rows,
    phac_table_counts,
    sum_counts,
)
from check_surveillance_sources import require


GROUPS = tuple(name for name, _ in GEOGRAPHIES[:-1])
PROVINCE = GEOGRAPHIES[-1][0]
FIELDS = (
    "week_end", "phac_label", "inspq_weekly_detections", "inspq_weekly_tests",
    "phac_weekly_detections", "phac_weekly_tests", "phac_cumulative_detections",
    "phac_cumulative_tests", "phac_net_detections_beyond_weekly",
    "phac_net_tests_beyond_weekly",
)


def check_group_totals(week, table, pairs):
    require(all(0 <= detections <= tests for detections, tests in pairs.values()),
            f"{week} {table}: invalid detection and test pair")
    require(sum_counts(pairs[group] for group in GROUPS) == pairs[PROVINCE],
            f"{week} {table}: Quebec group counts differ from the province")


def audit(inspq_directory, phac_directory):
    by_week = {}
    for _, *row in audit_weekly(inspq_directory, phac_directory):
        record = dict(zip(WEEKLY_FIELDS, row, strict=True))
        by_week.setdefault(record["week_end"], {})[record["phac_label"]] = record

    weekly_pins = {row["week_end"]: row for row in csv_rows(PHAC_LEDGER)}
    cumulative_pins = csv_rows(CUMULATIVE_PINS)
    require([row["week_end"] for row in cumulative_pins] == [week.isoformat() for week in by_week],
            "Federal cumulative pins and the verified weekly calendar differ")
    previous = dict.fromkeys((*GROUPS, PROVINCE), (0, 0))
    for (week, records), pin in zip(by_week.items(), cumulative_pins, strict=True):
        path = phac_directory / weekly_pins[week.isoformat()]["filename"]
        table = cumulative_rows(path, path.read_bytes(), pin["table2_sha256"], week)
        cumulative = phac_table_counts(table, path.name)
        weekly = {name: (row["phac_positive"], row["phac_tests"]) for name, row in records.items()}
        check_group_totals(week, "Table 1", weekly)
        check_group_totals(week, "Table 2", cumulative)
        for name, record in records.items():
            net = tuple(current - prior - observed for current, prior, observed in
                        zip(cumulative[name], previous[name], weekly[name], strict=True))
            yield (week, name, record["inspq_positive"], record["inspq_tests"],
                   *weekly[name], *cumulative[name], *net)
        previous = cumulative


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("inspq", type=Path, help="52 original INSPQ PDFs named in the Quebec source ledgers")
    parser.add_argument("phac", type=Path, help="52 original PHAC HTML issues named in the early source ledger")
    args = parser.parse_args()
    try:
        rows = list(audit(args.inspq, args.phac))
    except (OSError, ValueError, KeyError, IndexError, ImportError, csv.Error, SubprocessError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
