#!/usr/bin/env python3
"""Reconcile captured prefectural weekly reports with pinned national releases."""

import argparse
from base64 import b32encode
from collections import Counter, defaultdict
import csv
from datetime import date, timedelta
from hashlib import sha1
from io import StringIO
import json
from math import isclose
from pathlib import Path
import re
from unicodedata import normalize

from lxml import html

import check_surveillance_sources as audit
from check_japan_preliminary_sentinel_sites import (
    PEDIATRIC_CONTROLS, archived_rows, parse_pair, site_bounds, verified_bytes,
)
from check_japan_regional_sentinel_sites import DATA, hokkaido_pairs


DISEASES = (*PEDIATRIC_CONTROLS, audit.RSV)
CODES = dict(zip(DISEASES, ("601", "602", "603", "604", "605", "606", "607", "610", "612", "613")))
PREFECTURE = "北海道"


def read_ledger(filename):
    with (DATA / filename).open(encoding="utf-8", newline="") as stream:
        return list(csv.DictReader(stream))


def week_id(year, week):
    return f"{year}-W{week:02d}"


def page_weeks(contents, label):
    document = html.fromstring(contents)
    dates = []
    for paragraph in document.xpath("//p"):
        value = " ".join(paragraph.text_content().split()).removesuffix("?")
        match = re.fullmatch(
            r"(\d{4})年第(\d{1,2})週\s*[\[(](?:\d{4}年)?(\d{1,2})月(\d{1,2})日"
            r"(?:～|から)(?:\d{4}年)?(\d{1,2})月(\d{1,2})日[)\]]", value,
        )
        if match:
            dates.append(tuple(map(int, match.groups())))
    audit.require(bool(dates) and len(set(dates)) == 1, f"{label}: inconsistent page date")
    year, week, start_month, start_day, end_month, end_day = dates[0]
    start, end = audit.japan_week_dates(year, week)
    audit.require(
        (start.month, start.day, end.month, end.day) == (start_month, start_day, end_month, end_day)
        and end <= date.fromisoformat(f"{label[:4]}-{label[4:6]}-{label[6:8]}"),
        f"{label}: page date and diagnosis calendar disagree",
    )

    tables = document.xpath('//table[caption[normalize-space(.)="小児科定点"]]')
    if not tables:
        raw = " ".join(document.text_content().split())
        rates = [re.findall(re.escape(name) + r" \[定点当り (\d+\.\d{2}) 人\]", raw)
                 for name in DISEASES]
        audit.require(all(len(values) == 1 for values in rates), f"{label}: incomplete rate list")
        return {week_id(year, week): tuple(parse_pair("0", values[0], label)[1]
                                           for values in rates)}, "latest_only"

    audit.require(len(tables) == 1, f"{label}: repeated paediatric table")
    rows = [[" ".join(cell.text_content().split()) for cell in row.xpath("./th|./td")]
            for row in tables[0].xpath(".//tr")]
    expected_weeks = [(end - timedelta(weeks=lag)).isocalendar()[:2] for lag in range(5, -1, -1)]
    headers, *body = rows
    audit.require(
        headers[:7] == ["疾病名", *(f"{prior_week}週" for _, prior_week in expected_weeks)]
        and headers[7:] == ["平均", "対平均", "対前週"]
        and [row[0] for row in body] == list(DISEASES)
        and all(len(row) == len(headers) for row in body),
        f"{label}: paediatric table has unexpected rows or week columns",
    )
    return {
        week_id(*key): tuple(parse_pair("0", row[column], label)[1] for row in body)
        for column, key in enumerate(expected_weeks, start=1)
    }, "rolling"


def legacy_pairs(contents, label):
    rows = list(csv.reader(StringIO(contents.decode("cp932"), newline="")))
    year, week = map(int, re.fullmatch(r"(\d{4})年 第(\d{2})週", rows[0][0]).groups())
    areas = [row for row in rows[5:] if row]
    indices = [rows[1].index(name) for name in DISEASES]
    audit.require(
        rows[4][0] == PREFECTURE and len(areas) == len({row[0] for row in areas}) == 30
        and all(rows[2][i:i + 2] == ["報告数", "定点当たり"] for i in indices),
        f"{label}: unexpected area or measure headers",
    )
    pairs = tuple(parse_pair(*rows[4][i:i + 2], label) for i in indices)
    for i, pair in zip(indices, pairs):
        area_pairs = [parse_pair(*area[i:i + 2], label) for area in areas]
        audit.require(sum(value[0] for value in area_pairs if value) == case_count(pair),
                      f"{label}: area notifications do not sum to the prefectural total")
    return week_id(year, week), pairs


def case_count(pair):
    return pair[0] if pair else 0


def rate_vector(pairs):
    return tuple(pair[1] if pair else 0 for pair in pairs)


def surveillance_context(pairs, label):
    low, high = site_bounds([pair for pair in pairs[:-1] if pair], label)
    return {"rsv_cases": case_count(pairs[-1]), "sites_min": low, "sites_max": high}


def preliminary_pairs(directory, entry, key):
    year, week = int(key[:4]), int(key[-2:])
    contents = verified_bytes(directory / f"{key}.csv", entry["csv_sha256"])
    compiled, cols, rows = archived_rows(contents, year, week)
    audit.require(compiled.isoformat() == entry["compiled_on"] and rows[1][0] == PREFECTURE,
                  f"{key}: unexpected date or area in national weekly CSV")
    return tuple(parse_pair(*rows[1][col:col + 2], key)
                 if rows[1][col + 1] else (int(rows[1][col]), None) for col in cols)


def final_weeks(directory, keys):
    pins = audit.load_pins()
    group = defaultdict(list)
    for key in keys:
        group[int(key[:4])].append(key)

    result = {}
    for year, year_keys in sorted(group.items()):
        tables = ("8-1", "14-1", "8-2") if year >= 2018 else ("8-1", "14-1")
        for table in tables:
            filename = audit.workbook_name(year, table)
            verified_bytes(directory / filename, pins[filename])
        _, sites = audit.read_nesid_sites(directory, year)
        with audit.workbook(directory, year, "8-1") as (sheets, read_cases):
            for key in year_keys:
                week = int(key[-2:])
                rows = read_cases(sheets[week], 8)
                cols = [next(i for i, name in enumerate(rows[4]) if str(name).startswith(disease))
                        for disease in DISEASES]
                audit.require(int(normalize("NFKC", sheets[week]).removesuffix("週")) == week
                              and rows[7][1] == audit.NESID_AREAS[1], f"{key}: wrong case row")
                counts = audit.integer_counts([rows[7][i] for i in cols], key)
                denominator, = audit.integer_counts([sites[6][week + 2]], key, 1)
                result[key] = counts, denominator
        if year >= 2018:
            with audit.workbook(directory, year, "8-2") as (sheets, read_rates):
                for key in year_keys:
                    week = int(key[-2:])
                    rows = read_rates(sheets[week], 8)
                    counts, denominator = result[key]
                    audit.require(int(normalize("NFKC", sheets[week]).removesuffix("週")) == week
                                  and rows[7][1] == audit.NESID_AREAS[1], f"{key}: wrong rate row")
                    for disease, count in zip(DISEASES, counts):
                        column = next(i for i, name in enumerate(rows[4]) if str(name).startswith(disease))
                        audit.require(isclose(rows[7][column], count / denominator, abs_tol=1e-10),
                                      f"{key}: final {disease} count, rate and exposure disagree")
    return result


def regional_weeks(directory, keys):
    pins = {row["filename"]: row["sha256"] for ledger in (
        "japan-regional-sentinel-sources.csv", "hokkaido-sentinel-revision-sources.csv",
    ) for row in read_ledger(ledger)}
    by_week = defaultdict(list)
    for year in sorted({int(key[:4]) for key in keys}):
        ending_week = date(year, 12, 28).isocalendar().week
        weeks = range(1, ending_week + 1)
        for disease, code in CODES.items():
            filename = f"hh-{code}-{year}.csv"
            pairs = hokkaido_pairs(verified_bytes(directory / filename, pins[filename]),
                                   disease, year, weeks)
            for week in weeks:
                by_week[week_id(year, week)].append(pairs[week][PREFECTURE])
    return by_week


def changed_diseases(left, right):
    return [name for name, before, after in zip(DISEASES, left, right) if before != after]


def inspect(captures, preliminary, regional, final):
    by_week = defaultdict(list)
    coverage = Counter()
    legacy = []
    for entry in read_ledger("hokkaido-weekly-vintage-captures.csv"):
        if entry["replay_status"] != "exact":
            coverage["excluded_archive_rows"] += 1
            continue
        label = entry["capture_utc"]
        contents = verified_bytes(captures / entry["filename"], entry["sha256"])
        audit.require(b32encode(sha1(contents).digest()).decode() == entry["cdx_digest"],
                      f"{label}: CDX payload digest mismatch")
        if entry["kind"] == "weekly_csv":
            key, pairs = legacy_pairs(contents, label)
            legacy.append((key, label, pairs))
            coverage["paired_weekly_csvs"] += 1
        else:
            audit.require(entry["kind"] == "html", f"{label}: unknown capture type")
            rates, format_name = page_weeks(contents, label)
            coverage[f"{format_name}_html_captures"] += 1
            for key, vector in rates.items():
                by_week[key].append((label, vector))

    revised = {key: path for key, path in sorted(by_week.items()) if len({row for _, row in path}) > 1}
    coverage["visible_week_vectors"] = sum(map(len, by_week.values()))
    coverage["distinct_visible_weeks"] = len(by_week)
    coverage["repeated_visible_weeks"] = sum(len(path) > 1 for path in by_week.values())
    coverage["revised_visible_weeks"] = len(revised)
    archive_entries = {entry["week"]: entry for entry in read_ledger("japan-idwr-preliminary-2013-2019.csv")}
    keys = sorted(set(revised) | {key for key, _, _ in legacy})
    preliminary_data = {key: preliminary_pairs(preliminary, archive_entries[key], key) for key in keys}
    final_data = final_weeks(final, keys)
    regional_data = regional_weeks(regional, revised)

    changes = []
    for key, path in revised.items():
        transitions = []
        for (early_stamp, early), (later_stamp, later) in zip(path, path[1:]):
            differences = changed_diseases(early, later)
            if differences:
                transitions.append({
                    "before_capture_utc": early_stamp, "after_capture_utc": later_stamp,
                    "rsv_rate_hundredths": [early[-1], later[-1]], "diseases": differences,
                })
        first, last = path[0][1], path[-1][1]
        prep, region = preliminary_data[key], regional_data[key]
        counts, sites = final_data[key]
        final_display = tuple((200 * count + sites) // (2 * sites) for count in counts)
        if first[-1] != last[-1]:
            coverage["revised_visible_rsv_weeks"] += 1
        changes.append({
            "week": key, "transitions": transitions,
            "first_capture_differs_from_preliminary": changed_diseases(first, rate_vector(prep)),
            "last_capture_differs_from_regional": changed_diseases(last, rate_vector(region)),
            "last_capture_differs_from_final": changed_diseases(last, final_display),
            "regional_counts_match_final": tuple(map(case_count, region)) == tuple(counts),
            "preliminary": surveillance_context(prep, key),
            "regional": surveillance_context(region, key),
            "final_rsv_cases": counts[-1], "final_sites": sites,
        })

    pairs = []
    for key, label, observed in legacy:
        prep = preliminary_data[key]
        counts, sites = final_data[key]
        matching_pages = [stamp for stamp, vector in by_week[key] if vector == rate_vector(observed)]
        observed_context = surveillance_context(observed, key)
        audit.require(observed[-1] is not None, f"{key}: missing historical provincial RSV pair")
        case, rate = observed[-1]
        compatible = [n for n in range(observed_context["sites_min"], observed_context["sites_max"] + 1)
                      if (2 * rate - 1) * n <= 200 * case <= (2 * rate + 1) * n]
        audit.require(bool(compatible), f"{key}: historical RSV pair disagrees with control exposure")
        pairs.append({
            "week": key, "capture_utc": label, "observed": observed_context,
            "observed_rsv_rate_hundredths": rate, "matching_html_captures": matching_pages,
            "preliminary": surveillance_context(prep, key),
            "preliminary_rsv_rate_hundredths": prep[-1][1],
            "legacy_preliminary_control_differences": [
                name for name, first, later in zip(DISEASES[:-1], observed[:-1], prep[:-1]) if first != later
            ],
            "final_rsv_cases": counts[-1], "final_sites": sites,
        })
    return {"coverage": coverage, "revisions": changes, "legacy_pairs": pairs}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("captures", "preliminary", "regional", "final"):
        parser.add_argument(name, type=Path)
    args = parser.parse_args()
    print(json.dumps(inspect(args.captures, args.preliminary, args.regional, args.final),
                     indent=2, ensure_ascii=False, sort_keys=True))


if __name__ == "__main__":
    main()
