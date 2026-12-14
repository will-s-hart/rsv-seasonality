#!/usr/bin/env python3
"""Compare two archived Okinawa RSV chart series with their 2017 source controls."""

import argparse
from base64 import b32encode
import csv
from hashlib import sha1
from io import BytesIO
from pathlib import Path
import subprocess
import sys
from zipfile import ZipFile

import pymupdf
from lxml import html

import check_surveillance_sources as audit
from check_japan_preliminary_sentinel_sites import (
    archived_rows, parse_pair, site_bounds, verified_bytes,
)
from check_japan_preliminary_surveillance import MANIFEST as RAPID_MANIFEST
from check_japan_regional_sentinel_sites import DATA, OKINAWA_ROW


YEAR = 2017
WEEKS = range(1, 53)
CHARTS = DATA / "okinawa-2017-reporting-chart-captures.csv"
CHART_TOLERANCE = 0.0025  # The PDFs quantize vector coordinates.
AREAS = ("Okinawa", "Japan")


def receipt_rows(path):
    with path.open(encoding="utf-8", newline="") as stream:
        return list(csv.DictReader(stream))


def load_captures(folder):
    captures = {}
    for entry in receipt_rows(CHARTS):
        name = entry["filename"]
        contents = verified_bytes(folder / name, entry["sha256"])
        digest = b32encode(sha1(contents).digest()).decode("ascii")
        audit.require(digest == entry["cdx_sha1_base32"], f"{name}: CDX digest mismatch")
        captures[name] = contents
    return captures


def check_notices(captures):
    december = html.fromstring(captures["okinawa-20171211235343.html"], parser=html.HTMLParser(encoding="utf-8"))
    january = html.fromstring(captures["okinawa-20180119174350.html"], parser=html.HTMLParser(encoding="utf-8"))
    filenames = {link.rsplit("/", 1)[-1] for link in december.xpath("//a/@href")}
    audit.require(
        {"syuuho2948.pdf", "syuuho2948.zip", "grafitiran2017oki.pdf", "grafitiran2017zen.pdf"} <= filenames,
        "December homepage: expected weekly attachments and annual chart links",
    )
    for page, phrase, issued in (
        (december, "2017年48週分11/27～12/3", "H29.12.6"),
        (january, "2017年52週分12/25～12/31", "H30.1.6"),
    ):
        found = [item.text_content() for item in page.xpath("//li")]
        audit.require(any(phrase in item and issued in item for item in found), f"Missing notice for {phrase}")


def plotted_rates(pdf, scope, created, left_axis, top_tick, tick_count):
    with pymupdf.open(stream=pdf, filetype="pdf") as document:
        for key in ("creationDate", "modDate"):
            audit.require(document.metadata[key] == created, f"{scope} chart: unexpected {key}")
        page = document[0]
        words = "".join(page.get_text().split())
        audit.require(f"週別報告数（{scope}）2017年第52週現在" in words, f"{scope} chart: year and scope")
        audit.require("RSウイルス感染症" in words, f"{scope} chart: RSV label")
        drawings = page.get_drawings()

    ticks, = [item for item in drawings if item["color"] == (0, 0, 0)
              and abs(item["rect"].x0 - left_axis) < 0.05 and 1 < item["rect"].width < 4
              and len(item["items"]) == tick_count]
    (line,) = [item for item in drawings if item["color"] == (1, 0, 0)
               and left_axis < item["rect"].x0 < left_axis + 4 and item["rect"].y0 < 240
               and len(item["items"]) == len(WEEKS) - 1]
    segments = line["items"]
    audit.require(all(kind == "l" for kind, *_ in segments), f"{scope} chart: expected straight segments")
    audit.require(all(a[2] == b[1] for a, b in zip(segments, segments[1:])), f"{scope} chart: path gaps")
    points = [segments[0][1], *(item[2] for item in segments)]
    width = (points[-1].x - points[0].x) / (len(WEEKS) - 1)
    audit.require(all(abs(p.x - (points[0].x + i * width)) < 0.09 for i, p in enumerate(points)),
                  f"{scope} chart: expected evenly spaced weekly points")
    ymin, ymax = ticks["rect"].y0, ticks["rect"].y1
    values = [(ymax - p.y) / (ymax - ymin) * top_tick for p in points]
    hundredths = [round(value * 100) for value in values]
    audit.require(all(abs(value - rate / 100) <= CHART_TOLERANCE
                      for value, rate in zip(values, hundredths, strict=True)),
                  f"{scope} chart: unexpected rate precision")
    return hundredths


def yearbook_rates(folder):
    entry, = [r for r in receipt_rows(DATA / "japan-regional-sentinel-sources.csv")
              if r["source"] == "okinawa" and r["year"] == str(YEAR)]
    data = verified_bytes(folder / entry["filename"], entry["sha256"])
    with ZipFile(BytesIO(data)) as archive:
        (name,) = archive.namelist()
        layout = subprocess.run(
            ["pdftotext", "-layout", "-enc", "UTF-8", "-", "-"],
            input=archive.read(name), capture_output=True, check=True,
        ).stdout.decode("utf-8")
    for page in layout.split("\f"):
        heading = "".join(page.lstrip().splitlines()[0].split()) if page.strip() else ""
        if heading == "RSウイルス感染症（定点あたり報告数）":
            rates = {int(m[1]): [int(cell.replace(".", "")) for cell in m[2].split()[-2:]]
                     for line in page.splitlines() if (m := OKINAWA_ROW.fullmatch(line))}
            audit.require(list(rates) == list(WEEKS), "Okinawa yearbook: wrong week labels")
            return rates
    raise ValueError("Okinawa yearbook: missing RSV rate page")


def rounded_rate(count, sites):
    return (200 * count + sites) // (2 * sites)


def compare(folder):
    captures = load_captures(folder)
    check_notices(captures)
    graphs = (
        plotted_rates(captures["okinawa-2017-prefectural.pdf"], "県内", "D:20180110115531+09'00'", 325.66, 5, 6),
        plotted_rates(captures["okinawa-2017-national.pdf"], "全国", "D:20180106123705+09'00'", 321.42, 4, 9),
    )
    rates = yearbook_rates(folder)
    pins = audit.load_pins()
    for table in ("8-1", "14-1"):
        filename = audit.workbook_name(YEAR, table)
        verified_bytes(folder / filename, pins[filename])
    weeks, sites = audit.read_nesid_sites(folder, YEAR)
    with audit.workbook(folder, YEAR, "8-1") as (names, cases):
        final = list(audit.nesid_week_counts(YEAR, weeks, sites, names, cases))
    rapid = [row for row in receipt_rows(RAPID_MANIFEST) if row["week"].startswith(f"{YEAR}-")]
    audit.require([row["week"] for row in rapid] == [f"{YEAR}-W{w:02d}" for w in WEEKS],
                  "Rapid notice manifest: wrong week labels")
    for entry, (week, _, final_cases, final_sites) in zip(rapid, final, strict=True):
        label = entry["week"]
        contents = verified_bytes(folder / f"{label}.csv", entry["csv_sha256"])
        compiled, columns, rows = archived_rows(contents, YEAR, week)
        audit.require(compiled.isoformat() == entry["compiled_on"], f"{label}: compilation date")
        bounds = []
        for row in rows:
            controls = [pair for col in columns[:-1] if (pair := parse_pair(*row[col:col + 2], label))]
            bounds.append(site_bounds(controls, f"{label} {row[0]}"))
        lo, hi = bounds[0]
        bounds[0] = max(lo, sum(lo for lo, _ in bounds[1:])), min(hi, sum(hi for _, hi in bounds[1:]))
        for area_index, area, plot, yearbook in zip((47, 0), AREAS, graphs, rates[week], strict=True):
            lo, hi = bounds[area_index]
            audit.require(lo <= hi, f"{label} {area}: inconsistent site interval")
            count = int(rows[area_index][columns[-1]])
            plotted = plot[week - 1]
            rapid_rates = {rounded_rate(count, n) for n in range(lo, hi + 1)}
            final_count, final_exposure = final_cases[area_index], final_sites[area_index]
            final_rate = rounded_rate(final_count, final_exposure)
            yield (label, area, plotted, count, lo, hi, min(rapid_rates), max(rapid_rates),
                   final_count, final_exposure, final_rate, yearbook,
                   plotted in rapid_rates, plotted == final_rate, plotted == yearbook)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sources", type=Path, help="verified archive and comparison files")
    records = list(compare(parser.parse_args().sources))
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow((
        "week", "area", "plotted_hundredths", "rapid_reports", "rapid_sites_min", "rapid_sites_max",
        "rapid_rate_min", "rapid_rate_max", "final_reports", "final_sites", "final_hundredths",
        "yearbook_hundredths", "rapid_compatible", "final_match", "yearbook_match",
    ))
    writer.writerows(records)


if __name__ == "__main__":
    main()
