#!/usr/bin/env python3
"""Bound Quebec's reported regional RSV RT-PCR counts across the 2016–17 cutoff."""

import argparse
import csv
from datetime import timedelta
from pathlib import Path
import subprocess
import sys

from audit_canada_rvdss_quebec_2016_17_assays import IMAGE_ROWS, SOURCE_LEDGER, WEEKS
from audit_canada_rvdss_quebec_region_naat import marginal_bounds
from check_canada_rvdss_quebec_assays import (
    DATA, GEOGRAPHIES, RSV_COUNTS, csv_rows, parse_counts, read_inspq_reports, sum_counts,
)
from check_canada_rvdss_quebec_regions import REGION_CODES, text_region_cells
from check_weekly_cutoffs import RETROSPECTIVE_CUTOFFS, compare_interval, define_periods


REGION_IMAGES = DATA / "canada-rvdss-quebec-2016-17-region-image-rows.csv"
FIELDS = (
    "week_start", "week_end", "strict_period", "rss", "group_rss",
    "reported_positive", "reported_tests", "group_status", "group_naat_status",
    "group_naat_positive", "group_naat_tests", "region_naat_tests_min",
    "region_naat_tests_max", "region_naat_positive_min", "region_naat_positive_max",
    "source_pdf", "source_mode",
)


def region_counts(cells, source):
    matches = [RSV_COUNTS.fullmatch(cell) for cell in cells]
    if len(matches) != len(REGION_CODES) or any(match is None for match in matches):
        raise ValueError(f"{source}: expected 18 printed regional RSV pairs")
    # Retain numerators above their denominators for the exclusion receipt.
    return dict(zip(REGION_CODES, (tuple(map(int, match.groups())) for match in matches), strict=True))


def audit(inspq_directory):
    transcriptions = csv_rows(REGION_IMAGES)
    images = {row["week_end"]: row for row in transcriptions}
    image_weeks = {row["week_end"] for row in csv_rows(SOURCE_LEDGER) if row["table_mode"] == "image"}
    if len(images) != len(transcriptions) or images.keys() != image_weeks:
        raise ValueError("INSPQ regional image dates do not match the source ledger")

    periods, ends = define_periods(*RETROSPECTIVE_CUTOFFS)
    for end, pdf, mode, methods, totals in read_inspq_reports(
        inspq_directory, weeks=WEEKS, source_ledger=SOURCE_LEDGER, image_rows=IMAGE_ROWS,
    ):
        if mode == "image":
            image = images[end.isoformat()]
            cells, printed_total = image["rss_pairs"].split(), image["printed_total"]
        else:
            cells, printed_total = text_region_cells(pdf)
        if parse_counts(printed_total) != totals[-1]:
            raise ValueError(f"{pdf.name}: the printed province pair differs between pages")

        regions = region_counts(cells, pdf.name)
        start = end - timedelta(days=6)
        period = compare_interval(end.year, start, end, periods, RETROSPECTIVE_CUTOFFS[0], ends)["strict_period"]
        rows = {}
        for (_, codes), assays, group in zip(GEOGRAPHIES[:-1], methods[:-1], totals[:-1], strict=True):
            group_regions = codes.split()
            pairs = [regions[code] for code in group_regions]
            status = "reconciled"
            if any(positive > tests for positive, tests in pairs):
                status = "invalid_regional_pair"
            elif sum_counts(pairs) != group:
                status = "group_total_mismatch"

            group_positive, group_tests = group
            group_naat_positive, group_naat_tests = assays[2]
            naat_status = "printed_dash" if group_naat_tests is None else "numeric"
            naat_positive, naat_tests = group_naat_positive or 0, group_naat_tests or 0
            for code, (positive, tests) in zip(group_regions, pairs, strict=True):
                bounds = (None,) * 4
                if status == "reconciled":
                    pos_min, pos_max = marginal_bounds(positive, group_positive, naat_positive)
                    neg_min, neg_max = marginal_bounds(
                        tests - positive, group_tests - group_positive, naat_tests - naat_positive,
                    )
                    bounds = (pos_min + neg_min, pos_max + neg_max, pos_min, pos_max)
                rows[code] = (
                    start, end, period, code, codes, positive, tests, status, naat_status,
                    group_naat_positive, group_naat_tests, *bounds, pdf.name, mode,
                )
        yield from (rows[code] for code in REGION_CODES)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("inspq", type=Path, help="original INSPQ PDFs from the 2016–17 assay source ledger")
    args = parser.parse_args()
    try:
        rows = list(audit(args.inspq))
    except (OSError, ValueError, KeyError, csv.Error, subprocess.SubprocessError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)


if __name__ == "__main__":
    main()
