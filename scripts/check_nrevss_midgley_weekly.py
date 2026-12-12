#!/usr/bin/env python3
"""Compare plotted Census-region PCR pairs with the legacy national PCR totals."""

import argparse
import csv
from datetime import date, timedelta
from decimal import Decimal
from hashlib import sha256
from io import BytesIO
import json
from pathlib import Path
from xml.etree import ElementTree
from zipfile import BadZipFile, ZipFile

import check_surveillance_sources as surveillance


SUPPLEMENT_SHA256 = "5b9c533d8c1f53e05e7f95bb9d48db1d0e1f6bdd5ab0efc99e58b9ce57875b73"
CHART = "{http://schemas.openxmlformats.org/drawingml/2006/chart}"
PANELS = {
    "West": (1, 10, 18),
    "Midwest": (3, 11, 20),
    "Northeast": (6, 14, 22),
    "South": (8, 15, 24),
}
SEASONS = ("2010-11", "2011-12", "2012-13", "2013-14", "2014-15")
FIRST_WEEK = date(2010, 7, 10)
WEEK_ENDS = tuple(FIRST_WEEK + timedelta(weeks=offset) for offset in range(260))


def chart_path(path):
    return "/".join(CHART + part for part in path.split("/"))


def chart_points(series, path):
    cache = series.find(chart_path(path))
    points = cache.findall(CHART + "pt")
    by_position = {int(point.get("idx")): point.findtext(CHART + "v") for point in points}
    surveillance.require(len(by_position) == len(points), f"{path}: duplicate chart position")
    return by_position


def read_panel(archive, chart_number):
    # Read only the caches of the public plotted series. Do not open workbook links.
    chart = ElementTree.fromstring(archive.read(f"word/charts/chart{chart_number}.xml"))
    seasons = {}
    for series in chart.iter(CHART + "ser"):
        season = series.findtext(chart_path("tx/v"))
        if season == "2009-10":
            continue
        label = f"chart {chart_number}, season {season}"
        surveillance.require(season in SEASONS and season not in seasons, f"{label}: unexpected series")
        categories = chart_points(series, "cat/multiLvlStrRef/multiLvlStrCache/lvl")
        numeric = chart_points(series, "val/numRef/numCache")
        surveillance.require(len(numeric) == 52 and numeric.keys() <= categories.keys(),
                             f"{label}: unexpected plotted week support")
        first, second = season[2:4], season[-2:]
        year = first
        weeks = {}
        for index, category in sorted(categories.items()):
            week = int(category)
            if week == 1:
                year = second
            if index in numeric:
                code = f"{year}{week:02}"
                surveillance.require(code not in weeks, f"{label}: repeated week {code}")
                weeks[code] = Decimal(numeric[index])
        seasons[season] = weeks
    surveillance.require(set(seasons) == set(SEASONS), f"chart {chart_number}: incomplete seasons")
    return seasons


def published_pairs(archive, codes):
    by_region = {region: {} for region in PANELS}
    for region, charts in PANELS.items():
        tests, detections, positivity = (read_panel(archive, number) for number in charts)
        for offset, season in enumerate(SEASONS):
            expected = [codes[week] for week in WEEK_ENDS[offset * 52:(offset + 1) * 52]]
            counts = tests[season]
            positive = detections[season]
            ratios = positivity[season]
            label = f"{region} {season}"
            surveillance.require(list(positive) == list(ratios) == expected,
                                 f"{label}: detection or positivity week labels differ")
            if region == "South":
                # The test panel starts one position early. Use the other two
                # panels' native weeks and verify the pairing against positivity.
                surveillance.require(list(counts) != expected, f"{label}: unexpected test panel alignment")
                counts = dict(zip(expected, counts.values(), strict=True))
            surveillance.require(list(counts) == expected, f"{label}: test week labels differ")
            for week in expected:
                tested, detected = counts[week], positive[week]
                surveillance.require(tested.is_finite() and detected.is_finite() and 0 <= detected <= tested
                                     and tested > 0 and tested == int(tested) and detected == int(detected),
                                     f"{label} {week}: invalid counts")
                surveillance.require(ratios[week].is_finite()
                                     and abs(100 * detected / tested - ratios[week]) <= Decimal("0.00000001"),
                                     f"{label} {week}: positivity does not reproduce")
                by_region[region][week] = int(tested), int(detected)
    return by_region


def reconcile(supplement, export):
    supplement_bytes = supplement.read_bytes()
    export_bytes = export.read_bytes()
    surveillance.require(sha256(supplement_bytes).hexdigest() == SUPPLEMENT_SHA256,
                         "Midgley supplement SHA-256 mismatch")
    expected = surveillance.load_pins()[surveillance.CDC_EXPORT]
    surveillance.require(sha256(export_bytes).hexdigest() == expected, "Historical NREVSS SHA-256 mismatch")
    reader = csv.DictReader(export_bytes.decode().splitlines())
    groups, codes, _ = surveillance.parse_nrevss(reader, week_ends=WEEK_ENDS, require_positive_pcr_tests=False)
    with ZipFile(BytesIO(supplement_bytes)) as archive:
        by_region = published_pairs(archive, codes)

    weeks = []
    for day in WEEK_ENDS:
        week = codes[day]
        published = [region[week] for region in by_region.values()]
        legacy = [groups["PCR", region][day] for region in surveillance.HHS_REGIONS]
        weeks.append({
            "week_ending": day.isoformat(),
            "native_week": week,
            "published_tests": sum(tested for tested, _ in published),
            "legacy_tests": sum(tested for _, tested, _ in legacy),
            "published_detections": sum(detected for _, detected in published),
            "legacy_detections": sum(detected for detected, _, _ in legacy),
        })
    return {"census_regions": list(by_region), "seasons": list(SEASONS), "weekly_national": weeks}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("supplement", type=Path)
    parser.add_argument("nrevss", type=Path)
    args = parser.parse_args()
    try:
        result = reconcile(args.supplement, args.nrevss)
    except (OSError, ValueError, BadZipFile, ElementTree.ParseError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(result, indent=2))


if __name__ == "__main__":
    main()
