#!/usr/bin/env python3
"""Allocate gridded residents to ERA5 cells and civil clocks for Japan and the US."""

import argparse
from collections import Counter
import csv
from datetime import datetime, timezone
from hashlib import file_digest
from importlib.metadata import version
from importlib.resources import files
import json
from math import fsum
from pathlib import Path
import platform
import shlex
import subprocess
import sys
from tempfile import TemporaryDirectory
from zipfile import ZipFile

import numpy as np
import rasterio
from rasterio.features import rasterize
from rasterio.windows import bounds
from shapely import get_parts, points
from shapely.geometry import box, shape
from shapely.strtree import STRtree

from demographic_sources import STATE_NAMES
from japan_population import PREFECTURES


JAPAN_IDS = {f"JP-{code}" for code in PREFECTURES}
STATE_IDS = {name: f"US-{code:02d}" for code, name in STATE_NAMES.items()}
TOKYO = "Asia/Tokyo"
GEOBOUNDARIES_URL = "https://media.githubusercontent.com/media/wmgeolab/geoBoundaries/v6.0.0/releaseData/gbOpen"
SOURCE_URLS = {
    "ghs-pop-2015.tif": "https://jrc-ghsl.s3.eu-central-1.amazonaws.com/ghs-pop/r2023a/4326/30asec/2015/"
    "GHS_POP_E2015_GLOBE_R2023A_4326_30ss_V1_0.tif",
    "jpn-adm1.geojson": f"{GEOBOUNDARIES_URL}/JPN/ADM1/geoBoundaries-JPN-ADM1.geojson",
    "usa-adm1.geojson": f"{GEOBOUNDARIES_URL}/USA/ADM1/geoBoundaries-USA-ADM1.geojson",
    "timezones-1970.geojson.zip": "https://github.com/evansiroky/timezone-boundary-builder/"
    "releases/download/2025b/timezones-1970.geojson.zip",
}
# Reconcile small differences in shorelines using the nearest US clock polygon.
# Keep any still-unmatched resident mass visible in the output.
CLOCK_SEARCH_DEGREES = 0.05
WEIGHTS = "weather_weights.csv"
COVERAGE = "weather_weights_coverage.csv"
WEIGHT_FIELDS = ("weather_id", "latitude", "longitude", "time_zone", "resident_count", "population_share")
COVERAGE_FIELDS = (
    "weather_id", "era5_cells", "civil_clocks", "positive_population_pixels", "resident_count",
    "edge_allocated_residents", "nearest_clock_residents", "unassigned_clock_residents",
)


class Polygons:
    """Index polygon parts separately so multipart areas do not span empty tiles."""

    def __init__(self, keyed_shapes):
        self.keys = ["", *sorted(keyed_shapes)]
        self.code = {key: code for code, key in enumerate(self.keys)}
        self.labels, geometries = [], []
        for key in self.keys[1:]:
            for polygon in get_parts(keyed_shapes[key]):
                if polygon.geom_type != "Polygon" or polygon.is_empty or not polygon.is_valid:
                    raise ValueError(f"{key}: expected valid, nonempty polygon parts")
                west, south, east, north = polygon.bounds
                if west < -180 or east > 180 or east - west > 180 or south < -90 or north > 90:
                    raise ValueError(f"{key}: expected antimeridian-split WGS84 geometry")
                self.labels.append(self.code[key])
                geometries.append(polygon)
        self.labels = np.asarray(self.labels, dtype=np.int32)
        self.tree = STRtree(geometries)

    def overlaps(self, tile_bounds):
        return sorted(self.tree.query(box(*tile_bounds)), key=lambda i: (self.labels[i], i), reverse=True)

    def raster(self, indices, dimensions, transform, *, all_touched=False):
        if not indices:
            return np.zeros(dimensions, dtype=np.int32)
        geometries = ((self.tree.geometries[i], self.labels[i]) for i in indices)
        return rasterize(
            geometries, out_shape=dimensions, transform=transform, all_touched=all_touched, dtype="int32"
        )

    def nearest(self, lon, lat):
        indices, distances = self.tree.query_nearest(
            points(lon, lat), max_distance=CLOCK_SEARCH_DEGREES, return_distance=True
        )
        result = np.zeros(len(lon), dtype=np.int32)
        for pixel, polygon, distance in zip(*indices, distances, strict=True):
            label = self.labels[polygon]
            if distance < CLOCK_SEARCH_DEGREES:
                if result[pixel] == 0:
                    result[pixel] = label
                elif result[pixel] != label:
                    # A tie across different clocks cannot be resolved by distance.
                    result[pixel] = -1
        return np.maximum(result, 0)


def load_admin(japan_path, usa_path):
    def load(path, key_for, expected):
        features = json.loads(path.read_bytes())["features"]
        geometries = {}
        for feature in features:
            key = key_for(feature["properties"])
            if key is None:
                continue
            if key in geometries:
                raise ValueError(f"{path.name}: duplicate boundary for {key}")
            geometries[key] = shape(feature["geometry"])
        if geometries.keys() != expected:
            raise ValueError(f"{path.name}: boundaries differ from expected IDs: {geometries.keys() ^ expected}")
        return geometries

    japan = load(japan_path, lambda properties: properties["shapeISO"], JAPAN_IDS)
    usa = load(usa_path, lambda properties: STATE_IDS.get(properties["shapeName"]), set(STATE_IDS.values()))
    return Polygons(japan | usa)


def load_clocks(path):
    table = files("tzdata.zoneinfo").joinpath("zone1970.tab").read_text(encoding="utf-8")
    us_zones = set()
    for line in table.splitlines():
        if line and not line.startswith("#"):
            countries, _, zone, *_ = line.split("\t")
            if "US" in countries.split(","):
                us_zones.add(zone)

    with ZipFile(path) as archive, archive.open("combined-1970.json") as stream:
        features = json.load(stream)["features"]
    geometries = {}
    for feature in features:
        zone = feature["properties"]["tzid"]
        if zone in us_zones:
            if zone in geometries:
                raise ValueError(f"{path.name}: duplicate boundary for {zone}")
            geometries[zone] = shape(feature["geometry"])
    if geometries.keys() != us_zones:
        raise ValueError(f"{path.name}: missing US clock boundaries: {us_zones - geometries.keys()}")
    return Polygons(geometries)


def era5_quarter_degrees(longitude, latitude):
    """Round to quarter-degree centres, resolving midpoint ties north/east."""
    lat_index = np.floor(latitude * 4 + 0.5).astype(np.int32)
    lon_index = np.floor(longitude * 4 + 0.5).astype(np.int32)
    return lat_index, (lon_index + 720) % 1440 - 720


def build_weights(population, admin, clocks):
    transform = population.transform
    if population.crs != rasterio.crs.CRS.from_epsg(4326) or not (
        transform.b == transform.d == 0 and transform.a > 0 and transform.e < 0
    ):
        raise ValueError("Population must be a north-up WGS84 raster")
    weights, pixel_counts, edge, nearest = Counter(), Counter(), Counter(), Counter()
    clock_names = [*clocks.keys, TOKYO]
    japan_clock = len(clocks.keys)
    us_codes = [admin.code[name] for name in admin.keys if name.startswith("US-")]

    for _, window in population.block_windows(1):
        tile_bounds = bounds(window, transform)
        administrative_parts = admin.overlaps(tile_bounds)
        if not administrative_parts:
            continue
        native = population.read(1, window=window, masked=True)
        # GHS-POP uses -200 for NoData, including in files without a mask.
        values = np.ma.masked_equal(native, -200).filled(0)
        if np.any(~np.isfinite(values)) or np.any(values < 0):
            raise ValueError(f"Population count contains an invalid value in {window}")
        if not np.any(values > 0):
            continue
        local_transform = population.window_transform(window)
        labels = admin.raster(administrative_parts, values.shape, local_transform)
        touches = admin.raster(administrative_parts, values.shape, local_transform, all_touched=True)
        edge_pixels = (labels == 0) & (touches > 0)
        labels[edge_pixels] = touches[edge_pixels]

        rows, cols = np.nonzero((labels > 0) & (values > 0))
        lon, lat = local_transform * (cols + 0.5, rows + 0.5)
        # Global rasters can have padding beyond the canonical antimeridian.
        keep = (lon >= -180) & (lon < 180)
        rows, cols, lon, lat = rows[keep], cols[keep], lon[keep], lat[keep]
        if not len(rows):
            continue
        owners = labels[rows, cols]
        residents = values[rows, cols]
        us = np.isin(owners, us_codes)
        clock = np.full(len(owners), japan_clock, dtype=np.int32)
        if np.any(us):
            clock_parts = clocks.overlaps(tile_bounds)
            clock[us] = clocks.raster(clock_parts, values.shape, local_transform)[rows[us], cols[us]]
        unmatched = clock == 0
        clock[unmatched] = clocks.nearest(lon[unmatched], lat[unmatched])
        lat_index, lon_index = era5_quarter_degrees(lon, lat)

        keys = np.column_stack((owners, lat_index, lon_index, clock))
        unique, inverse = np.unique(keys, axis=0, return_inverse=True)
        totals = np.bincount(inverse, weights=residents)
        weights.update({
            (admin.keys[owner], la / 4, lo / 4, clock_names[zone]): total
            for (owner, la, lo, zone), total in zip(unique, totals, strict=True)
        })
        pixel_counts.update(dict(enumerate(np.bincount(owners))))
        edge.update(dict(enumerate(np.bincount(owners, weights=residents * edge_pixels[rows, cols]))))
        nearest.update(dict(enumerate(np.bincount(owners, weights=residents * (unmatched & (clock != 0))))))

    return weights, pixel_counts, edge, nearest


def write_outputs(directory, weights, admin, pixel_counts, edge, nearest):
    grouped = {key: [] for key in admin.keys[1:]}
    for (key, lat, lon, zone), count in sorted(weights.items()):
        grouped[key].append((lat, lon, zone, count))

    with (
        (directory / WEIGHTS).open("w", encoding="utf-8", newline="") as weights_file,
        (directory / COVERAGE).open("w", encoding="utf-8", newline="") as coverage_file,
    ):
        writer = csv.writer(weights_file, lineterminator="\n")
        coverage_writer = csv.writer(coverage_file, lineterminator="\n")
        writer.writerow(WEIGHT_FIELDS)
        coverage_writer.writerow(COVERAGE_FIELDS)
        for key, contributions in grouped.items():
            total = fsum(count for _, _, _, count in contributions)
            if total <= 0:
                raise ValueError(f"{key}: no populated raster pixels in the administrative area")
            cells = {(lat, lon) for lat, lon, _, _ in contributions}
            zones = {zone for _, _, zone, _ in contributions if zone}
            missing = fsum(count for _, _, zone, count in contributions if not zone)
            code = admin.code[key]
            for lat, lon, zone, count in contributions:
                writer.writerow((key, f"{lat:.2f}", f"{lon:.2f}", zone, count, count / total))
            coverage_writer.writerow(
                (key, len(cells), len(zones), pixel_counts[code], total, edge[code], nearest[code], missing)
            )


def digest(path):
    with path.open("rb") as stream:
        return file_digest(stream, "sha256").hexdigest()


def write_run_record(directory, input_dir, started):
    repo = Path(__file__).resolve().parents[1]
    revision = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=repo, text=True).strip()
    dirty = bool(subprocess.check_output(["git", "status", "--porcelain"], cwd=repo))
    record = [
        'data_kind = "empirical"',
        f"code_revision = {json.dumps(revision)}",
        f"code_modified = {str(dirty).lower()}",
        f"started_utc = {json.dumps(started.isoformat())}",
        f"ended_utc = {json.dumps(datetime.now(timezone.utc).isoformat())}",
        f"preparation_command = {json.dumps(shlex.join([sys.executable, *sys.argv]))}",
        f"python_version = {json.dumps(platform.python_version())}",
        f"clock_search_degrees = {CLOCK_SEARCH_DEGREES}",
        f"gdal_version = {json.dumps(rasterio.__gdal_version__)}",
        "\n[dependencies]",
    ]
    for name in ("affine", "numpy", "rasterio", "shapely", "tzdata"):
        record.append(f'{name} = {json.dumps(version(name))}')
    record.append("\n[files]")
    record.extend(f'{json.dumps(name)} = "{digest(directory / name)}"' for name in (WEIGHTS, COVERAGE))
    for name, url in SOURCE_URLS.items():
        record.extend(("\n[[sources]]", f'file = "{name}"', f'url = "{url}"',
                       f'sha256 = "{digest(input_dir / name)}"'))
    (directory / "run.toml").write_text("\n".join(record) + "\n", encoding="utf-8")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", type=Path, help="source directory with the gridded population and boundaries")
    parser.add_argument("output", type=Path, help="new output directory for resident weights and run record")
    args = parser.parse_args()
    started = datetime.now(timezone.utc)
    if args.output.exists() or args.output.is_symlink():
        parser.error("use a new output directory")
    admin = load_admin(args.input / "jpn-adm1.geojson", args.input / "usa-adm1.geojson")
    clocks = load_clocks(args.input / "timezones-1970.geojson.zip")
    args.output.parent.mkdir(parents=True, exist_ok=True)
    with rasterio.open(args.input / "ghs-pop-2015.tif") as population:
        weights, pixel_counts, edge, nearest = build_weights(population, admin, clocks)
    with TemporaryDirectory(dir=args.output.parent) as temporary:
        staged = Path(temporary)
        write_outputs(staged, weights, admin, pixel_counts, edge, nearest)
        write_run_record(staged, args.input, started)
        staged.rename(args.output)


if __name__ == "__main__":
    main()
