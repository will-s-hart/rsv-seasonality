#!/usr/bin/env python3
"""Reconcile the revised weekly panels and companion IDWR files around year-end 2019."""

import argparse
import csv
from io import StringIO
import json
from pathlib import Path
import re
from urllib.parse import urljoin

import check_japan_preliminary_sentinel_sites as sentinel
import check_japan_preliminary_surveillance as preliminary
import check_surveillance_sources as audit


YEAR = 2019
WEEKS = range(47, 53)
SOURCES = preliminary.MANIFEST.with_name("japan-idwr-2019-year-end-sources.csv")
SELECTED_AREAS = (0, 1, 47)


def csv_rows(contents):
    return list(csv.reader(StringIO(contents.decode("cp932"), newline="")))


def pinned_final(directory):
    pins = audit.load_pins()
    for table in ("8-1", "14-1"):
        name = audit.workbook_name(YEAR, table)
        sentinel.verified_bytes(directory / name, pins[name])
    weeks, sites = audit.read_nesid_sites(directory, YEAR)
    with audit.workbook(directory, YEAR, "8-1") as (names, read_cases):
        return list(audit.nesid_week_counts(YEAR, weeks, sites, names, read_cases))


def verify_notice(page, entry, sources, week):
    posted, date_matches = preliminary.read_archive_page(
        page, entry["page_url"], entry["csv_url"], YEAR, week,
    )
    audit.require(date_matches and posted.isoformat() == entry["archive_posted_on"],
                  f"{entry['week']}: notice diagnosis interval or posting date")
    links = {urljoin(entry["page_url"], path)
             for path in re.findall(r'''href=["']([^"']+)["']''', page.decode("utf-8"))}
    audit.require({sources["matrix_url"], sources["cumulative_url"]} <= links,
                  f"{entry['week']}: matrix or cumulative attachment absent")


def matrix_disease_rows(matrix, week, disease):
    label = f"{YEAR}-W{week:02d}"
    index = next(i for i, row in enumerate(matrix) if row and row[0] == disease)
    weeks, measures = matrix[index + 1:index + 3]
    expected = ["総数", *(f"{w:02}週" for w in range(1, week + 1))]
    audit.require(weeks[1:] == [key for key in expected for _ in range(2)],
                  f"{label}, {disease}: matrix week keys")
    audit.require(measures[1:] == ["報告", "定当"] * len(expected),
                  f"{label}, {disease}: matrix measures")
    first_area = index + 3
    rows = matrix[first_area:first_area + len(sentinel.AREAS)]
    audit.require(tuple(row[0] for row in rows) == sentinel.AREAS,
                  f"{label}, {disease}: matrix geography")
    by_area = []
    for row in rows:
        key = f"{label}, {row[0]}, {disease}"
        audit.require(len(row) == len(weeks), f"{key}: matrix row width")
        pairs = [sentinel.parse_pair(*row[i:i + 2], key) for i in range(1, len(row), 2)]
        audit.require(all(pair is not None for pair in pairs), f"{key}: missing matrix value")
        by_area.append(pairs)
    return by_area


def matrix_pairs(matrix, weekly, cumulative, week):
    label = f"{YEAR}-W{week:02d}"
    audit.require(matrix[1][:2] == weekly[1][:2] == cumulative[1][:2],
                  f"{label}: attachment dates disagree")
    rows = matrix_disease_rows(matrix, week, audit.RSV)
    cumulative_column = cumulative[2].index(audit.RSV)
    audit.require(cumulative[3][cumulative_column:cumulative_column + 2] == ["累積", "定当"],
                  f"{label}: cumulative measures")
    audit.require(tuple(row[0] for row in cumulative[4:]) == sentinel.AREAS,
                  f"{label}: cumulative geography")
    weekly_column = weekly[2].index(audit.RSV)

    panels, totals, dashed_areas = [], [], []
    for area, (row, weekly_row, cumulative_row) in enumerate(zip(rows, weekly[4:], cumulative[4:])):
        key = f"{label}, area {area:02d}"
        total, *pairs = row
        cumulative_pair = sentinel.parse_pair(*cumulative_row[cumulative_column:cumulative_column + 2], key)
        audit.require(total == cumulative_pair and total[0] == sum(pair[0] for pair in pairs),
                      f"{key}: cumulative count or rate conflict")
        last = sentinel.parse_pair(*weekly_row[weekly_column:weekly_column + 2], key)
        if last is None:
            dashed_areas.append(f"{area:02d}")
            audit.require(pairs[-1] == (0, 0), f"{key}: weekly dash with nonzero matrix pair")
        else:
            audit.require(pairs[-1] == last, f"{key}: latest weekly count or rate conflict")
        panels.append(pairs)
        totals.append(total)

    for national, *prefectures in zip(*panels):
        audit.require(national[0] == sum(pair[0] for pair in prefectures),
                      f"{label}: matrix national total differs from prefecture sum")
    return panels, totals, dashed_areas


def matrix_site_rows(matrix, weekly, week, panel, final):
    label = f"{YEAR}-W{week:02d}"
    controls = []
    for disease in sentinel.PEDIATRIC_CONTROLS:
        rows = matrix_disease_rows(matrix, week, disease)
        weekly_column = weekly[2].index(disease)
        audit.require(weekly[3][weekly_column:weekly_column + 2] == ["報告", "定当"],
                      f"{label}, {disease}: weekly control measures")
        for area, (row, weekly_row) in enumerate(zip(rows, weekly[4:])):
            key = f"{label}, {sentinel.AREAS[area]}, {disease}"
            pair = sentinel.parse_pair(*weekly_row[weekly_column:weekly_column + 2], key)
            audit.require(row[-1] == (pair or (0, 0)), f"{key}: latest control pair differs")
        controls.append(rows)

    for diagnosis_week in range(1, week + 1):
        key = f"{label}, diagnosis week {diagnosis_week:02d}"
        by_disease = [[row[diagnosis_week] for row in rows] for rows in controls]
        for national, *prefectures in by_disease:
            audit.require(national[0] == sum(pair[0] for pair in prefectures),
                          f"{key}: national control count differs from prefecture sum")
        national, *prefectures = [
            sentinel.site_bounds(area_pairs, f"{key}, {area}")
            for area, area_pairs in zip(sentinel.AREAS, zip(*by_disease))
        ]
        # Intersect the national interval with the sum of the 47 prefecture intervals.
        prefecture_low, prefecture_high = map(sum, zip(*prefectures))
        national_low = max(national[0], prefecture_low)
        national_high = min(national[1], prefecture_high)
        audit.require(national_low <= national_high, f"{key}: national and prefecture bounds disagree")
        bounds = [(national_low, national_high)] + [
            (max(low, national_low - prefecture_high + high),
             min(high, national_high - prefecture_low + low))
            for low, high in prefectures
        ]

        _, _, final_counts, final_sites = final[diagnosis_week - 1]
        for area, (low, high) in enumerate(bounds):
            count, hundredths = panel[area][diagnosis_week - 1]
            audit.require(any((2 * hundredths - 1) * sites <= 200 * count <=
                              (2 * hundredths + 1) * sites for sites in range(low, high + 1)),
                          f"{key}, {sentinel.AREAS[area]}: RSV rate incompatible with controls")
            yield {
                "diagnosis_week": diagnosis_week, "area": f"{area:02d}",
                "matrix_rsv_count": count, "matrix_rsv_rate_hundredths": hundredths,
                "matrix_sites_min": low, "matrix_sites_max": high,
                "final_rsv_count": final_counts[area], "final_sites": final_sites[area],
            }


def retabulations(previous, current):
    return [
        {"area": f"{area:02d}", "diagnosis_week": week, "previous": old, "revised": new}
        for area, (old_rows, new_rows) in enumerate(zip(previous, current))
        for week, (old, new) in enumerate(zip(old_rows, new_rows), 1)
        if old != new
    ]


def replay(directory, site_exposure=False):
    with preliminary.MANIFEST.open(newline="", encoding="utf-8") as stream:
        notices = {row["week"]: row for row in csv.DictReader(stream)}
    with SOURCES.open(newline="", encoding="utf-8") as stream:
        source_rows = list(csv.DictReader(stream))
    expected = [f"{YEAR}-W{week:02d}" for week in WEEKS]
    audit.require([row["week"] for row in source_rows] == expected, "unexpected source coverage")
    final = pinned_final(directory)
    editions, previous = [], None
    for week, source in zip(WEEKS, source_rows):
        key = source["week"]
        notice = notices[key]
        page = sentinel.verified_bytes(directory / f"{key}.html", notice["page_sha256"])
        verify_notice(page, notice, source, week)
        weekly = sentinel.verified_bytes(directory / f"{key}.csv", notice["csv_sha256"])
        matrix = sentinel.verified_bytes(directory / f"{key}-matrix.csv", source["matrix_sha256"])
        cumulative = sentinel.verified_bytes(directory / f"{key}-cumulative.csv", source["cumulative_sha256"])
        matrix_rows, weekly_rows = csv_rows(matrix), csv_rows(weekly)
        panel, totals, dashed = matrix_pairs(matrix_rows, weekly_rows, csv_rows(cumulative), week)
        _, _, _, final_sites = final[week - 1]
        bounds = list(sentinel.compare_week(weekly, YEAR, week, final_sites, notice))
        editions.append({
            "edition": key, "posted": notice["archive_posted_on"], "cells": len(panel) * week,
            "weekly_dashes": dashed,
            "areas": [{
                "code": f"{area:02d}", "latest": panel[area][-1], "cumulative": totals[area],
                "weekly_sites": bounds[area][6:8],
                "cumulative_sites": sentinel.site_bounds([totals[area]], f"{key} cumulative"),
            } for area in SELECTED_AREAS],
            "earlier_week_edits": retabulations(previous, panel) if previous else [],
        })
        if site_exposure:
            editions[-1]["site_exposure"] = list(matrix_site_rows(matrix_rows, weekly_rows, week, panel, final))
        previous = panel

    final_by_area = list(zip(*(row[2] for row in final)))
    final_deltas = [
        sum(final_counts) - sum(pair[0] for pair in edition_pairs)
        for final_counts, edition_pairs in zip(final_by_area, previous)
    ]
    return {"editions": editions, "final_minus_W52_cumulative": {
        f"{area:02d}": final_deltas[area] for area in SELECTED_AREAS
    }}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source_dir", type=Path, help="pinned IDWR notice, CSV and final workbook directory")
    parser.add_argument("--site-exposure", action="store_true",
                        help="include inferred same-edition weekly sites and pinned final count/site pairs")
    args = parser.parse_args()
    print(json.dumps(replay(args.source_dir, site_exposure=args.site_exposure), indent=2))


if __name__ == "__main__":
    main()
