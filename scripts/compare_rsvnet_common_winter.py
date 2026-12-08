#!/usr/bin/env python3
"""Compare the prespecified RSV-NET and NREVSS peak dates for winter 2018–19."""

import argparse
from collections import defaultdict
import csv
from datetime import date, datetime, timedelta
from decimal import Decimal, InvalidOperation
from fractions import Fraction
from hashlib import sha256
from io import StringIO
import json
from pathlib import Path

from check_rsvnet_timing_support import AGE_GROUPS
from check_surveillance_sources import CDC_EXPORT, load_pins
from check_weekly_cutoffs import parse_date
from summarize_nrevss_assays import load_pinned_groups


SEASON = "2018-19"
SITE_REGIONS = {"CT": 1, "MI": 5, "MN": 5}
FIRST_END, LAST_END = date(2018, 10, 13), date(2019, 4, 27)
WEEK_ENDS = tuple(FIRST_END + timedelta(days=offset) for offset in range(0, (LAST_END - FIRST_END).days + 1, 7))
SOURCE_FILTERS = {
    "season": SEASON,
    "date_type": "Week Ending Date",
    "data_type": "Weekly Rate",
    "estimate_type": "Rate per 100,000",
    "rate_type": "Observed",
    "race": "All",
    "sex": "All",
}
REQUIRED_FIELDS = {*SOURCE_FILTERS, "date", "state", "age_category", "estimate"}


def parse_rate(value):
    try:
        rate = Decimal(value)
    except InvalidOperation:
        return None
    return rate if rate.is_finite() and rate >= 0 else None


def read_observed_rates(data):
    reader = csv.DictReader(StringIO(data.decode("utf-8"), newline=""), strict=True)
    fields = reader.fieldnames or ()
    if len(fields) != len(set(fields)) or not REQUIRED_FIELDS.issubset(fields):
        raise ValueError("expected RSV-NET rate, date and stratum fields")
    series = defaultdict(lambda: defaultdict(list))
    for row in reader:
        if None in row or None in row.values():
            raise ValueError(f"incomplete RSV-NET row at line {reader.line_num}")
        if any(row[field] != value for field, value in SOURCE_FILTERS.items()):
            continue
        site, age = row["state"], row["age_category"]
        if site not in SITE_REGIONS or age not in AGE_GROUPS:
            continue
        end = parse_date(row["date"])
        if end in WEEK_ENDS:
            series[site, age][end].append(parse_rate(row["estimate"]))
    return series


def peak_dates(values):
    highest = max(values)
    if highest == min(values):
        return []
    return [end for end, value in zip(WEEK_ENDS, values, strict=True) if value == highest]


def compare_pair(admissions, pcr):
    issues = []
    rates, positivity, flagged = [], [], []
    for end in WEEK_ENDS:
        records = admissions.get(end, ())
        if not records:
            issues.append({"stream": "RSV-NET", "week_end": end, "reason": "missing_rate"})
        elif len(records) > 1:
            issues.append({"stream": "RSV-NET", "week_end": end, "reason": "duplicate_rate"})
        elif records[0] is None:
            issues.append({"stream": "RSV-NET", "week_end": end, "reason": "invalid_rate"})
        else:
            rates.append(records[0])

        if end not in pcr:
            issues.append({"stream": "NREVSS PCR", "week_end": end, "reason": "missing_pair"})
            continue
        detections, tests, source_flag = pcr[end]
        if tests <= 0 or not 0 <= detections <= tests:
            issues.append({"stream": "NREVSS PCR", "week_end": end, "reason": "invalid_pair"})
        else:
            positivity.append(Fraction(detections, tests))
        if source_flag:
            flagged.append(end)

    result = {"pcr_flagged_weeks": flagged, "issues": issues}
    if issues:
        return {**result, "status": "unavailable"}

    admission_peaks, pcr_peaks = peak_dates(rates), peak_dates(positivity)
    result.update(rsvnet_peak_weeks=admission_peaks, pcr_peak_weeks=pcr_peaks)
    if not admission_peaks or not pcr_peaks:
        return {**result, "status": "flat_series"}

    rsvnet_edges = [end for end in admission_peaks if end in (FIRST_END, LAST_END)]
    pcr_edges = [end for end in pcr_peaks if end in (FIRST_END, LAST_END)]
    return {
        **result,
        "status": "boundary_limited" if rsvnet_edges or pcr_edges else "available",
        "rsvnet_edge_peaks": rsvnet_edges,
        "pcr_edge_peaks": pcr_edges,
        "earliest_peak_difference_weeks": (admission_peaks[0] - pcr_peaks[0]).days // 7,
        "min_peak_difference_weeks": (admission_peaks[0] - pcr_peaks[-1]).days // 7,
        "max_peak_difference_weeks": (admission_peaks[-1] - pcr_peaks[0]).days // 7,
    }


def compare_winter(rsvnet, groups):
    return [{
        "site": site, "age_category": age, "hhs_region": region, "primary_age": age == AGE_GROUPS[0],
        **compare_pair(rsvnet.get((site, age), {}), groups.get(("PCR", region), {})),
    } for site, region in SITE_REGIONS.items() for age in AGE_GROUPS]


def parse_timestamp(value):
    instant = datetime.fromisoformat(value)
    if instant.utcoffset() is None:
        raise argparse.ArgumentTypeError("include a timezone offset or Z in the timestamp")
    return instant.isoformat()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("rsvnet", type=Path, help="frozen RSV-NET CSV with observed rates and stratum fields")
    parser.add_argument("nrevss", type=Path, help="historical NREVSS CSV matching the repository pin")
    parser.add_argument("--rsvnet-sha256", required=True, help="SHA-256 recorded for the frozen RSV-NET input")
    parser.add_argument("--rsvnet-extracted-at", required=True, type=parse_timestamp)
    parser.add_argument("--rsvnet-updated-at", required=True, type=parse_timestamp)
    parser.add_argument("--protocol-ref", required=True, help="frozen comparison protocol ref")
    args = parser.parse_args()
    try:
        data = args.rsvnet.read_bytes()
        digest = sha256(data).hexdigest()
        if digest != args.rsvnet_sha256.lower():
            raise ValueError(f"RSV-NET SHA-256 mismatch (expected {args.rsvnet_sha256}, got {digest})")
        groups, _ = load_pinned_groups(args.nrevss, week_ends=WEEK_ENDS)
        report = {
            "protocol_ref": args.protocol_ref,
            "season": SEASON,
            "first_week_end": FIRST_END,
            "last_week_end": LAST_END,
            "expected_weeks_per_pair": len(WEEK_ENDS),
            "rsvnet_sha256": digest,
            "rsvnet_extracted_at": args.rsvnet_extracted_at,
            "rsvnet_updated_at": args.rsvnet_updated_at,
            "nrevss_sha256": load_pins()[CDC_EXPORT],
            "pairs": compare_winter(read_observed_rates(data), groups),
        }
    except (OSError, ValueError, KeyError, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(report, indent=2, ensure_ascii=False, default=date.isoformat))


if __name__ == "__main__":
    main()
