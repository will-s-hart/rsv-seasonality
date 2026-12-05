"""Extract the published qualitative RSV antigen billing code from pinned NDB tables."""

import argparse
import csv
from datetime import date
from hashlib import sha256
from io import BytesIO
from pathlib import Path
from urllib.request import urlopen

from openpyxl import load_workbook


SOURCES = Path(__file__).resolve().parents[1] / "data/pilots/ndb-rsv-antigen/sources.csv"
CODE = "160117610"
SETTINGS = {"外来": "outpatient", "入院": "inpatient"}


def worksheet_values(sheet, fiscal_year, tabulation, setting, totals):
    header, subheader = sheet.iter_rows(min_row=3, max_row=4, values_only=True)
    matches = [row for row in sheet.values if str(row[2]) == CODE]
    if len(matches) != 1 or header[5] != "総計" or matches[0][3] != "ＲＳウイルス抗原定性":
        raise ValueError(f"{sheet.title}: expected one qualitative RSV antigen row with a total")
    total, *counts = matches[0][5:]
    if type(total) is not int or total < 10:
        raise ValueError(f"{sheet.title}: unexpected total {total}")
    if totals.setdefault((fiscal_year, setting), total) != total:
        raise ValueError(f"{fiscal_year} {setting}: totals disagree across workbooks")
    if any(not (type(value) is int and value >= 10 or value in ("-", "‐")) for value in counts):
        raise ValueError(f"{sheet.title}: unexpected count or suppression marker")
    reported = sum(value for value in counts if type(value) is int)
    if reported > total or (all(type(value) is int for value in counts) and reported != total):
        raise ValueError(f"{sheet.title}: tabulation does not reconcile with its published total")

    start, stop = date(fiscal_year, 4, 1), date(fiscal_year + 1, 4, 1)
    if tabulation == "prefecture":
        ids = [f"{n:02}" for n in range(1, 48)]
        if list(header[6:]) != ids:
            raise ValueError(f"{sheet.title}: unexpected prefecture codes")
        yield ("national_total", start, stop, "", "", "", total)
        for prefecture, count in zip(ids, counts, strict=True):
            yield (tabulation, start, stop, prefecture, "", "", count)
    elif tabulation == "sex_age":
        bands = [f"{n}～{n + 4}歳" for n in range(0, 90, 5)] + ["90歳以上"]
        if (
            list(subheader[6:]) != bands * 2
            or header[6] not in ("男", "男性")
            or header[25] not in ("女", "女性")
        ):
            raise ValueError(f"{sheet.title}: unexpected sex or age bands")
        age_years = [f"{n}-{n + 4}" for n in range(0, 90, 5)] + ["90+"]
        for sex, values in zip(("male", "female"), (counts[:19], counts[19:]), strict=True):
            for band, count in zip(age_years, values, strict=True):
                yield (tabulation, start, stop, "", sex, band, count)
    else:
        months = [4, 5, 6, 7, 8, 9, 10, 11, 12, 1, 2, 3]
        if tabulation != "service_month" or list(header[6:]) != [f"{m}月" for m in months]:
            raise ValueError(f"{sheet.title}: unexpected monthly tabulation")
        for month, count in zip(months, counts, strict=True):
            begin = date(fiscal_year + (month < 4), month, 1)
            end = date(begin.year + (month == 12), month % 12 + 1, 1)
            yield (tabulation, begin, end, "", "", "", count)


def extract(sources):
    rows = []
    totals = {}
    for item in sources:
        fiscal_year = int(item["fiscal_year"])
        tabulation = item["tabulation"]
        with urlopen(item["workbook_url"], timeout=45) as response:
            data = response.read()
        if sha256(data).hexdigest() != item["sha256"]:
            raise ValueError(f"{fiscal_year} {tabulation}: workbook SHA-256 mismatch")
        workbook = load_workbook(BytesIO(data), read_only=True, data_only=True)
        try:
            for name, setting in SETTINGS.items():
                for row in worksheet_values(workbook[name], fiscal_year, tabulation, setting, totals):
                    rows.append((fiscal_year, CODE, setting, *row))
        finally:
            workbook.close()
    return rows


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, help="path for the extracted CSV")
    output = parser.parse_args().output
    with SOURCES.open(encoding="utf-8", newline="") as stream:
        rows = extract(csv.DictReader(stream))
    with output.open("w", encoding="utf-8", newline="") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow([
            "fiscal_year", "billing_code", "care_setting", "tabulation", "period_start",
            "period_end_exclusive", "provider_prefecture_code", "sex", "age_years", "billed_services",
        ])
        writer.writerows(rows)


if __name__ == "__main__":
    main()
