#!/usr/bin/env python3
"""Reconcile the 2012 Japan foreign-birth appendix and later birth-year counts."""

import argparse
import csv
from hashlib import sha256
import json
from pathlib import Path

from check_japan_foreign_births import (
    MONTH_HEADER,
    NATIONALITIES,
    PREFECTURE_HEADER,
    national_month_counts,
    numeric_cells,
    prefecture_year_counts,
    table_rows,
)
from stage_japan_natality import compact

FATHER_HEADER = ["", "父-総数", *NATIONALITIES]
CURRENT = {
    1: ("000021997189", "3681f67255983aa25133e7a5d65db5b0b70758c9e68e3f3b321df341acc99aac"),
    2: ("000021997190", "e9860fcd675ed42e07a226276ce1d0fc01d81addf506a0327d293ef4fdf374f2"),
    3: ("000021997191", "628e6bef1140da0896937d250df9474649e6433892a0090e9c61780f98499d5b"),
    4: ("000021997192", "aef6d3ffc6921ff4fdaae69c98f06581c1aee93d6fcf9c2f4596e975888fb91a"),
}
LATER = {
    2013: ("000027231769", "1c676ab232bb2740f010ae4b7f715db87734e6f2d82230d5db2da5a140030b3e"),
    2014: ("000031288672", "ee46ed336d2e0a58849c68046ed23dc38bf63d018f0cd9b12ca4611130d14df8"),
    2015: ("000032019758", "2ef80540f04328c85d410f1ed1958034d41f71873a25ba9b34b2c2a145cbd5cf"),
    2016: ("000032019492", "cdeb26f976448a32b0fba157524e9dd5aab470843071f6ee616d9447f19fc5d7"),
    2017: ("000032019345", "11cd70685e85e5395cb4f4186b35517447424e0322e66e7857faef3c8abd28ba"),
    2018: ("000031881448", "349491d3fc8b6e5b57035d3d9e85145613c646bbe56424530782371cd6179303"),
    2019: ("000031981648", "9bf9160485c242d87972406ff849c40d874e00c7bb9db2acff63127161169673"),
    2020: ("000032118673", "b54621ed6e7e42cf99a4cea5f98f658bfe843f9a9c806384b36aaa2cef0dd596"),
    2021: ("000032235914", "cd809d21d9e1b2f55a208572eea1b2564b55dc29a31bc064c88e19f20690430d"),
}


def reconcile_current(source_dir):
    tables = {}
    headers = (FATHER_HEADER, MONTH_HEADER, FATHER_HEADER, PREFECTURE_HEADER)
    for number, header in enumerate(headers, start=1):
        source_id, digest = CURRENT[number]
        source = {"stat_infid": source_id, "sha256": digest}
        tables[number] = table_rows(source_dir, "2012", source, number, header)

    if tuple(row[0] for row in tables[1]) != ("母-総数", *NATIONALITIES):
        raise ValueError("unexpected maternal nationality groups in Table 1")
    parent_counts = [numeric_cells(row[1:], row[0]) for row in tables[1]]
    if any(row[0] != sum(row[1:]) for row in parent_counts):
        raise ValueError("paternal nationality groups do not sum to maternity totals")
    if parent_counts[0] != tuple(map(sum, zip(*parent_counts[1:], strict=True))):
        raise ValueError("maternal nationality groups do not sum to national marital births")

    marital_by_area = prefecture_year_counts(tables[3], "2012")
    all_by_area = prefecture_year_counts(tables[4], "2012")
    monthly, maternal_annual = national_month_counts(tables[2], "2012")
    if marital_by_area["national"] != parent_counts[0]:
        raise ValueError("national marital counts differ between Tables 1 and 3")
    if all_by_area["national"] != (monthly[0], *maternal_annual):
        raise ValueError("national full counts differ between Tables 2 and 4")
    if any(marital[0] > all_by_area[area][0] for area, marital in marital_by_area.items()):
        raise ValueError("marital counts exceed the full appendix count")

    return {
        area: {
            "all": all_by_area[area][0],
            "marital": marital_by_area[area][0],
            "nonmarital_by_difference": all_by_area[area][0] - marital_by_area[area][0],
        }
        for area in ("national", "01", "47")
    }


def reconcile_later(source_dir, edition, column):
    source_id, digest = LATER[edition]
    path = source_dir / f"{source_id}.csv"
    payload = path.read_bytes()
    if sha256(payload).hexdigest() != digest:
        raise ValueError(f"{path}: SHA-256 differs from the verified release")
    rows = [list(map(compact, row)) for row in csv.reader(payload.decode("cp932").splitlines(), strict=True)]
    era = f"平成{edition - 1988}年" if edition <= 2018 else f"令和{edition - 2018}年"
    if edition == 2019:
        era = "令和元年"
    if rows[0][0] != era or not rows[1][0].startswith("中巻付録【前年以前の日本における外国人】第1表-1"):
        raise ValueError(f"{path}: unexpected appendix or edition")
    start = next(index for index, row in enumerate(rows) if row[:3] == ["", "", "総数"])
    selected = rows[start].index(column)
    counts = []
    for index, label in enumerate(("出生", *NATIONALITIES)):
        offset = start + 1 + 3 * index
        triplet = rows[offset : offset + 3]
        labels = [row[:2] for row in triplet]
        if labels == [["出生数", "総数"], ["", "男"], ["", "女"]]:
            labels[0][0] = "出生"
        if labels != [[label, "総数"], ["", "男"], ["", "女"]]:
            raise ValueError(f"{path}: unexpected birth cells for {label}")
        total, male, female = numeric_cells([row[selected] for row in triplet], label)
        if total != male + female:
            raise ValueError(f"{path}: sex-specific counts differ from the total")
        counts.append((total, male, female))
    if counts[0] != tuple(map(sum, zip(*counts[1:], strict=True))):
        raise ValueError(f"{path}: nationality groups differ from the total")
    return dict(zip(("total", "male", "female"), counts[0], strict=True))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source_dir", type=Path, help="pinned e-Stat CSVs named by stat_infid")
    args = parser.parse_args()
    try:
        current = reconcile_current(args.source_dir)
        late = {
            edition: reconcile_later(args.source_dir, edition, "平成24年" if edition == 2013 else "24年")
            for edition in range(2013, 2021)
        }
        grouped = reconcile_later(args.source_dir, 2021, "24年以前")
    except (OSError, ValueError, IndexError, StopIteration, csv.Error) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    receipt = {
        "appendix_2012": current,
        "late_2012_by_edition": late,
        "resolved_late_2012": {field: sum(counts[field] for counts in late.values()) for field in late[2013]},
        "late_2012_or_earlier_in_2021": grouped,
    }
    print(json.dumps(receipt, indent=2))


if __name__ == "__main__":
    main()
