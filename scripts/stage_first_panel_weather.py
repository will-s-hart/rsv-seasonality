#!/usr/bin/env python3
"""Stage pinned ERA5 daily weather on the four pilot locations and lag dates."""

import argparse
from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor
import csv
from datetime import datetime, time, timedelta, timezone
import gzip
from hashlib import file_digest, sha256
from importlib.metadata import version
from io import TextIOWrapper
import json
from math import fsum, isclose, isfinite
from pathlib import Path
from tempfile import TemporaryDirectory
from time import sleep
from zoneinfo import ZoneInfo

from check_pilot_weather_join import DAY, LAG_DAYS, NATIVE_START, SOURCE_WEEKS, verify_weather_join


PILOTS = Path(__file__).resolve().parents[1] / "data" / "pilots"
US_WEIGHTS = PILOTS / "us-era5-cells" / "retained-cells.csv"
JAPAN_WEIGHTS = PILOTS / "japan-era5-reference-cells" / "positive_cells.csv"
EXPECTED = {
    ("JP-01", "Asia/Tokyo"): (202, 5_506_419),
    ("JP-47", "Asia/Tokyo"): (33, 1_392_818),
    ("hhs1", "America/New_York"): (356, 14_444_865),
    ("hhs5", "America/Chicago"): (1082, 25_081_979),
    ("hhs5", "America/New_York"): (684, 26_643_510),
}
GROUP = "single/temporal"
DAYS = 7 * SOURCE_WEEKS + LAG_DAYS
DAILY_COLUMNS = ("date", "temperature_c", "specific_humidity_g_kg")


def sha_file(path):
    with path.open("rb") as stream:
        return file_digest(stream, "sha256").hexdigest()


def require(condition, message):
    if not condition:
        raise ValueError(message)


def read_weights():
    """Check the committed cell tables and reconcile each location and clock."""
    weights, digests = defaultdict(dict), {}
    for path in (JAPAN_WEIGHTS, US_WEIGHTS):
        pinned, filename = path.with_name("SHA256SUMS").read_text(encoding="ascii").split()
        actual = sha_file(path)
        require(pinned == actual and filename == path.name, f"{path.name}: incorrect weight pin")
        digests[path.name] = actual
        with path.open(encoding="utf-8", newline="") as stream:
            for row in csv.DictReader(stream, strict=True):
                if path == JAPAN_WEIGHTS:
                    key = "JP-" + row["prefecture_code"], row["clock"]
                else:
                    key = "hhs" + row["hhs_region"], row["time_zone"]
                lat, lon = float(row["latitude"]), float(row["longitude"])
                residents = float(row["allocated_residents"])
                cell = lat, lon
                require(-90 <= lat <= 90 and -180 <= lon < 180 and lat * 4 % 1 == lon * 4 % 1 == 0
                        and isfinite(residents) and residents > 0 and cell not in weights[key],
                        f"{path.name}: invalid or duplicate cell {cell} in {key}")
                weights[key][cell] = residents
    require(weights.keys() == EXPECTED.keys(), "Unexpected locations or clock strata")
    for key, (cells, residents) in EXPECTED.items():
        values = weights[key]
        require(len(values) == cells and isclose(fsum(values.values()), residents, rel_tol=0, abs_tol=5e-7),
                f"{key}: cell count or resident control mismatch")
    return weights, digests


def dates_and_edges(location, clock):
    first_day = NATIVE_START[location] - LAG_DAYS * DAY
    days = [first_day + offset * DAY for offset in range(DAYS + 1)]
    zone = ZoneInfo(clock)
    edges = [datetime.combine(day, time.min, zone).astimezone(timezone.utc) for day in days]
    hourly_counts = [
        (stop - start) // timedelta(hours=1)
        for start, stop in zip(edges[:-1], edges[1:], strict=True)
    ]
    expected = {24: DAYS} if clock == "Asia/Tokyo" else {23: 7, 24: DAYS - 14, 25: 7}
    require({n: hourly_counts.count(n) for n in set(hourly_counts)} == expected,
            f"{location} {clock}: unexpected native-day coverage")
    return days[:-1], edges, hourly_counts


def field_window(group, name, index, tile, indices, np, storage_error):
    for attempt in range(3):
        try:
            values = group[name][index, *tile][:, *indices]
            break
        except storage_error:
            if attempt == 2:
                raise
            sleep(2 ** attempt)
    require(values.dtype == np.float32 and np.isfinite(values).all(),
            f"Invalid {name} cell-hours at {index}, tile {tile}")
    return values


def hourly_weather(temperature, dewpoint, pressure, np):
    temperature, dewpoint, pressure = [value.astype(np.float64) for value in (temperature, dewpoint, pressure)]
    # ECMWF saturation vapour pressure over liquid water, also below freezing.
    vapour = 611.21 * np.exp(17.502 * (dewpoint - 273.16) / (dewpoint - 32.19))
    require(np.all((vapour > 0) & (vapour < pressure)), "Inconsistent dewpoint or surface pressure")
    return temperature - 273.15, 622 * vapour / (pressure - 0.378 * vapour)


def local_daily(hourly, offsets, np):
    sizes = np.diff(offsets)
    values = hourly[offsets[0]:offsets[-1]]
    return np.add.reduceat(values, offsets[:-1] - offsets[0], axis=0) / sizes[:, None, None]


def read_tile(group, tile_id, cells, spatial_chunks, chunks, first, stop, strata, fields, np, storage_error):
    origin = [index * size for index, size in zip(tile_id, spatial_chunks, strict=True)]
    tile = tuple(slice(start, start + size) for start, size in zip(origin, spatial_chunks, strict=True))
    indices = tuple(np.array([index[dim] - origin[dim] for index, _ in cells]) for dim in range(2))
    hourly = np.empty((stop - first, len(cells), 2), dtype=np.float64)
    hashes = {name: sha256() for name in fields}
    for start, end in chunks:
        raw = [field_window(group, name, slice(start, end), tile, indices, np, storage_error) for name in fields]
        for name, values in zip(fields, raw, strict=True):
            require(values.shape == (end - start, len(cells)), f"Unexpected {name} cell-hour shape")
            hashes[name].update(np.asarray(values, dtype="<f4", order="C").tobytes())
        temperature, humidity = hourly_weather(*raw, np)
        hourly[start - first:end - first, :, 0] = temperature
        hourly[start - first:end - first, :, 1] = humidity

    tile_daily = {}
    points = [point for _, point in cells]
    for key, (weights, offsets) in strata.items():
        columns = [i for i, point in enumerate(points) if point in weights]
        if columns:
            tile_daily[key] = ([points[i] for i in columns], local_daily(hourly[:, columns], offsets, np))
    return tile_daily, {name: digest.hexdigest() for name, digest in hashes.items()}


def extract(source, group, weights, calendars, fields, np, storage_error):
    chunks = source["t2m"].encoding["chunks"]
    for name, units in fields.items():
        array = source[name]
        require(array.dims == ("valid_time", "latitude", "longitude") and array.dtype == np.float32
                and array.attrs.get("units") == units and array.encoding["chunks"] == chunks,
                f"{name}: unexpected dimensions, dtype, units or chunks")

    first_edge = min(edges[0] for _, edges, _ in calendars.values())
    last_edge = max(edges[-1] for _, edges, _ in calendars.values())
    hour = timedelta(hours=1)
    expected_utc = np.arange(
        np.datetime64(first_edge.replace(tzinfo=None), "h"),
        np.datetime64(last_edge.replace(tzinfo=None), "h"),
    )
    time_axis = source.valid_time.to_index()
    start = time_axis.get_loc(expected_utc[0])
    stop = start + len(expected_utc)
    require(np.array_equal(time_axis[start:stop].to_numpy(), expected_utc), "Incomplete ERA5 UTC axis")
    time_chunk, *spatial_chunks = chunks
    time_ranges = [
        (max(start, edge), min(stop, edge + time_chunk))
        for edge in range(start // time_chunk * time_chunk, stop, time_chunk)
    ]
    strata = {
        key: (weights[key], np.array([(edge - first_edge) // hour for edge in edges]))
        for key, (_, edges, _) in calendars.items()
    }

    latitude, longitude = source.latitude.to_index(), source.longitude.to_index()
    require(latitude.is_unique and longitude.is_unique, "Duplicate ERA5 grid coordinates")
    cells = set().union(*weights.values())
    tiles = defaultdict(list)
    for point in sorted(cells):
        lat, lon = point
        index = latitude.get_loc(lat), longitude.get_loc(lon % 360)
        tile = tuple(i // size for i, size in zip(index, spatial_chunks, strict=True))
        tiles[tile].append((index, point))

    grid_days = {key: {} for key in weights}
    tile_receipts = {}
    tile_ids = sorted(tiles)

    def load_one(tile):
        return read_tile(group, tile, tiles[tile], spatial_chunks, time_ranges,
                         start, stop, strata, fields, np, storage_error)

    with ThreadPoolExecutor(max_workers=4) as pool:
        for tile, (daily, digests) in zip(tile_ids, pool.map(load_one, tile_ids), strict=True):
            for key, (points, values) in daily.items():
                grid_days[key].update(zip(points, values.transpose(1, 0, 2), strict=True))
            tile_receipts[",".join(map(str, tile))] = {
                "distinct_cells": len(tiles[tile]), "raw_float32_sha256": digests,
            }

    receipt = {
        "first_utc_inclusive": first_edge.isoformat(), "last_utc_exclusive": last_edge.isoformat(),
        "union_utc_hours": len(expected_utc), "distinct_grid_cells": len(cells),
        "selected_cell_hours_per_field": len(expected_utc) * len(cells), "spatial_tiles": tile_receipts,
    }
    return grid_days, receipt


def aggregate(grid_days, weights, np):
    clock_daily = {}
    for key, points in grid_days.items():
        require(points.keys() == weights[key].keys(), f"{key}: missing daily cell rows")
        population = EXPECTED[key][1]
        clock_daily[key] = sum(points[point] * (weights[key][point] / population) for point in sorted(points))
    regional = {}
    for location in NATIVE_START:
        members = [key for key in clock_daily if key[0] == location]
        population = sum(EXPECTED[key][1] for key in members)
        regional[location] = np.sum([clock_daily[key] * (EXPECTED[key][1] / population) for key in members], axis=0)
    return clock_daily, regional


def daily_values(days, values):
    for day, (temperature, humidity) in zip(days, values, strict=True):
        yield day, f"{temperature:.9f}", f"{humidity:.9f}"


def write_weather(directory, weights, calendars, grid_days, receipt, weekly, np):
    clock_daily, regional = aggregate(grid_days, weights, np)
    with (directory / "weather_daily.csv").open("w", encoding="utf-8", newline="") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(("location_id", *DAILY_COLUMNS))
        for location, values in regional.items():
            key = next(key for key in calendars if key[0] == location)
            writer.writerows((location, *row) for row in daily_values(calendars[key][0], values))

    with (directory / "clock_daily.csv").open("w", encoding="utf-8", newline="") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(("location_id", "time_zone", *DAILY_COLUMNS))
        for key, values in clock_daily.items():
            writer.writerows((*key, *row) for row in daily_values(calendars[key][0], values))

    with (directory / "cell_daily.csv.gz").open("wb") as raw:
        with gzip.GzipFile(filename="", mode="wb", compresslevel=1, fileobj=raw, mtime=0) as zipped:
            with TextIOWrapper(zipped, encoding="utf-8", newline="") as stream:
                writer = csv.writer(stream, lineterminator="\n")
                writer.writerow(("location_id", "time_zone", "latitude", "longitude",
                                 "allocated_residents", *DAILY_COLUMNS))
                for key, points in grid_days.items():
                    days = calendars[key][0]
                    for point in sorted(points):
                        allocation = f"{weights[key][point]:.17g}"
                        writer.writerows((*key, *point, allocation, *row) for row in daily_values(days, points[point]))

    receipt["outputs_sha256"] = {path.name: sha_file(path) for path in sorted(directory.iterdir())}
    receipt["native_join"] = verify_weather_join(weekly, directory / "weather_daily.csv")
    (directory / "receipt.json").write_text(json.dumps(receipt, sort_keys=True, indent=2) + "\n", encoding="utf-8")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("weekly", type=Path, help="weekly.csv from the pinned four-location panel")
    parser.add_argument("--output", required=True, type=Path, help="new local output directory")
    args = parser.parse_args()

    from fetch_era5_pilot import FIELDS, SNAPSHOT, icechunk, np, xr
    import zarr

    output = args.output.parent.resolve() / args.output.name
    try:
        require(not output.exists() and not output.is_symlink(), f"{output}: choose a new output directory")
        weights, weight_pins = read_weights()
        calendars = {key: dates_and_edges(*key) for key in weights}
        storage = icechunk.s3_storage(bucket="earthmover-icechunk-era5", prefix="icechunkV2",
                                      region="us-east-1", anonymous=True)
        session = icechunk.Repository.open(storage).readonly_session(snapshot_id=SNAPSHOT)
        group = zarr.open_group(store=session.store, path=GROUP, mode="r")
        with xr.open_zarr(session.store, group=GROUP, consolidated=False, chunks=None) as source:
            grid_days, receipt = extract(source, group, weights, calendars, FIELDS, np, icechunk.StorageError)
        receipt.update({
            "snapshot": SNAPSHOT, "group": GROUP,
            "provider": "Earthmover ERA5", "source": "s3://earthmover-icechunk-era5/icechunkV2/",
            "license": "https://creativecommons.org/licenses/by/4.0/",
            "accessed_utc": datetime.now(timezone.utc).isoformat(timespec="seconds"),
            "native_field_units": FIELDS, "weight_sha256": weight_pins,
            "packages": {name: version(name) for name in ("icechunk", "numpy", "xarray", "zarr")},
            "strata": {
                " ".join(key): {
                    "native_days": len(days), "utc_hours": sum(counts), "cell_count": EXPECTED[key][0],
                    "23_hour_days": counts.count(23), "25_hour_days": counts.count(25),
                    "first_date": days[0].isoformat(), "last_date": days[-1].isoformat(),
                    "residents": EXPECTED[key][1],
                } for key, (days, _, counts) in calendars.items()
            },
        })
        output.parent.mkdir(parents=True, exist_ok=True)
        with TemporaryDirectory(dir=output.parent) as temporary:
            staged = Path(temporary) / "weather"
            staged.mkdir()
            write_weather(staged, weights, calendars, grid_days, receipt, args.weekly, np)
            staged.rename(output)
    except (OSError, KeyError, ValueError, icechunk.StorageError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")


if __name__ == "__main__":
    main()
