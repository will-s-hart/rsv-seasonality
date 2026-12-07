#!/usr/bin/env python3
"""Compare weekly paediatric site counts with Hokkaido and Okinawa publications."""

import argparse
import csv
from io import BytesIO, StringIO
from pathlib import Path
import re
import subprocess
import sys
from zipfile import ZipFile

import check_surveillance_sources as audit
from check_japan_preliminary_sentinel_sites import (
    archived_rows, parse_pair, site_bounds, verified_bytes,
)


DATA = Path(__file__).resolve().parents[1] / "data"
CONTROLS = {
    "602": "Ａ群溶血性レンサ球菌咽頭炎",
    "603": "感染性胃腸炎",
    "605": "手足口病",
}
LOCATIONS = {1: "北海道", 47: "沖縄県"}
HOLIDAY_WEEKS = (17, 18, 19)
OKINAWA_ROW = re.compile(
    r"\s*(?:\d+月\s+)?(\d{1,2})\s+(\d[\d,.]*(?:\s+\d[\d,.]*){7})\s*"
)


def hokkaido_pairs(contents, disease, year, weeks):
    rows = list(csv.reader(StringIO(contents.decode("cp932"), newline="")))
    audit.require(rows[:2] == [[f"{year}年"], [disease]], f"Hokkaido {year}: source title")
    week_header = ["保健所名", *(f"{year}年第{week:02d}週" for week in weeks)]
    sections = []
    for title, trailer in (("報告数", ["累積"]), ("定点あたり報告数", [])):
        start = rows.index([title]) + 1
        header = week_header + trailer
        audit.require(rows[start] == header, f"Hokkaido {year}: {title} week columns")
        end = rows.index([], start + 1) if [] in rows[start + 1:] else len(rows)
        body = rows[start + 1:end]
        audit.require(all(len(row) == len(header) for row in body), f"Hokkaido {year}: table width")
        section = {row[0]: row[1:len(week_header)] for row in body}
        audit.require(len(section) == len(body), f"Hokkaido {year}: repeated area")
        sections.append(section)
    counts, rates = sections
    audit.require(counts.keys() == rates.keys(), f"Hokkaido {year}: inconsistent areas")
    return {
        week: {
            area: parse_pair(values[index], rates[area][index], f"Hokkaido {year}-W{week:02d} {area}")
            for area, values in counts.items() if area != "全国"
        }
        for index, week in enumerate(weeks)
    }


def okinawa_pairs(contents, year, weeks):
    with ZipFile(BytesIO(contents)) as archive:
        (member,) = archive.namelist()
        audit.require(member.lower().endswith(".pdf"), f"Okinawa {year}: expected an annual PDF")
        pdf = archive.read(member)
    layout = subprocess.run(
        ["pdftotext", "-layout", "-enc", "UTF-8", "-", "-"], input=pdf, capture_output=True, check=True,
    ).stdout.decode("utf-8")
    areas = ["北部", "中部", "中央" if year == 2013 else "那覇市", "南部", "宮古", "八重山", "沖縄県"]
    count_title, rate_title = "実数", "定点あたり報告数"
    headings = {
        f"{disease.replace('Ａ', 'A')}（{kind}）": (code, kind)
        for code, disease in CONTROLS.items() for kind in (count_title, rate_title)
    }
    sections = {}
    for page in layout.split("\f"):
        lines = page.strip().splitlines()
        heading = "".join(lines[0].split()) if lines else ""
        if heading not in headings:
            continue
        key = headings[heading]
        audit.require(key not in sections, f"Okinawa {year}: repeated {heading}")
        header = ["月", "週", *areas, "全国"]
        audit.require(any(line.split() == header for line in lines), f"Okinawa {year}: area columns")
        rows = {}
        for line in lines[1:]:
            match = OKINAWA_ROW.fullmatch(line)
            if match:
                week = int(match[1])
                audit.require(week not in rows, f"Okinawa {year}: repeated week in {heading}")
                rows[week] = match[2].replace(",", "").split()[:-1]
        audit.require(list(rows) == list(weeks), f"Okinawa {year}: week rows in {heading}")
        sections[key] = rows
    audit.require(sections.keys() == set(headings.values()), f"Okinawa {year}: missing tables")
    return [
        {
            week: {
                area: parse_pair(count, rate, f"Okinawa {year}-W{week:02d} {area}")
                for area, count, rate in zip(areas, sections[code, count_title][week],
                                             sections[code, rate_title][week], strict=True)
            }
            for week in weeks
        }
        for code in CONTROLS
    ]


def local_site_bounds(tables, week, prefecture, label):
    by_disease = [table[week] for table in tables]
    for areas in by_disease:
        provincial = areas[prefecture]
        total = sum(pair[0] for area, pair in areas.items() if area != prefecture and pair is not None)
        audit.require(provincial is not None and provincial[0] == total, f"{label}: unmatched area counts")
        audit.require(areas.keys() == by_disease[0].keys(), f"{label}: inconsistent area names")
    result = {}
    for area in by_disease[0]:
        pairs = [table[area] for table in by_disease if table[area] is not None]
        # All-zero or blank rates do not establish how many sites participated.
        result[area] = (site_bounds(pairs, f"{label} {area}")
                        if any(rate for _, rate in pairs) else (None, None))
    prefecture_low, prefecture_high = result[prefecture]
    area_bounds = [bounds for area, bounds in result.items() if area != prefecture]
    audit.require(prefecture_low is not None, f"{label}: unbounded prefecture sites")
    audit.require(sum(low or 0 for low, _ in area_bounds) <= prefecture_high,
                  f"{label}: area site minimum exceeds prefecture site maximum")
    if all(high is not None for _, high in area_bounds):
        audit.require(sum(high for _, high in area_bounds) >= prefecture_low,
                      f"{label}: area site maximum is below prefecture site minimum")
    return result


def compare_sources(local_dir, final_dir, archive_dir):
    with (DATA / "japan-regional-sentinel-sources.csv").open(encoding="utf-8", newline="") as stream:
        local_pins = {(row["source"], int(row["year"])): (row["filename"], row["sha256"])
                      for row in csv.DictReader(stream)}
    with (DATA / "japan-idwr-preliminary-2013-2019.csv").open(encoding="utf-8", newline="") as stream:
        archive_pins = {row["week"]: row["csv_sha256"] for row in csv.DictReader(stream)}
    final_pins = audit.load_pins()
    for year in audit.YEARS:
        filename = audit.workbook_name(year, "14-1")
        verified_bytes(final_dir / filename, final_pins[filename])
        total_weeks, final = audit.read_nesid_sites(final_dir, year)
        weeks = range(1, total_weeks + 1)
        hokkaido = []
        for code, disease in CONTROLS.items():
            filename, digest = local_pins[code, year]
            hokkaido.append(hokkaido_pairs(verified_bytes(local_dir / filename, digest), disease, year, weeks))
        filename, digest = local_pins["okinawa", year]
        okinawa = okinawa_pairs(verified_bytes(local_dir / filename, digest), year, weeks)
        for week in weeks:
            key = f"{year}-W{week:02d}"
            start, end = audit.japan_week_dates(year, week)
            contents = verified_bytes(archive_dir / f"{key}.csv", archive_pins[key])
            _, columns, archived = archived_rows(contents, year, week)
            for code, tables in zip(LOCATIONS, (hokkaido, okinawa), strict=True):
                prefecture = LOCATIONS[code]
                bounds = local_site_bounds(tables, week, prefecture, f"{key} {prefecture}")
                row = archived[code]
                pairs = [parse_pair(*row[column:column + 2], f"{key} {prefecture}") for column in columns[:-1]]
                archived_low, archived_high = site_bounds((pair for pair in pairs if pair is not None), key)
                (sites,) = audit.integer_counts([final[5 + code][week + 2]], key, 1)
                low, high = bounds[prefecture]
                yield key, start, end, f"{code:02d}", "", low, high, archived_low, archived_high, sites
                if year == 2019 and week in HOLIDAY_WEEKS:
                    for area, (low, high) in bounds.items():
                        if area != prefecture:
                            yield key, start, end, f"{code:02d}", area, low, high, None, None, None


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("local_dir", type=Path, help="pinned prefectural CSV and ZIP files")
    parser.add_argument("final_dir", type=Path, help="pinned final NESID Table 14-1 workbooks")
    parser.add_argument("archive_dir", type=Path, help="pinned preliminary IDWR weekly CSVs")
    args = parser.parse_args()
    rows = list(compare_sources(args.local_dir, args.final_dir, args.archive_dir))
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(("week", "diagnosis_start", "diagnosis_end", "prefecture_code", "health_centre_area",
                     "regional_sites_min", "regional_sites_max", "archived_sites_min", "archived_sites_max",
                     "final_sites"))
    writer.writerows(rows)


if __name__ == "__main__":
    main()
