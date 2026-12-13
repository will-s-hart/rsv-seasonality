#!/usr/bin/env python3
"""Verify national IDWR trend counts against the 2016 and 2017 rapid editions."""

import argparse
import csv
from datetime import date
from io import StringIO
import json
from pathlib import Path
import re
from urllib.parse import urljoin

import check_japan_preliminary_surveillance as preliminary
import check_surveillance_sources as audit


YEARS = (2016, 2017)
WEEKS = range(47, 53)
AREAS = {"national": 0, "Hokkaido": 1, "Okinawa": 47}
TREND_SOURCES = preliminary.MANIFEST.with_name("japan-idwr-cutoff-trend-sources.csv")
CUMULATIVE_SOURCES = preliminary.MANIFEST.with_name("japan-idwr-split-cumulative-sources.csv")


def sources(manifest):
    with manifest.open(encoding="utf-8", newline="") as stream:
        return {row["week"]: row for row in csv.DictReader(stream)}


def tables(payload):
    return list(csv.reader(StringIO(payload.decode("cp932"), newline="")))


def trend_counts(payload, entry, year, last_week):
    key = entry["week"]
    rows = tables(payload)
    headings = [row for row in rows[:13] if row[0] == "疾病毎定点当たり報告数-速報値（過去10年間との比較）"]
    audit.require(len(headings) == 1, f"{key}: unexpected trend heading")
    match = re.fullmatch(r"(\d+)年(\d+)月(\d+)日作成", headings[0][9])
    audit.require(match is not None and date(*map(int, match.groups())).isoformat() == entry["compiled_on"],
                  f"{key}: unexpected trend compilation date")
    sections = [index for index, row in enumerate(rows) if row[0] == "RSウイルス（報告数）"]
    audit.require(len(sections) == 1, f"{key}: expected one RSV count block")
    header, *series = rows[sections[0] + 1:]
    audit.require(header == ["", *(f"{week}週" for week in range(1, 54))], f"{key}: unexpected week columns")
    series = [row[1:] for row in series if row[0] == f"{year % 100:02}年"]
    audit.require(len(series) == 1 and len(series[0]) == 53, f"{key}: missing or incomplete {year} series")
    counts = series[0][:last_week]
    audit.require(all(re.fullmatch(r"[0-9]+", count) for count in counts) and not any(series[0][last_week:]),
                  f"{key}: unexpected diagnosis weeks in the {year} trend series")
    return tuple(map(int, counts))


def cumulative_counts(payload, key, compiled):
    rows = tables(payload)
    match = re.fullmatch(r"(\d+)年(\d+)月(\d+)日作成", rows[1][1])
    audit.require(match is not None and date(*map(int, match.groups())).isoformat() == compiled,
                  f"{key}: unexpected cumulative compilation date")
    column = rows[2].index(audit.RSV)
    audit.require(rows[3][column:column + 2] == ["累積", "定当"], f"{key}: unexpected cumulative measures")
    data = [row for row in rows[4:] if any(row)]
    audit.require([row[0] for row in data] == preliminary.AREAS, f"{key}: cumulative geography")
    totals = [int(row[column]) if row[column] != "-" else 0 for row in data]
    audit.require(totals[0] == sum(totals[1:]), f"{key}: cumulative national total differs from sum")
    return totals


def final_weekly(directory, year):
    pins = audit.load_pins()
    for table in ("8-1", "14-1"):
        name = audit.workbook_name(year, table)
        preliminary.checked_bytes(directory / name, pins[name])
    weeks, sites = audit.read_nesid_sites(directory, year)
    with audit.workbook(directory, year, "8-1") as (names, read_cases):
        return [counts for _, _, counts, _ in audit.nesid_week_counts(year, weeks, sites, names, read_cases)]


def replay(directory):
    weekly_sources = sources(preliminary.MANIFEST)
    trend_sources = sources(TREND_SOURCES)
    cumulative_sources = sources(CUMULATIVE_SOURCES)
    expected = [f"{year}-W{week:02d}" for year in YEARS for week in WEEKS]
    audit.require(list(trend_sources) == expected, "unexpected trend source coverage")
    editions, annual = [], {}
    previous_year = None
    for year in YEARS:
        original, original_totals = [], [0] * len(preliminary.AREAS)
        final = final_weekly(directory, year)
        for week in range(1, len(final) + 1):
            key = f"{year}-W{week:02d}"
            source = weekly_sources[key]
            weekly = preliminary.checked_bytes(directory / f"{key}.csv", source["csv_sha256"])
            compiled, counts = preliminary.read_preliminary_counts(weekly, year, week)
            audit.require(compiled.isoformat() == source["compiled_on"], f"{key}: weekly compilation date")
            original.append(counts[0])
            original_totals = [old + new for old, new in zip(original_totals, counts)]
            if week not in WEEKS:
                continue

            trend_source = trend_sources[key]
            cumulative_source = cumulative_sources[key]
            page = preliminary.checked_bytes(directory / f"{key}.html", source["page_sha256"])
            posted, dates_match = preliminary.read_archive_page(
                page, source["page_url"], source["csv_url"], year, week,
            )
            audit.require(dates_match and posted.isoformat() == source["archive_posted_on"]
                          == trend_source["recorded_posted_on"], f"{key}: unexpected posting notice")
            links = {urljoin(source["page_url"], link)
                     for link in re.findall(r'''href=["']([^"']+)["']''', page.decode("utf-8"))}
            audit.require({trend_source["source_url"], cumulative_source["source_url"]} <= links,
                          f"{key}: trend or cumulative attachment not linked in notice")
            audit.require(trend_source["compiled_on"] == cumulative_source["compiled_on"]
                          == source["compiled_on"], f"{key}: pinned attachment dates disagree")

            trend = preliminary.checked_bytes(directory / f"{key}-trend.csv", trend_source["sha256"])
            frozen_counts = trend_counts(trend, trend_source, year, week)
            audit.require(frozen_counts == tuple(original), f"{key}: trend differs from the diagnosis-week files")
            if previous_year is not None:
                carried_counts = trend_counts(trend, trend_source, year - 1, len(previous_year))
                audit.require(carried_counts == tuple(previous_year), f"{key}: previous-year trend changed")
            cumulative = preliminary.checked_bytes(
                directory / f"{key}-cumulative.csv", cumulative_source["sha256"],
            )
            totals = cumulative_counts(cumulative, key, source["compiled_on"])
            edits = [recorded - initial for recorded, initial in zip(totals, original_totals)]
            audit.require(edits[0] == sum(edits[1:]), f"{key}: national revisions differ from prefecture sum")
            editions.append({
                "edition": key, "compiled": source["compiled_on"], "posted": source["archive_posted_on"],
                "trend_cells": len(frozen_counts), "matching_2016_carried_cells": len(previous_year or ()),
                "changed_prefecture_sums": sum(delta != 0 for delta in edits[1:]),
                "areas": {label: {"initial_weekly_sum": original_totals[index], "retabulated_sum": totals[index],
                                   "retabulated_minus_initial": edits[index]} for label, index in AREAS.items()},
            })
        last = editions[-1]
        annual[str(year)] = {
            "weeks": len(final),
            "national_weeks_with_final_count_change": sum(value != row[0] for value, row in zip(original, final)),
            "areas": {label: {"final_sum": sum(row[index] for row in final),
                               "final_minus_initial": sum(row[index] for row in final) - original_totals[index],
                               "final_minus_retabulated_W52": sum(row[index] for row in final)
                               - last["areas"][label]["retabulated_sum"]} for label, index in AREAS.items()},
        }
        previous_year = original
    return {"editions": editions, "annual": annual}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source_dir", type=Path, help="pinned notice, CSV and workbook directory")
    args = parser.parse_args()
    print(json.dumps(replay(args.source_dir), indent=2))


if __name__ == "__main__":
    main()
