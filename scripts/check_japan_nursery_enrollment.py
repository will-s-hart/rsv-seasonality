#!/usr/bin/env python3
"""Reconcile October nursery enrollment in Hokkaido and Okinawa to the Yearbook."""

import argparse
import csv
from hashlib import sha256
from io import BytesIO, StringIO
from pathlib import Path
import sys
from unicodedata import normalize

import openpyxl
import xlrd

from check_surveillance_sources import NESID_AREAS, require


MANIFEST = Path(__file__).resolve().parents[1] / "data" / "japan-nursery-enrollment-sources.csv"
YEARS = range(2013, 2020)
PREFECTURES = ("北海道", *(place.split("(")[0][:-1] for place in NESID_AREAS[2:]))
PILOT_AREAS = {
    "全国": (),
    "北海道": ("札幌市", "旭川市", "函館市"),
    "沖縄": ("那覇市",),
}
AGES = ("0歳", "1歳", "2歳", "3歳", "4歳", "5歳", "6歳以上")


def clean(text):
    return "".join(normalize("NFKC", text).split())


def count(value):
    if value == "-":
        return None
    number = int(value)
    require(number >= 0 and (not isinstance(value, float) or value == number), "Invalid count")
    return number


def sum_cells(rows):
    return tuple(
        sum(value for value in column if value is not None)
        if any(value is not None for value in column) else None
        for column in zip(*rows, strict=True)
    )


def read_h12(contents, year):
    rows = list(csv.reader(StringIO(contents.decode("cp932"), newline="")))
    require("10月1日" in clean("".join(rows[0])), f"{year}: October 1 reference date")
    first = next(i for i, row in enumerate(rows) if row and clean(row[0]) == "全国")
    age_labels = ("総数", *AGES, *(("不詳",) if year < 2015 else ()))
    width = len(age_labels)
    columns = (1,) if year < 2015 else (1, 33)
    for i in columns:
        require(
            tuple(map(clean, rows[first - 1][i:i + width])) == age_labels,
            f"{year}: unexpected H12 age labels",
        )
    if year >= 2015:
        group = "小規模保育事業所" if year < 2018 else "地域型保育事業所"
        require(
            clean(rows[first - 3][1]) == "0400保育所等"
            and clean(rows[first - 3][33]) == "0401" + group,
            f"{year}: unexpected H12 facility groups",
        )
    data = {}
    for row in rows[first:]:
        if len(row) < 2 or not row[1].strip():
            continue
        place = clean(row[0])
        require(place not in data, f"{year}: repeated jurisdiction {place}")
        data[place] = tuple(tuple(map(count, row[i:i + width])) for i in columns)
    require(tuple(data)[:48] == ("全国", *PREFECTURES), f"{year}: unexpected prefecture labels")
    require((len(data) == 48) == (year >= 2018), f"{year}: unexpected city rows")
    return data


def read_yearbook(contents, year):
    if year <= 2017:
        sheet = xlrd.open_workbook(file_contents=contents).sheet_by_index(0)
        rows = [sheet.row_values(i) for i in range(sheet.nrows)]
    else:
        with BytesIO(contents) as stream:
            book = openpyxl.load_workbook(stream, read_only=True, data_only=True)
            try:
                rows = list(book.worksheets[0].values)
            finally:
                book.close()
    if year == 2013:
        require("Figures by prefecture refer to those for 2013" in rows[72][0], "2013 Yearbook year")
        return {"全国": (count(rows[18][14]),), **{
            row[0][2:]: (count(row[14]),) for row in rows[20:67]
        }}
    require(str(year) in rows[1][0], f"{year}: wrong Yearbook year")
    columns = (5,) if year == 2014 else (4, 7)
    return {
        row[0]: tuple(count(row[i]) for i in columns)
        for row in rows if row[0] in ("全国", *PREFECTURES)
    }


def reconcile(contents, control, year):
    data = read_h12(contents, year)
    controls = read_yearbook(control, year)
    group_names = ("nurseries",)
    if year >= 2015:
        group_names += ("small_scale_childcare" if year < 2018 else "regional_childcare",)
    for group, name in enumerate(group_names):
        national = data["全国"][group]
        sum_areas = sum_cells(row[group] for place, row in data.items() if place != "全国")
        if year < 2018:
            require(national == sum_areas, f"{year}: national H12 total differs from area sum")
            for place, values in data.items():
                total, *ages = values[group]
                require((total or 0) == sum(value or 0 for value in ages), f"{year}: {place} age sum")
        places = data if year >= 2018 else PILOT_AREAS
        for place in places:
            cities = PILOT_AREAS[place] if year < 2018 else ()
            values = sum_cells(data[key][group] for key in (place, *cities))
            total, *ages = values
            expected = controls[place][group]
            matches = abs(total - 1000 * expected) <= 500 if year == 2013 else total == expected
            require(matches, f"{year}: {place} {name} Yearbook control {expected} differs from {total}")
            if place in PILOT_AREAS:
                age_residual = None if total is None else total - sum(value or 0 for value in ages)
                national_residual = national[0] - sum_areas[0] if place == "全国" else None
                yield (
                    year, place, name, "estimated" if year >= 2018 else "reported",
                    *("-" if value is None else value for value in values),
                    *(("",) if year >= 2015 else ()),
                    age_residual, national_residual,
                )


def replay(source_directory):
    with MANIFEST.open(encoding="utf-8", newline="") as stream:
        records = list(csv.DictReader(stream))
    expected = [(year, series) for year in YEARS for series in ("H12", "Yearbook")]
    require([(int(row["year"]), row["series"]) for row in records] == expected, "Source manifest coverage")
    for year, group in zip(YEARS, zip(records[::2], records[1::2]), strict=True):
        contents = []
        for row in group:
            document = (source_directory / row["filename"]).read_bytes()
            require(sha256(document).hexdigest() == row["sha256"], f"{row['filename']}: SHA-256 mismatch")
            contents.append(document)
        yield from reconcile(*contents, year)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source_directory", type=Path, help="Original H12 and Yearbook files")
    args = parser.parse_args()
    rows = list(replay(args.source_directory))
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow([
        "year", "area", "facility_group", "value_type", "total", "age_0", "age_1", "age_2",
        "age_3", "age_4", "age_5", "age_6_or_older", "age_unknown", "total_minus_age_sum",
        "national_total_minus_area_sum",
    ])
    writer.writerows(rows)


if __name__ == "__main__":
    main()
