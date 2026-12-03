#!/usr/bin/env python3
"""Compare archived Japan IDWR preliminary case counts with pinned final counts."""

import argparse
import csv
from datetime import date
from hashlib import sha256
from html import unescape
from io import StringIO
from pathlib import Path
import re
import sys
from unicodedata import normalize
from urllib.parse import urljoin

import check_surveillance_sources as audit


MANIFEST = Path(__file__).resolve().parents[1] / "data" / "japan-idwr-preliminary-2013-2019.csv"
AREAS = ["総数", *(label.split("(")[0] for label in audit.NESID_AREAS[1:])]


def checked_bytes(path, digest):
    contents = path.read_bytes()
    audit.require(sha256(contents).hexdigest() == digest, f"{path.name}: SHA-256 mismatch")
    return contents


def read_archive_page(contents, page_url, csv_url, year, week):
    label = f"{year}-W{week:02d}"
    html = contents.decode("utf-8")
    pattern = rf'''href=["']([^"']*{year}-{week:02d}-teiten\.csv)["']'''
    links = {urljoin(page_url, href) for href in re.findall(pattern, html)}
    audit.require(links == {csv_url}, f"{label}: unexpected weekly sentinel link")

    page_text = normalize("NFKC", unescape(re.sub(r"<[^>]+>", " ", html)))
    notices = re.findall(
        rf"(\d{{4}})\.\s*(\d{{1,2}})\.\s*(\d{{1,2}})\s*第\s*0?{week}\s*週\s*"
        r"\(\s*(\d{1,2})/(\d{1,2})\s*[~〜]\s*(\d{1,2})/(\d{1,2})\s*\)\s*"
        r"データを掲載しました",
        page_text,
    )
    audit.require(len(notices) == 1, f"{label}: expected one dated posting notice")
    post_year, month, day, start_month, start_day, end_month, end_day = map(int, notices[0])
    start, end = audit.japan_week_dates(year, week)
    dates_match = (start_month, start_day, end_month, end_day) == (
        start.month, start.day, end.month, end.day,
    )
    return date(post_year, month, day), dates_match


def read_preliminary_counts(contents, year, week):
    label = f"{year}-W{week:02d}"
    rows = list(csv.reader(StringIO(contents.decode("cp932"), newline="")))
    start, end = audit.japan_week_dates(year, week)
    interval = f"{year}年{week:02d}週({start:%m月%d日}～{end:%m月%d日})"
    audit.require(rows[1][0] == interval, f"{label}: CSV diagnosis interval does not match")
    compiled = re.fullmatch(r"(\d{4})年(\d{2})月(\d{2})日作成", rows[1][1])
    audit.require(compiled is not None, f"{label}: missing CSV compilation date")
    column = rows[2].index(audit.RSV)
    audit.require(rows[3][column:column + 2] == ["報告", "定当"], f"{label}: RSV columns")

    data = [row for row in rows[4:] if any(row)]
    audit.require([row[0] for row in data] == AREAS, f"{label}: unexpected prefecture labels")
    cells = [row[column] for row in data]
    audit.require(
        re.fullmatch(r"[0-9]+", cells[0]) is not None
        and all(re.fullmatch(r"[0-9]+|-", cell) for cell in cells[1:]),
        f"{label}: invalid RSV count",
    )
    counts = [0 if cell == "-" else int(cell) for cell in cells]
    audit.require(counts[0] == sum(counts[1:]), f"{label}: national RSV count differs from sum")
    return date(*map(int, compiled.groups())), counts


def final_counts(directory):
    pins = audit.load_pins()
    for year in audit.YEARS:
        for table in ("8-1", "14-1"):
            name = audit.workbook_name(year, table)
            checked_bytes(directory / name, pins[name])
        weeks, sites = audit.read_nesid_sites(directory, year)
        with audit.workbook(directory, year, "8-1") as (names, read_cases):
            for week, _, counts, _ in audit.nesid_week_counts(year, weeks, sites, names, read_cases):
                yield year, week, counts


def compare(directory, final_directory, manifest):
    with manifest.open(encoding="utf-8", newline="") as stream:
        entries = list(csv.DictReader(stream))
    final = list(final_counts(final_directory))
    expected = [f"{year}-W{week:02d}" for year, week, _ in final]
    audit.require([entry["week"] for entry in entries] == expected, "archive manifest week coverage")
    for entry, (year, week, counts) in zip(entries, final):
        key = entry["week"]
        page = checked_bytes(directory / f"{key}.html", entry["page_sha256"])
        csv_bytes = checked_bytes(directory / f"{key}.csv", entry["csv_sha256"])
        posted, notice_dates_match = read_archive_page(page, entry["page_url"], entry["csv_url"], year, week)
        compiled, preliminary = read_preliminary_counts(csv_bytes, year, week)
        audit.require(
            compiled.isoformat() == entry["compiled_on"]
            and posted.isoformat() == entry["archive_posted_on"],
            f"{key}: release dates differ from the capture manifest",
        )
        start, end = audit.japan_week_dates(year, week)
        audit.require(end <= compiled <= posted, f"{key}: unexpected release chronology")
        cell_delta = [new - old for old, new in zip(preliminary[1:], counts[1:])]
        yield (
            key, start, end, compiled, posted, (posted - end).days, notice_dates_match,
            preliminary[0], counts[0], sum(delta != 0 for delta in cell_delta),
            sum(abs(delta) for delta in cell_delta),
        )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path, help="local archive page and preliminary CSV captures")
    parser.add_argument("final_directory", type=Path, help="local pinned final NESID workbooks")
    parser.add_argument("--manifest", type=Path, default=MANIFEST, help="archive capture manifest")
    args = parser.parse_args()
    records = list(compare(args.directory, args.final_directory, args.manifest))
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow([
        "week", "diagnosis_start", "diagnosis_end", "compiled", "archive_posted",
        "posting_lag_days", "notice_dates_match", "preliminary_cases", "final_cases",
        "changed_prefectures", "absolute_prefecture_change",
    ])
    writer.writerows(records)


if __name__ == "__main__":
    main()
