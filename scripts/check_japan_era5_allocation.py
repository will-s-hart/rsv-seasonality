#!/usr/bin/env python3
"""Reconcile an optional Japan e-Stat allocation receipt against the pinned sources."""

import argparse
from collections import Counter, defaultdict
import csv
from decimal import Decimal, DecimalException
from hashlib import sha256
import json
from pathlib import Path

import check_japan_2010_small_areas as census
from check_pilot_weather_join import read_table


OWNERSHIP_FIELDS = {"boundary_key", "owner_key"}
CELL_FIELDS = {"latitude", "longitude", "allocated_residents"}
LEDGER_FIELDS = CELL_FIELDS | {"owner_key", "owner_area_m2", "overlap_area_m2"}
SUMMARY_FIELDS = CELL_FIELDS | {"prefecture_code", "clock", "population_share"}
QUARTER_DEGREE = Decimal("0.25")


def pinned_ownership(directory):
    paths = census.check_sources(directory)
    boundary_owners, published_residents, municipal_controls, prefectural_controls = {}, {}, {}, {}
    for prefecture, (_, total) in census.PREFECTURES.items():
        rows = census.read_table(paths[prefecture, "population"])
        features, gis_residents, area = census.read_boundaries(paths[prefecture, "boundary"], prefecture)
        census.check_combined_groups(rows, features)
        owners, controls = census.check_population_ownership(
            prefecture, rows, features, gis_residents, area, report=False,
        )
        if sum(controls.values()) != total or sum(gis_residents.values()) != total:
            raise ValueError(f"{prefecture}: pinned prefecture population totals disagree")
        boundary_owners.update({key: owners.get(key, "") for key in features})
        published_residents.update({owner: int(rows[owner][11]) for owner in set(owners.values())})
        municipal_controls.update(controls)
        prefectural_controls[prefecture] = total
    return boundary_owners, published_residents, municipal_controls, prefectural_controls


def require_same_keys(observed, expected, label):
    missing = expected.keys() - observed.keys()
    unexpected = observed.keys() - expected.keys()
    if missing or unexpected:
        raise ValueError(f"{label}: {len(missing)} missing and {len(unexpected)} unexpected keys")


def reconcile_ownership(rows, expected):
    observed = {}
    for row in rows:
        key = row["boundary_key"]
        if key in observed:
            raise ValueError(f"{key}: duplicate boundary key")
        observed[key] = row["owner_key"]
    require_same_keys(observed, expected, "boundary ownership")
    for key, owner in expected.items():
        if observed[key] != owner:
            raise ValueError(f"{key}: boundary ownership differs from the pinned assignment")


def nonnegative(value, label):
    number = Decimal(value)
    if not number.is_finite() or number < 0:
        raise ValueError(f"{label}: expected a finite nonnegative value")
    return number


def cell_coordinates(row):
    latitude, longitude = Decimal(row["latitude"]), Decimal(row["longitude"])
    if (not latitude.is_finite() or not longitude.is_finite()
            or not -90 <= latitude <= 90 or not 0 <= longitude < 360
            or latitude % QUARTER_DEGREE or longitude % QUARTER_DEGREE):
        raise ValueError("expected a quarter-degree ERA5 cell centre")
    return latitude, longitude


def checked_residual(observed, expected, tolerance, label):
    residual = observed - expected
    if abs(residual) > tolerance:
        raise ValueError(f"{label}: residual {residual} exceeds tolerance {tolerance}")
    return residual


def reconcile_ledger(rows, published, area_atol, residents_atol):
    owner_areas = {}
    area_totals, resident_totals, cells = (defaultdict(Decimal) for _ in range(3))
    seen = set()
    area_residuals = {}
    max_population_residual = Decimal(0)
    for row in rows:
        owner = row["owner_key"]
        if owner not in published:
            raise ValueError(f"{owner}: unknown numeric population owner")
        area = nonnegative(row["owner_area_m2"], f"{owner} owner area")
        overlap = nonnegative(row["overlap_area_m2"], f"{owner} overlap area")
        allocated = nonnegative(row["allocated_residents"], f"{owner} allocated residents")
        if owner_areas.setdefault(owner, area) != area:
            raise ValueError(f"{owner}: inconsistent owner area")
        if area == 0:
            if any((row["latitude"], row["longitude"], published[owner], overlap, allocated)):
                raise ValueError(f"{owner}: a zero-area owner must have zero population and a blank cell")
            cell = None
        else:
            cell = cell_coordinates(row)
            if overlap == 0:
                raise ValueError(f"{owner}: expected a positive overlap area")
            expected = published[owner] * overlap / area
            if (allocated > 0) != (expected > 0):
                raise ValueError(f"{owner}: positive allocation disagrees with the area and population")
            checked_residual(allocated, expected, residents_atol, f"{owner} {cell} allocation")
            if allocated > 0:
                cells[owner[:2], *cell] += allocated
        if (owner, cell) in seen:
            raise ValueError(f"{owner}: duplicate owner-cell key")
        seen.add((owner, cell))
        area_totals[owner] += overlap
        resident_totals[owner] += allocated
    require_same_keys(owner_areas, published, "ledger owners")
    for owner, area in owner_areas.items():
        area_residuals[owner] = checked_residual(
            area_totals[owner], area, area_atol, f"{owner} area closure",
        )
        residual = checked_residual(
            resident_totals[owner], published[owner], residents_atol, f"{owner} population closure",
        )
        max_population_residual = max(max_population_residual, abs(residual))
    return resident_totals, cells, area_residuals, max_population_residual


def owner_group_totals(values, key_length):
    totals = defaultdict(Decimal)
    for owner, value in values.items():
        totals[owner[:key_length]] += value
    return totals


def reconcile_controls(allocated_by_owner, controls, key_length, tolerance):
    totals = owner_group_totals(allocated_by_owner, key_length)
    require_same_keys(totals, controls, "population controls")
    return {
        code: checked_residual(totals[code], control, tolerance, f"{code} population control")
        for code, control in controls.items()
    }


def reconcile_cells(rows, expected_cells, prefectural_controls, residents_atol, share_atol):
    cells = {}
    sum_residents, sum_shares = defaultdict(Decimal), defaultdict(Decimal)
    for row in rows:
        prefecture = row["prefecture_code"]
        if prefecture not in prefectural_controls or row["clock"] != "Asia/Tokyo":
            raise ValueError(f"{prefecture}: unexpected prefecture or clock")
        key = prefecture, *cell_coordinates(row)
        if key in cells:
            raise ValueError(f"{key}: duplicate prefecture-cell key")
        residents = nonnegative(row["allocated_residents"], f"{key} allocated residents")
        share = nonnegative(row["population_share"], f"{key} population share")
        if residents == 0 or not 0 < share <= 1:
            raise ValueError(f"{key}: expected positive residents and a share in (0, 1]")
        checked_residual(share, residents / prefectural_controls[prefecture], share_atol, f"{key} share")
        cells[key] = residents
        sum_residents[prefecture] += residents
        sum_shares[prefecture] += share
    require_same_keys(cells, expected_cells, "positive prefecture cells")
    for key, residents in cells.items():
        checked_residual(residents, expected_cells[key], residents_atol, f"{key} cell total")
    for prefecture, population in prefectural_controls.items():
        checked_residual(sum_residents[prefecture], population, residents_atol, f"{prefecture} cell population")
        checked_residual(sum_shares[prefecture], 1, share_atol, f"{prefecture} cell shares")
    return Counter(key[0] for key in cells)


def verify_receipt(inputs, ownership_file, ledger_file, cell_file, *, area_atol, residents_atol, share_atol):
    boundary_owners, published, municipalities, prefectures = pinned_ownership(inputs)
    ownership, ownership_hash = read_table(ownership_file, OWNERSHIP_FIELDS)
    ledger, ledger_hash = read_table(ledger_file, LEDGER_FIELDS)
    cells, cell_hash = read_table(cell_file, SUMMARY_FIELDS)

    reconcile_ownership(ownership, boundary_owners)
    resident_totals, cell_totals, area_residuals, max_population_residual = reconcile_ledger(
        ledger, published, area_atol, residents_atol,
    )
    municipal_residuals = reconcile_controls(resident_totals, municipalities, 5, residents_atol)
    prefectural_residuals = reconcile_controls(resident_totals, prefectures, 2, residents_atol)
    municipal_area_residuals = owner_group_totals(area_residuals, 5)
    prefectural_area_residuals = owner_group_totals(area_residuals, 2)
    cell_counts = reconcile_cells(cells, cell_totals, prefectures, residents_atol, share_atol)
    return {
        "source_manifest_sha256": sha256(census.SOURCES.read_bytes()).hexdigest(),
        "ownership_sha256": ownership_hash,
        "ledger_sha256": ledger_hash,
        "cells_sha256": cell_hash,
        "boundary_keys": len(boundary_owners),
        "unassigned_boundary_keys": sum(not owner for owner in boundary_owners.values()),
        "published_owners": len(published),
        "municipality_ward_controls": len(municipalities),
        "ledger_rows": len(ledger),
        "positive_cells_by_prefecture": dict(cell_counts),
        "population_by_prefecture": prefectures,
        "population_residuals_by_municipality_ward": {k: str(v) for k, v in municipal_residuals.items()},
        "population_residuals_by_prefecture": {k: str(v) for k, v in prefectural_residuals.items()},
        "area_residuals_m2_by_municipality_ward": {k: str(v) for k, v in municipal_area_residuals.items()},
        "area_residuals_m2_by_prefecture": {k: str(v) for k, v in prefectural_area_residuals.items()},
        "max_abs_owner_area_residual_m2": str(max(map(abs, area_residuals.values()))),
        "max_abs_owner_population_residual": str(max_population_residual),
        "max_abs_municipality_ward_population_residual": str(max(map(abs, municipal_residuals.values()))),
        "area_atol_m2": str(area_atol),
        "residents_atol": str(residents_atol),
        "share_atol": str(share_atol),
    }


def tolerance(value):
    try:
        return nonnegative(value, "absolute tolerance")
    except (ValueError, DecimalException) as error:
        raise argparse.ArgumentTypeError("expected a finite nonnegative absolute tolerance") from error


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("inputs", type=Path, help="directory with the four pinned e-Stat sources")
    parser.add_argument("ownership", type=Path, help="boundary-key to numeric-owner CSV")
    parser.add_argument("ledger", type=Path, help="owner-cell area and population CSV")
    parser.add_argument("cells", type=Path, help="positive prefecture-cell shares CSV")
    parser.add_argument("--area-atol-m2", type=tolerance, required=True)
    parser.add_argument("--residents-atol", type=tolerance, required=True)
    parser.add_argument("--share-atol", type=tolerance, required=True)
    args = parser.parse_args()
    try:
        result = verify_receipt(args.inputs, args.ownership, args.ledger, args.cells,
                                area_atol=args.area_atol_m2, residents_atol=args.residents_atol,
                                share_atol=args.share_atol)
    except (ValueError, OSError, DecimalException, csv.Error, ModuleNotFoundError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(result, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
