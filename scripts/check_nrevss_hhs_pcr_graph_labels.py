#!/usr/bin/env python3
"""Recover literal weekly labels from dated CDC PCR trend graphics."""

import argparse
import csv
from datetime import datetime
from decimal import Decimal, InvalidOperation
from hashlib import sha256
import json
from pathlib import Path
import re

from lxml import etree

import check_nrevss_hhs_pcr_dashboard_timing as timing
import check_nrevss_hhs_trend_vintages as tables
from check_surveillance_sources import require


GRAPH_MANIFEST = Path(__file__).resolve().parents[1] / "data/nrevss-hhs-pcr-graph-captures.csv"
SVG = {"s": "http://www.w3.org/2000/svg"}
DATE_LABEL = re.compile(r"\d{2}/\d{2}/\d{4}")
NUMBER_LABEL = re.compile(r"\d+(?:\.\d)?")
COORDINATE_TOLERANCE = Decimal("0.02")
DISPLAY_TOLERANCE = Decimal("0.05000005")
WEEKS = 52


def read_sources(manifest):
    with manifest.open(newline="", encoding="utf-8") as source:
        return list(csv.DictReader(source))


def read_graph(directory, source):
    """Read the text labels and check their association with date and bar coordinates."""
    stamp, region = source["capture_utc"], source["hhs_region"]
    stem = directory / f"{stamp}-r{region}"
    body = stem.with_suffix(".svg").read_bytes()
    require(sha256(body).hexdigest() == source["sha256"], f"{stem.name}: SVG SHA-256 mismatch")
    capture, modified, response = timing.read_origin_headers(stem.with_suffix(".headers"))
    dates = (capture.strftime("%Y%m%d%H%M%S"), modified.strftime(timing.UTC_STAMP),
             response.strftime(timing.UTC_STAMP))
    require(dates == (stamp, source["origin_last_modified_utc"], source["origin_date_utc"])
            and modified <= response and abs((capture - response).total_seconds()) <= 1,
            f"{stem.name}: archived header dates do not match")

    graph = etree.fromstring(body)
    text = graph.xpath("//s:text", namespaces=SVG)
    require(any(f"RSV PCR for HHS Region {region} - " in label.text and "(3 week average)" in label.text
                for label in text if label.text), f"{stem.name}: unexpected chart title")
    date_labels = [datetime.strptime(label.text, "%m/%d/%Y").date()
                   for label in text if DATE_LABEL.fullmatch(label.text or "")]
    require(len(date_labels) == WEEKS // 2, f"{stem.name}: expected 26 date ticks")
    days = [date_labels[0] + index * tables.WEEK for index in range(WEEKS)]
    require(days[0].weekday() == 5 and date_labels == days[::2]
            and days[-1] <= modified.date() < days[-1] + tables.WEEK,
            f"{stem.name}: inconsistent week labels or modification date")

    bars = graph.xpath('//s:rect[contains(@style,"fill:#EEC900;") and contains(@style,"stroke-linecap:")]', namespaces=SVG)
    centers = [Decimal(bar.get("x")) + Decimal(bar.get("width")) / 2 for bar in bars]
    require(len(centers) == WEEKS and centers[0] < centers[-1], f"{stem.name}: expected 52 ordered bars")
    spacing = (centers[-1] - centers[0]) / (WEEKS - 1)
    require(all(abs(x - centers[0] - index * spacing) <= COORDINATE_TOLERANCE
                for index, x in enumerate(centers)), f"{stem.name}: irregular weekly bar positions")
    axis = graph.xpath('//s:polyline[contains(@style,"stroke:#333333;")]', namespaces=SVG)
    axis_points = [tuple(map(Decimal, re.split(r"[, ]+", line.get("points").strip()))) for line in axis]
    ticks = [x0 for x0, y0, x1, y1 in axis_points if x0 == x1 and y0 > y1]
    require(len(ticks) == len(date_labels) and
            all(abs(tick - center) <= COORDINATE_TOLERANCE for tick, center in zip(ticks, centers[::2])),
            f"{stem.name}: date ticks are off the weekly bar positions")

    labels = [label for label in text if "fill-opacity:0.01;" in label.get("style", "")]
    require(len(labels) == 2 * WEEKS, f"{stem.name}: expected one literal label per field and week")
    for label, x in zip(labels, centers * 2):
        midpoint = Decimal(label.get("x")) + Decimal(label.get("textLength").removesuffix("px")) / 2
        require(NUMBER_LABEL.fullmatch(label.text or "") and abs(midpoint - x) <= COORDINATE_TOLERANCE,
                f"{stem.name}: numeric label does not match its weekly position")
    values = [Decimal(label.text) for label in labels]
    require(all(value <= 100 for value in values[WEEKS:]), f"{stem.name}: invalid percent positive")
    return dict(zip(days, zip(values[:WEEKS], values[WEEKS:])))


def graph_sources():
    return read_sources(GRAPH_MANIFEST) + [
        source for source in read_sources(timing.MANIFEST)
        if source["kind"] == "graphic" and source["capture_utc"].startswith("20191214")
    ]


def replay(directory):
    graphs = graph_sources()
    table_sources = [source for source in read_sources(tables.MANIFEST)
                     if source["capture_utc"].startswith("20190619")]
    captures, checks, comparisons = [], [], []
    for table_source in table_sources:
        region = table_source["hhs_region"]
        sources = sorted((s for s in graphs if s["hhs_region"] == region), key=lambda s: s["capture_utc"])
        snapshots = [(s["capture_utc"], read_graph(directory, s)) for s in sources]
        for stamp, values in snapshots:
            latest = max(values)
            incompatible = [str(day) for day, (count, _) in values.items()
                            if abs(3 * count - round(3 * count)) > 3 * Decimal("0.05")]
            captures.append(dict(region=int(region), capture_utc=stamp, first_label=str(min(values)),
                                 final_label=str(latest), labels=len(values),
                                 test_labels_incompatible_with_three_integer_counts=incompatible))

        table_stamp = table_source["capture_utc"]
        reference = tables.read_dashboard(directory / f"{table_stamp}.html", table_source)
        first_stamp, first = snapshots[0]
        require(list(first) == list(reference), f"Region {region}: June chart and table dates differ")
        matched = [sum(abs(chart[field] - row[field]) <= DISPLAY_TOLERANCE
                       for chart, row in zip(first.values(), reference.values())) for field in range(2)]
        checks.append(dict(region=int(region), graph_utc=first_stamp, table_utc=table_stamp,
                           test_label_matches=matched[0], positivity_label_matches=matched[1], labels=len(first)))

        for (earlier_stamp, earlier), (later_stamp, later) in zip(snapshots, snapshots[1:]):
            final = max(earlier)
            require(final in list(later)[1:-1], f"Region {region}: prior final label is not later interior")
            comparisons.append(dict(region=int(region), earlier_utc=earlier_stamp, later_utc=later_stamp,
                                    former_final_label=str(final), earlier_final=list(map(str, earlier[final])),
                                    later_interior=list(map(str, later[final])),
                                    **tables.compare_captures(earlier, later)))
    return dict(captures=captures, june_table_checks=checks, adjacent_graph_comparisons=comparisons)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path, help="local SVGs, header captures and two June 2019 tables")
    args = parser.parse_args()
    try:
        result = replay(args.directory)
    except (OSError, ValueError, KeyError, InvalidOperation, StopIteration, etree.XMLSyntaxError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(result, indent=2))


if __name__ == "__main__":
    main()
