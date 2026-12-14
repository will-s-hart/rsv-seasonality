#!/usr/bin/env python3
"""Verify Japan's 2018 rapid IDWR matrix links, revisions and weekly site bounds."""

import argparse
import csv
from datetime import date
from io import StringIO
import json
from pathlib import Path
import re
from urllib.parse import urljoin

import check_japan_preliminary_sentinel_sites as sentinel
import check_japan_preliminary_surveillance as preliminary
import check_surveillance_sources as audit


YEAR = 2018
WEEKS = range(1, 53)
DISEASES = (*sentinel.PEDIATRIC_CONTROLS, audit.RSV)
SOURCES = preliminary.MANIFEST.with_name("japan-idwr-2018-matrix-sources.csv")


def csv_rows(contents):
    return list(csv.reader(StringIO(contents.decode("cp932"), newline="")))


def load_sources(manifest):
    with manifest.open(newline="", encoding="utf-8") as stream:
        return {row["week"]: row for row in csv.DictReader(stream)}


def notice_links(directory, entry, week):
    key = entry["week"]
    page = sentinel.verified_bytes(directory / f"{key}.html", entry["page_sha256"])
    posted, dates_match = preliminary.read_archive_page(
        page, entry["page_url"], entry["csv_url"], YEAR, week,
    )
    audit.require(dates_match and posted.isoformat() == entry["archive_posted_on"],
                  f"{key}: notice date or diagnosis interval")
    return {urljoin(entry["page_url"], href)
            for href in re.findall(r'''href=["']([^"']+)["']''', page.decode("utf-8"))}


def matrix_blocks(matrix, weekly, cumulative, week):
    label = f"{YEAR}-W{week:02d}"
    audit.require(matrix[1][:2] == weekly[1][:2] == cumulative[1][:2],
                  f"{label}: attachment dates disagree")
    week_keys = ["総数", *(f"{w:02}週" for w in range(1, week + 1))]
    weeks = ["", *(item for key in week_keys for item in (key, key))]
    measures = ["", *(["報告", "定当"] * len(week_keys))]
    for disease in DISEASES:
        key = f"{label} {disease}"
        indices = [i for i, row in enumerate(matrix) if row and row[0] == disease]
        audit.require(len(indices) == 1, f"{key}: expected one matrix block")
        i = indices[0]
        audit.require(matrix[i + 1:i + 3] == [weeks, measures], f"{key}: matrix columns")
        rows = matrix[i + 3:i + 51]
        audit.require(tuple(row[0] for row in rows) == sentinel.AREAS, f"{key}: matrix geography")
        wc, cc = weekly[2].index(disease), cumulative[2].index(disease)
        audit.require(weekly[3][wc:wc + 2] == ["報告", "定当"]
                      and cumulative[3][cc:cc + 2] == ["累積", "定当"], f"{key}: companion measures")
        panels = []
        for area, (row, wr, cr) in enumerate(zip(rows, weekly[4:52], cumulative[4:52])):
            area_key = f"{key} {area:02d}"
            audit.require(len(row) == len(weeks), f"{area_key}: matrix row width")
            total, *pairs = [sentinel.parse_pair(*row[j:j + 2], area_key) for j in range(1, len(row), 2)]
            audit.require(total is not None and all(pair is not None for pair in pairs),
                          f"{area_key}: missing matrix pair")
            observed = sentinel.parse_pair(*wr[wc:wc + 2], area_key) or (0, 0)
            cumulative_pair = sentinel.parse_pair(*cr[cc:cc + 2], area_key)
            audit.require(pairs[-1] == observed and total == cumulative_pair
                          and total[0] == sum(pair[0] for pair in pairs),
                          f"{area_key}: latest or cumulative pair disagreement")
            panels.append(pairs)
        for national, *prefectures in zip(*panels):
            audit.require(national[0] == sum(pair[0] for pair in prefectures),
                          f"{key}: national count differs from prefecture sum")
        yield panels


def within_bounds(pair, bounds):
    count, hundredths = pair
    low, high = bounds
    return any((2 * hundredths - 1) * sites <= 200 * count <= (2 * hundredths + 1) * sites
               for sites in range(low, high + 1))


def weekly_panels(matrix, weekly, cumulative, week):
    for title, rows in (("weekly", weekly), ("cumulative", cumulative)):
        audit.require(tuple(row[0] for row in rows[4:52]) == sentinel.AREAS,
                      f"{YEAR}-W{week:02d}: {title} geography")
    *controls, rsv = matrix_blocks(matrix, weekly, cumulative, week)
    panel = []
    for i in range(week):
        label = f"{YEAR}-W{week:02d} diagnosis W{i + 1:02d}"
        control_pairs = [[disease[area][i] for disease in controls] for area in range(len(sentinel.AREAS))]
        bounds = [sentinel.site_bounds(pairs, f"{label} {area:02d}") if any(
            pair != (0, 0) for pair in pairs) else None for area, pairs in enumerate(control_pairs)]
        if all(bounds):
            low, high = bounds[0]
            min_sum, max_sum = map(sum, zip(*bounds[1:]))
            bounds[0] = max(low, min_sum), min(high, max_sum)
            audit.require(bounds[0][0] <= bounds[0][1], f"{label}: national and prefecture bounds disagree")
        cells = []
        for area, (site_bounds, series) in enumerate(zip(bounds, rsv)):
            pair = series[i]
            audit.require((site_bounds is None and pair == (0, 0))
                          or (site_bounds is not None and within_bounds(pair, site_bounds)),
                          f"{label} {area:02d}: count and rate conflict with controls")
            cells.append((*pair, site_bounds))
        panel.append(cells)
    return panel


def changes(previous, current, fields):
    return [{"diagnosis_week": week, "area": f"{area:02d}", "previous": old, "revised": new}
            for week, (old_rows, new_rows) in enumerate(zip(previous, current), 1)
            for area, (old, new) in enumerate(zip(old_rows, new_rows))
            if any(old[field] != new[field] for field in fields)]


def replay(directory):
    notices = load_sources(preliminary.MANIFEST)
    sources = load_sources(SOURCES)
    pins = audit.load_pins()
    for table in ("8-1", "14-1"):
        name = audit.workbook_name(YEAR, table)
        sentinel.verified_bytes(directory / name, pins[name])
    weeks, sites = audit.read_nesid_sites(directory, YEAR)
    with audit.workbook(directory, YEAR, "8-1") as (names, read_cases):
        final = [[(count, None, (site, site)) for count, site in zip(counts, exposures)]
                 for _, _, counts, exposures in audit.nesid_week_counts(YEAR, weeks, sites, names, read_cases)]
    original, previous, editions = [], [], []
    for week, final_week in zip(WEEKS, final, strict=True):
        key = f"{YEAR}-W{week:02d}"
        notice = notices[key]
        links = notice_links(directory, notice, week)
        matrix_links = {link for link in links if link.endswith("-teiten-tougai.csv")}
        source = sources.get(key)
        expected = {source["matrix_url"]} if source else set()
        audit.require(matrix_links == expected, f"{key}: unexpected matrix link")
        weekly = sentinel.verified_bytes(directory / f"{key}.csv", notice["csv_sha256"])
        _, counts = preliminary.read_preliminary_counts(weekly, YEAR, week)
        final_sites = [row[2][0] for row in final_week]
        bounds = list(sentinel.compare_week(weekly, YEAR, week, final_sites, notice))
        original.append([(count, None, tuple(row[6:8])) for count, row in zip(counts, bounds)])
        if source is None:
            continue
        audit.require(source["cumulative_url"] in links, f"{key}: cumulative attachment absent")
        matrix = sentinel.verified_bytes(directory / f"{key}-matrix.csv", source["matrix_sha256"])
        cumulative = sentinel.verified_bytes(directory / f"{key}-cumulative.csv", source["cumulative_sha256"])
        panel = weekly_panels(csv_rows(matrix), csv_rows(weekly), csv_rows(cumulative), week)
        audit.require(not changes(original[-1:], panel[-1:], (0, 2)), f"{key}: latest-week bounds differ")
        editions.append({
            "edition": key,
            "compiled": notice["compiled_on"],
            "posted": notice["archive_posted_on"],
            "area_weeks": sum(len(rows) for rows in panel),
            "exact_site_weeks": sum(b is not None and b[0] == b[1] for rows in panel for _, _, b in rows),
            "unidentified_sites": [{"diagnosis_week": w, "area": f"{area:02d}"}
                                   for w, rows in enumerate(panel, 1)
                                   for area, (_, _, b) in enumerate(rows) if b is None],
            "earlier_week_changes": changes(previous, panel, (0, 1, 2)),
            "changes_from_rapid": changes(original, panel, (0, 2)),
            "changes_to_final": changes(panel, final, (0, 2)),
        })
        previous = panel
    audit.require([edition["edition"] for edition in editions] == list(sources), "matrix source coverage")
    cutoff = date(YEAR, 12, 31)
    return {
        "rapid_notice_count": len(original),
        "last_matrix_notice_by_year_end": max(edition["edition"] for edition in editions
                                              if date.fromisoformat(edition["posted"]) <= cutoff),
        "editions": editions,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source_dir", type=Path, help="pinned 2018 notices, CSVs and final workbooks")
    args = parser.parse_args()
    print(json.dumps(replay(args.source_dir), indent=2))


if __name__ == "__main__":
    main()
