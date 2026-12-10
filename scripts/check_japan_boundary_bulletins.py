#!/usr/bin/env python3
"""Verify dated Japan IDWR bulletin and rapid tables around the pilot boundaries."""

import argparse
from collections import Counter
from contextlib import ExitStack
import csv
from datetime import date
import json
from pathlib import Path
import re
import subprocess
from unicodedata import normalize
from urllib.parse import urljoin

from lxml import html
import xlrd

import check_surveillance_sources as audit
from check_japan_preliminary_sentinel_sites import (
    AREAS, archived_rows, parse_pair, site_bounds, verified_bytes,
)
from check_japan_preliminary_surveillance import read_archive_page, read_preliminary_counts


LEDGER = Path(__file__).resolve().parents[1] / "data" / "japan-idwr-boundary-bulletin-sources.csv"
WEEKS = {2012: range(49, 53), 2013: range(1, 3), 2019: range(51, 53)}
JA_DATE = r"(\d{4})年\s*(\d{1,2})月\s*(\d{1,2})日"
PDF_ROW = re.compile(r"^\s*(.*?)\s{2,}([\d.-]+(?:\s+[\d.-]+)+)\s*$", re.MULTILINE)


def bulletin_rows(text, year, week, label):
    start, end = audit.japan_week_dates(year, week)
    cover = re.sub(r"\s+", "", normalize("NFKC", text.split("\f", 1)[0]))
    audit.require(
        re.search(rf"{year}年第{week}週\({start.month}月{start.day}日[~〜]"
                  rf"{end.month}月{end.day}日\)", cover) is not None, f"{label}: wrong cover dates",
    )
    page_re = re.compile(rf"報告数・定点当り報告数，疾病・都道府県別[^\n]*{year}年(?:第)?{week}週")
    pages = [(i, page) for i, page in enumerate(text.split("\f"), 1) if page_re.search(page)]
    audit.require(len(pages) == 2, f"{label}: expected two weekly paediatric table pages")
    matrices = []
    for _, page in pages:
        rows = [(name, values.split()) for printable, values in PDF_ROW.findall(page)
                if (name := "".join(printable.split())) in AREAS]
        audit.require([name for name, _ in rows] == list(AREAS), f"{label}: unexpected bulletin areas")
        matrices.append(dict(rows))
    first, second = matrices
    supports_rate = year >= 2018
    offset = 0 if supports_rate else 2  # Pertussis precedes herpangina in the earlier issues.
    result = []
    for area in AREAS:
        leading, trailing = first[area], second[area]
        audit.require(len(leading) == 17 + supports_rate and len(trailing) == 18,
                      f"{label} {area}: invalid bulletin row width")
        cells = [*zip(leading[-14::2], leading[-13::2]),
                 *zip(trailing[offset:offset + 4:2], trailing[offset + 1:offset + 4:2]),
                 (leading[2], leading[3] if supports_rate else "")]
        result.append(tuple((count.removesuffix("."), rate) for count, rate in cells))
    return [i for i, _ in pages], result


def issue_date(index, index_url, bulletin_url, text, label):
    document = html.fromstring(index)
    links = [el for el in document.xpath("//a[@href]")
             if urljoin(index_url, el.get("href")) == bulletin_url]
    audit.require(len(links) == 1, f"{label}: unexpected bulletin index links")
    paragraph = links[0].xpath("ancestor::p[1]")[0]
    from_index = re.search(JA_DATE + "発行", paragraph.text_content())
    if from_index is None:
        from_index = re.search(JA_DATE + "発行", paragraph.xpath("following-sibling::p[1]")[0].text_content())
    from_pdf = re.search(r"感染症週報[ \t]+第\d+巻[ \t]+第[^\n]+?号[ \t]+" + JA_DATE + "発行", text)
    audit.require(from_index and from_pdf and from_index.groups() == from_pdf.groups(),
                  f"{label}: bulletin index and printed colophon disagree")
    return date(*map(int, from_pdf.groups()))


def compare_yearbook(year, raw_sources, final_dir):
    with ExitStack() as stack:
        books = {}
        for number, reader in (("08_1", "8-1"), ("14_1", "14-1")):
            if year == 2012:
                book = xlrd.open_workbook(file_contents=raw_sources["annual_workbook", number],
                                          on_demand=True)
                stack.callback(book.release_resources)
                books[reader] = book.sheet_names(), lambda name, height, book=book: [
                    book.sheet_by_name(name).row_values(i) for i in range(height)
                ]
            else:
                filename = audit.workbook_name(year, reader)
                verified_bytes(final_dir / filename, audit.load_pins()[filename])
                books[reader] = stack.enter_context(audit.workbook(final_dir, year, reader))
        names, read_cases = books["8-1"]
        _, read_sites = books["14-1"]
        sites = read_sites(audit.PEDIATRIC, 53)
        audit.check_areas(sites[5:], f"{year} sentinel")
        weeks = date(year, 12, 28).isocalendar().week
        labels = [int(re.match(r"(\d+)週", normalize("NFKC", title))[1]) for title in sites[4][3:]]
        audit.require(labels == list(range(1, weeks + 1)), f"{year}: unexpected site week columns")
        final = {week: (cases, counts) for week, _, cases, counts
                 in audit.nesid_week_counts(year, weeks, sites, names, read_cases)}
        if year == 2012:
            yearbook = read_cases(audit.TOTAL, 54)
            audit.check_areas(yearbook[6:], "2012 annual cases")
            column = audit.rsv_column(yearbook)
            annual = audit.integer_counts([r[column] for r in yearbook[6:]], "2012 annual cases")
            agebook = xlrd.open_workbook(file_contents=raw_sources["annual_workbook", "12_1"])
            age_rows = [agebook.sheet_by_name(audit.RSV).row_values(i) for i in range(55)]
            audit.check_areas(age_rows[7:], "2012 annual age workbook")
            age_column, _ = audit.check_ages(age_rows, "2012 annual age workbook")
            age_totals = audit.integer_counts([r[age_column] for r in age_rows[7:]], "2012 age totals")
            audit.require(annual == age_totals == [sum(cases) for cases in zip(
                *(counts for counts, _ in final.values())
            )], "2012 annual case totals disagree")
        return final


def verify(source_dir, final_dir):
    with LEDGER.open(encoding="utf-8", newline="") as stream:
        entries = {(r["kind"], r["scope"]): r for r in csv.DictReader(stream)}
    verified = {key: verified_bytes(source_dir / r["filename"], r["sha256"])
                for key, r in entries.items()}
    bulletins = {}
    for (kind, scope), entry in entries.items():
        if kind == "bulletin":
            bulletins[scope] = subprocess.run(
                ["pdftotext", "-layout", "-enc", "UTF-8", "-", "-"],
                input=verified[kind, scope], capture_output=True, check=True,
            ).stdout.decode("utf-8")

    foreword = normalize("NFKC", " ".join(html.fromstring(
        verified["annual_foreword", "2012"]
    ).text_content().split()))
    cutoff = re.search(JA_DATE + r"時点\)までに報告されたデータ", foreword)
    audit.require(bool(cutoff), "2012 final workbook reporting cutoff absent from the foreword")
    output = {"2012_final_reporting_cutoff": date(*map(int, cutoff.groups())).isoformat(), "weeks": []}
    for year, weeks in WEEKS.items():
        final = compare_yearbook(year, verified, final_dir)
        if year == 2012:
            output["2012_final_week_area_pairs"] = sum(len(cases) for cases, _ in final.values())
            output["2012_final_national_cases"] = sum(cases[0] for cases, _ in final.values())
        for week in weeks:
            label = f"{year}-W{week:02d}"
            page = entries["rapid_page", label]
            rapid = entries["rapid_csv", label]
            csv_bytes = verified["rapid_csv", label]
            posted, dates_match = read_archive_page(
                verified["rapid_page", label], page["source_url"], rapid["source_url"], year, week,
            )
            compiled, weekly_cases = read_preliminary_counts(csv_bytes, year, week)
            _, columns, rows = archived_rows(csv_bytes, year, week)
            rapid_rows = [tuple(tuple(row[i:i + 2]) for i in columns) for row in rows]
            issue = "2013-W01-W02" if year == 2013 else label
            text = bulletins[issue]
            pub = issue_date(verified["bulletin_index", str(year)],
                             entries["bulletin_index", str(year)]["source_url"],
                             entries["bulletin", issue]["source_url"], text, label)
            pages, bulletin_data = bulletin_rows(text, year, week, label)
            start, end = audit.japan_week_dates(year, week)
            audit.require(dates_match and end <= compiled <= posted <= pub,
                          f"{label}: inconsistent diagnosis or release chronology")
            audit.require(rapid_rows == bulletin_data, f"{label}: different rapid and bulletin cells")
            final_cases, final_sites = final[week]
            site_spans = [site_bounds([p for pair in row[:-1] if (p := parse_pair(*pair, label))], label)
                          for row in rapid_rows]
            inferred = Counter(low == high for low, high in site_spans[1:])
            output["weeks"].append({
                "week": label, "diagnosis_start": start.isoformat(), "diagnosis_end": end.isoformat(),
                "rapid_compilation": compiled.isoformat(), "rapid_posted": posted.isoformat(),
                "bulletin_issued": pub.isoformat(), "bulletin_pdf_pages": pages,
                "total_rapid_bulletin_cells": len(rapid_rows) * len(columns),
                "rapid_prefectures_with_exact_sites": inferred[True],
                "final_prefectures_with_revised_cases": sum(
                    x != y for x, y in zip(weekly_cases[1:], final_cases[1:])
                ),
                "final_prefectures_outside_rapid_sites": sum(
                    not lo <= n <= hi for (lo, hi), n in zip(site_spans[1:], final_sites[1:])
                ),
                "areas": {AREAS[i]: {
                    "rapid_cases": weekly_cases[i], "rapid_sites": site_spans[i],
                    "final_cases": final_cases[i], "final_sites": final_sites[i],
                } for i in (0, 1, 47)},
            })
    return output


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source_dir", type=Path)
    parser.add_argument("final_dir", type=Path)
    args = parser.parse_args()
    print(json.dumps(verify(args.source_dir, args.final_dir), indent=2, ensure_ascii=False, sort_keys=True))


if __name__ == "__main__":
    main()
