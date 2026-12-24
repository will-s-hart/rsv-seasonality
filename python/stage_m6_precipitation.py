#!/usr/bin/env python3
"""Stage ERA5 total precipitation for D13 on the native pilot days through 2017."""

import argparse
from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor
import csv
from datetime import date, datetime, time, timedelta, timezone
from hashlib import sha256
from importlib.metadata import version
import json
from pathlib import Path
import platform
import subprocess
from tempfile import TemporaryDirectory
import tomllib
from zoneinfo import ZoneInfo

from check_pilot_weather_join import DAY, NATIVE_START
from stage_first_panel_weather import ARCHIVE, EXPECTED, GROUP, PILOTS, aggregate, field_window, read_weights, require, sha_file


LAST_DATE = date(2017, 12, 31)
HOUR = timedelta(hours=1)
ORIGIN = datetime(1940, 1, 1, tzinfo=timezone.utc)
CSV_NAME = "weather_precipitation_daily.csv"


def local_calendar(first, last, clock):
    days = [first + offset * DAY for offset in range((last - first).days + 1)]
    zone = ZoneInfo(clock)
    edges = [datetime.combine(day, time.min, zone).astimezone(timezone.utc)
             for day in [*days, last + DAY]]
    return days, edges


def daily_mm(hourly_metres, offsets, np):
    """Offsets divide hourly totals labeled by UTC endings in (first, last]."""
    require(offsets[0] >= 0 and offsets[-1] <= len(hourly_metres)
            and np.all(np.isin(np.diff(offsets), [23, 24, 25])),
            "Incomplete precipitation day")
    require(np.isfinite(hourly_metres).all() and np.all(hourly_metres >= 0),
            "Nonfinite or negative hourly total precipitation")
    hours = hourly_metres[offsets[0]:offsets[-1]]
    return 1000 * np.add.reduceat(hours, offsets[:-1] - offsets[0], axis=0, dtype=np.float64)


def read_tile(group, cells, sizes, weights, calendars, time_axis, time_chunk, np, storage_error):
    indices, points = zip(*cells, strict=True)
    starts = [index // size * size for index, size in zip(indices[0], sizes, strict=True)]
    window = tuple(slice(start, start + size) for start, size in zip(starts, sizes, strict=True))
    local_indices = tuple(np.asarray([index[i] - start for index in indices])
                          for i, start in enumerate(starts))
    columns = {key: [i for i, point in enumerate(points) if point in weights[key]] for key in weights}
    columns = {key: cols for key, cols in columns.items() if cols}
    first = min(calendars[key][1][0] for key in columns)
    last = max(calendars[key][1][-1] for key in columns)
    # The source row at the first midnight ends the previous day. Include the
    # row at the final midnight so the last day has all of its hourly totals.
    expected_hours = np.arange((first - ORIGIN) // HOUR + 1, (last - ORIGIN) // HOUR + 1)
    start = int(np.searchsorted(time_axis, expected_hours[0]))
    stop = start + len(expected_hours)
    require(np.array_equal(time_axis[start:stop], expected_hours), "Incomplete ERA5 UTC axis")
    hourly = np.empty((len(expected_hours), len(points)), dtype=np.float32)
    for edge in range(start // time_chunk * time_chunk, stop, time_chunk):
        begin, end = max(start, edge), min(stop, edge + time_chunk)
        hourly[begin - start:end - start] = field_window(
            group, "tp", slice(begin, end), window, local_indices, np, storage_error
        )

    daily_by_clock = {}
    for key, cols in columns.items():
        offsets = np.array([(edge - first) // HOUR for edge in calendars[key][1]])
        totals = daily_mm(hourly[:, cols], offsets, np)
        daily_by_clock[key] = {points[col]: totals[:, i] for i, col in enumerate(cols)}
    digest = sha256(np.asarray(hourly, dtype="<f4", order="C").tobytes()).hexdigest()
    return daily_by_clock, digest, hourly.size


def extract(group, weights, calendars, np, storage_error):
    tp = group["tp"]
    attrs = tp.attrs
    require(tp.metadata.dimension_names == ("valid_time", "latitude", "longitude")
            and tp.dtype == np.float32 and attrs.get("long_name") == "Total precipitation"
            and attrs.get("units") == "m" and attrs.get("GRIB_stepType") == "accum"
            and attrs.get("accumulation_comment", "").startswith(
                "accumulations are over 1 hour ending at " + chr(96) + "valid_time" + chr(96) + "."),
            "Unexpected ERA5 total precipitation metadata")
    valid_time = group["valid_time"]
    require(valid_time.attrs.get("units") == "hours since 1940-01-01 00:00:00"
            and valid_time.attrs.get("calendar") == "proleptic_gregorian"
            and valid_time.dtype.kind == "i", "Unexpected ERA5 UTC axis metadata")
    time_axis = valid_time[:]
    require(np.all(np.diff(time_axis) > 0), "ERA5 UTC hours are duplicated or unordered")
    latitude = {value: i for i, value in enumerate(group["latitude"][:])}
    longitude = {value: i for i, value in enumerate(group["longitude"][:])}
    require((len(latitude), len(longitude)) == tp.shape[1:], "Duplicate ERA5 grid coordinates")
    time_chunk, *sizes = tp.chunks
    tiles = defaultdict(list)
    for lat, lon in sorted(set().union(*weights.values())):
        index = latitude[lat], longitude[lon % 360]
        tile = tuple(i // size for i, size in zip(index, sizes, strict=True))
        tiles[tile].append((index, (lat, lon)))

    grid_days = {key: {} for key in weights}
    hashes = {}
    cell_hours = 0
    tile_ids = sorted(tiles)
    with ThreadPoolExecutor(max_workers=4) as pool:
        pending = [pool.submit(read_tile, group, tiles[tile], sizes, weights, calendars,
                               time_axis, time_chunk, np, storage_error) for tile in tile_ids]
        for tile, job in zip(tile_ids, pending, strict=True):
            daily, digest, count = job.result()
            for key, cells in daily.items():
                grid_days[key].update(cells)
            hashes[",".join(map(str, tile))] = digest
            cell_hours += count
    return grid_days, hashes, cell_hours, attrs["accumulation_comment"]


def write_record(path, settings, sections):
    with path.open("w", encoding="utf-8") as stream:
        for key, value in settings.items():
            print(f"{key} = {json.dumps(value)}", file=stream)
        for name, entries in sections.items():
            print(f"\n[{name}]", file=stream)
            for key, value in entries.items():
                print(f"{json.dumps(key)} = {json.dumps(value)}", file=stream)


def stage(output, start_time, icechunk, np, zarr):
    require(not output.exists() and not output.is_symlink(), "Choose a new output directory")
    with (PILOTS.parent / "analysis-inputs.toml").open("rb") as stream:
        snapshot = tomllib.load(stream)["unresolved"]["climate"]["snapshot"]
    weights, weight_pins = read_weights()
    calendars = {key: local_calendar(NATIVE_START[key[0]], LAST_DATE, key[1]) for key in weights}
    repository = PILOTS.parents[1]
    commit = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=repository, text=True).strip()
    dirty = bool(subprocess.check_output(["git", "status", "--porcelain"], cwd=repository))
    storage = icechunk.s3_storage(bucket="earthmover-icechunk-era5", prefix="icechunkV2",
                                  region="us-east-1", anonymous=True)
    session = icechunk.Repository.open(storage).readonly_session(snapshot_id=snapshot)
    group = zarr.open_group(store=session.store, path=GROUP, mode="r")
    grid_days, hashes, count, accumulation = extract(group, weights, calendars, np, icechunk.StorageError)
    _, regional = aggregate(grid_days, weights, np)
    require(all(np.isfinite(values).all() for values in regional.values()), "Nonfinite regional totals")

    output.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(dir=output.parent) as temporary:
        staged = Path(temporary) / "precipitation"
        staged.mkdir()
        csv_path = staged / CSV_NAME
        with csv_path.open("w", encoding="utf-8", newline="") as stream:
            writer = csv.writer(stream, lineterminator="\n")
            writer.writerow(("location_id", "date", "precipitation_mm"))
            for location, values in regional.items():
                key = next(key for key in calendars if key[0] == location)
                writer.writerows((location, day, f"{value:.9f}")
                                 for day, value in zip(calendars[key][0], values, strict=True))
        settings = {
            "kind": "empirical",
            "commit": commit,
            "dirty": dirty,
            "started_utc": start_time.isoformat(),
            "finished_utc": datetime.now(timezone.utc).isoformat(),
            "python": platform.python_version(),
            "archive": ARCHIVE,
            "snapshot": snapshot,
            "group": GROUP,
            "field": "tp",
            "native_units": "m",
            "output_units": "mm water equivalent",
            "accumulation": accumulation,
            "selected_cell_hours": count,
            "output_rows": sum(map(len, regional.values())),
            "output_sha256": sha_file(csv_path),
        }
        sections = {
            "packages": {name: version(name) for name in ("icechunk", "numpy", "zarr", "numcodecs", "pcodec")},
            "weights_sha256": weight_pins,
            "tile_raw_float32_sha256": hashes,
        }
        for key, (days, edges) in calendars.items():
            sections[f'clocks.{json.dumps(" ".join(key))}'] = {
                "first_date": days[0].isoformat(),
                "last_date": days[-1].isoformat(),
                "utc_first_inclusive": (edges[0] + HOUR).isoformat(),
                "utc_last_inclusive": edges[-1].isoformat(),
                "utc_hours": (edges[-1] - edges[0]) // HOUR,
                "local_days": len(days),
                "days_23_hours": sum(right - left == 23 * HOUR for left, right in zip(edges, edges[1:])),
                "days_25_hours": sum(right - left == 25 * HOUR for left, right in zip(edges, edges[1:])),
                "cells": EXPECTED[key][0],
                "residents": EXPECTED[key][1],
            }
        write_record(staged / "run.toml", settings, sections)
        staged.rename(output)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, help="new directory for the daily series and its run record")
    args = parser.parse_args()

    import icechunk
    import numpy as np
    import zarr

    try:
        stage(args.output, datetime.now(timezone.utc), icechunk, np, zarr)
    except (OSError, KeyError, ValueError, icechunk.StorageError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")


if __name__ == "__main__":
    main()
