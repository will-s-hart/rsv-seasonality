#!/usr/bin/env python3
"""Build a resident-weight reference for Japan's ERA5 grid from pinned e-Stat inputs."""

import argparse
from bisect import bisect_left, bisect_right
from collections import defaultdict
import csv
from functools import cache
from math import ceil, floor, fsum
from pathlib import Path
from tempfile import TemporaryDirectory

from osgeo import gdal, ogr, osr

import check_japan_2010_small_areas as census


def spatial_reference(epsg):
    system = osr.SpatialReference()
    system.ImportFromEPSG(epsg)
    system.SetAxisMappingStrategy(osr.OAMS_TRADITIONAL_GIS_ORDER)
    return system


@cache
def cell_polygon(x0, x1, y0, y1):
    ring = ogr.Geometry(ogr.wkbLinearRing)
    for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1), (x0, y0)):
        ring.AddPoint_2D(x, y)
    polygon = ogr.Geometry(ogr.wkbPolygon)
    polygon.AddGeometry(ring)
    return polygon


def projected_grid(extent, target):
    projection = osr.CoordinateTransformation(spatial_reference(4326), target)
    west, east, south, north = extent
    longitudes = range(floor(west * 4), ceil(east * 4) + 1)
    latitudes = range(floor(south * 4), ceil(north * 4) + 1)
    xx = [projection.TransformPoint((n - 0.5) / 4, 0)[0] for n in range(longitudes.start, longitudes.stop + 1)]
    yy = [projection.TransformPoint(0, (n - 0.5) / 4)[1] for n in range(latitudes.start, latitudes.stop + 1)]
    return longitudes, latitudes, xx, yy


def positive_overlaps(geometry, grid):
    longitudes, latitudes, xx, yy = grid
    x0, x1, y0, y1 = geometry.GetEnvelope()
    for i in range(bisect_right(xx, x0) - 1, bisect_left(xx, x1)):
        for j in range(bisect_right(yy, y0) - 1, bisect_left(yy, y1)):
            intersection = geometry.Intersection(cell_polygon(xx[i], xx[i + 1], yy[j], yy[j + 1]))
            if intersection.GetDimension() == 2:
                area = intersection.GetArea()
                if area > 0:
                    yield latitudes[j] / 4, longitudes[i] / 4, area


def load_pieces(path, assignments):
    dataset = ogr.Open(f"/vsizip/{path.resolve()}")
    layer = dataset.GetLayer(0)
    if layer.GetSpatialRef().GetAuthorityCode(None) != "4612":
        raise ValueError(f"{path.name}: expected JGD2000")
    target = spatial_reference(6933)
    project = osr.CoordinateTransformation(spatial_reference(4612), target)
    grid = projected_grid(layer.GetExtent(), target)
    groups = defaultdict(list)
    for feature in layer:
        boundary = feature.GetField("KEY_CODE")
        geometry = feature.GetGeometryRef()
        if not geometry.IsValid():
            raise ValueError(f"{boundary}: invalid source polygon")
        if owner := assignments[boundary]:
            piece = geometry.Clone()
            piece.Transform(project)
            groups[owner].append(piece)
    if groups.keys() != set(assignments.values()) - {""}:
        raise ValueError(f"{path.name}: missing population owner geometry")
    return groups, grid


def dissolve(pieces):
    if len(pieces) == 1:
        return pieces[0]
    grouped = ogr.Geometry(ogr.wkbMultiPolygon)
    for piece in pieces:
        grouped.AddGeometry(piece)
    return grouped.UnionCascaded()


def allocate_prefecture(code, paths, ownership_writer, ledger_writer, grid_writer):
    table = census.read_table(paths[code, "population"])
    boundary = paths[code, "boundary"]
    features, gis_residents, tabulated_area = census.read_boundaries(boundary, code)
    census.check_combined_groups(table, features)
    census.check_population_ownership(code, table, features, gis_residents, tabulated_area)
    assignments = {}
    for key in features:
        row = table.get(key)
        if row is None or row[11] == "-":
            assignments[key] = ""
        elif row[11] == "X":
            assignments[key] = row[1] + row[5]
        else:
            assignments[key] = key
    ownership_writer.writerows(sorted(assignments.items()))
    groups, grid = load_pieces(boundary, assignments)
    cells, municipal = defaultdict(list), defaultdict(list)
    for owner, pieces in sorted(groups.items()):
        land = dissolve(pieces)
        if not land.IsValid():
            raise ValueError(f"{owner}: invalid dissolved polygon")
        area, residents = land.GetArea(), int(table[owner][11])
        if area == 0 and residents == 0:
            ledger_writer.writerow((owner, "", "", 0, 0, 0))
            municipal[owner[:5]].append(0)
            continue
        if area <= 0:
            raise ValueError(f"{owner}: positive resident total without positive area")
        overlaps = list(positive_overlaps(land, grid))
        if abs(fsum(item[2] for item in overlaps) - area) > 0.01:
            raise ValueError(f"{owner}: owner area did not close")
        allocated = []
        for lat, lon, overlap in overlaps:
            population = residents * overlap / area
            allocated.append(population)
            if population > 0:
                cells[lat, lon].append(population)
            ledger_writer.writerow((owner, f"{lat:.2f}", f"{lon:.2f}", f"{area:.17g}", f"{overlap:.17g}",
                                    f"{population:.17g}"))
        municipal[owner[:5]].append(fsum(allocated))

    residents = census.PREFECTURES[code][1]
    counts = {key: fsum(groups) for key, groups in cells.items()}
    if abs(fsum(counts.values()) - residents) > 1e-5:
        raise ValueError(f"{code}: prefecture population did not close")
    for key, counts_by_owner in municipal.items():
        if abs(fsum(counts_by_owner) - int(table[key][11])) > 1e-5:
            raise ValueError(f"{key}: municipality or ward population did not close")
    for (lat, lon), population in sorted(counts.items()):
        grid_writer.writerow((code, f"{lat:.2f}", f"{lon:.2f}", "Asia/Tokyo", f"{population:.17g}",
                              f"{population / residents:.17g}"))


def write_reference(paths, directory):
    with ((directory / "ownership.csv").open("w", encoding="utf-8", newline="") as ownership,
          (directory / "owner_cells.csv").open("w", encoding="utf-8", newline="") as ledger,
          (directory / "positive_cells.csv").open("w", encoding="utf-8", newline="") as cells):
        owner_writer, ledger_writer, cell_writer = (csv.writer(stream, lineterminator="\n")
                                                    for stream in (ownership, ledger, cells))
        owner_writer.writerow(("boundary_key", "owner_key"))
        ledger_writer.writerow(("owner_key", "latitude", "longitude", "owner_area_m2", "overlap_area_m2",
                                "allocated_residents"))
        cell_writer.writerow(("prefecture_code", "latitude", "longitude", "clock", "allocated_residents",
                              "population_share"))
        for code in census.PREFECTURES:
            allocate_prefecture(code, paths, owner_writer, ledger_writer, cell_writer)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="directory with the four pinned e-Stat files")
    parser.add_argument("output", type=Path, help="new output directory")
    args = parser.parse_args()
    if args.output.exists() or args.output.is_symlink():
        raise ValueError(f"{args.output}: use a new output directory")
    paths = census.check_sources(args.source)
    gdal.UseExceptions()
    ogr.UseExceptions()
    osr.UseExceptions()
    args.output.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(dir=args.output.parent) as temporary:
        staged = Path(temporary) / "reference"
        staged.mkdir()
        write_reference(paths, staged)
        staged.rename(args.output)


if __name__ == "__main__":
    main()
