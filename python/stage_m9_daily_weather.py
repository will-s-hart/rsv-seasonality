#!/usr/bin/env python3
"""Stage M9 daily ERA5 weather for the 47 prefectures and 51 US members.

Install python/requirements-m9-daily-weather.txt in a Python 3.12 environment.
Run from the repository root with the output of stage_m9_weather_weights.py:

    PYTHONTZPATH='' python -B python/stage_m9_daily_weather.py \
        "$WEATHER_WEIGHTS" "$OUTPUT_DIR" --checkpoint-dir "$TILE_CACHE"

Use a weather_weights.csv file for WEATHER_WEIGHTS and a new OUTPUT_DIR.
Rerun with the same checkpoint directory to resume interrupted reads.
"""

import argparse
from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor
import csv
from datetime import date, datetime, timedelta, timezone
from hashlib import sha256
from importlib.metadata import version
import json
from math import fsum, isfinite
from pathlib import Path
import platform
from re import fullmatch
import shlex
import subprocess
import sys
from tempfile import TemporaryDirectory
from time import monotonic, sleep
import tomllib
from zipfile import BadZipFile
from zoneinfo import TZPATH

from stage_first_panel_weather import ARCHIVE, GROUP, hourly_weather, local_daily, require, sha_file
from stage_m6_precipitation import HOUR, ORIGIN, daily_mm, local_calendar, write_record


WEIGHTS_HEADER = ("weather_id", "latitude", "longitude", "time_zone",
                  "resident_count", "population_share")
HEADER = ("weather_id", "date", "temperature_c", "specific_humidity_g_kg", "precipitation_mm")
FIRST_DATES = {"JP": date(2012, 12, 31), "US": date(2012, 12, 30)}
LAST_DATE = date(2017, 12, 31)
NATIVE_UNITS = {"t2m": "K", "d2m": "K", "sp": "Pa", "tp": "m"}
PACKAGES = ("icechunk", "numcodecs", "numpy", "pcodec", "tzdata", "zarr")
VALID_HOUR_COUNTS = (23, 24, 25)


def read_weights(path):
    weights = defaultdict(dict)
    with path.open(encoding="utf-8", newline="") as stream:
        reader = csv.DictReader(stream, strict=True)
        require(tuple(reader.fieldnames or ()) == WEIGHTS_HEADER, "Unexpected weather weights columns")
        for row in reader:
            location, clock = row["weather_id"], row["time_zone"]
            lat, lon = float(row["latitude"]), float(row["longitude"])
            residents = float(row["resident_count"])
            cell = lat, lon, clock
            require(fullmatch(r"(JP|US)-[0-9]{2}", location) and
                    (location.startswith("US-") or clock == "Asia/Tokyo") and
                    -90 <= lat <= 90 and -180 <= lon < 180 and
                    lat * 4 % 1 == lon * 4 % 1 == 0 and
                    isfinite(residents) and residents > 0 and cell not in weights[location],
                    f"Invalid or duplicate weight in {location}: {cell}")
            weights[location][cell] = residents
    japan = {f"JP-{i:02d}" for i in range(1, 48)}
    us = {f"US-{i:02d}" for i in range(1, 57)} - {"US-03", "US-07", "US-14", "US-43", "US-52"}
    require(weights.keys() == japan | us, "Expected all 47 prefectures and 51 US states or districts")
    return weights


def utc_calendars(weights, np):
    calendars = {}
    for location, cells in weights.items():
        country = location[:2]
        for clock in {clock for _, _, clock in cells} - {""}:
            if (country, clock) not in calendars:
                _, edges = local_calendar(FIRST_DATES[country], LAST_DATE, clock)
                require(all((edge - ORIGIN) % HOUR == timedelta(0) for edge in edges),
                        f"{clock}: local midnight is not on an ERA5 hour")
                hours = np.array([(edge - ORIGIN) // HOUR for edge in edges])
                require(np.isin(np.diff(hours), VALID_HOUR_COUNTS).all(),
                        f"{clock}: invalid local day length")
                calendars[country, clock] = hours
    first = min(hours[0] for hours in calendars.values())
    last = max(hours[-1] for hours in calendars.values())
    return first, last, {key: hours - first for key, hours in calendars.items()}


def archive_arrays(group, first, last, np):
    arrays = {name: group[name] for name in NATIVE_UNITS}
    chunks = arrays["t2m"].chunks
    for name, array in arrays.items():
        require(array.metadata.dimension_names == ("valid_time", "latitude", "longitude")
                and array.dtype == np.float32 and array.attrs.get("units") == NATIVE_UNITS[name]
                and array.chunks == chunks and array.shape == arrays["t2m"].shape
                and np.isnan(array.fill_value), f"{name}: unexpected ERA5 metadata")
    rain_attrs = arrays["tp"].attrs
    require(rain_attrs.get("GRIB_stepType") == "accum" and
            rain_attrs.get("accumulation_comment", "").startswith(
                "accumulations are over 1 hour ending at `valid_time`."),
            "Unexpected ERA5 precipitation accumulation")
    time = group["valid_time"]
    require(time.attrs.get("units") == "hours since 1940-01-01 00:00:00"
            and time.attrs.get("calendar") == "proleptic_gregorian" and time.dtype.kind == "i",
            "Unexpected ERA5 UTC axis metadata")
    utc = time[:]
    require(np.all(np.diff(utc) > 0), "Duplicated or unordered ERA5 hour")
    start = int(np.searchsorted(utc, first))
    stop = start + last - first + 1
    require(np.array_equal(utc[start:stop], np.arange(first, last + 1)), "Incomplete ERA5 UTC axis")
    time_chunk, *sizes = chunks
    ranges = [(max(start, edge), min(stop, edge + time_chunk))
              for edge in range(start // time_chunk * time_chunk, stop, time_chunk)]
    return arrays, sizes, ranges


def plan_tiles(weights, latitudes, longitudes, sizes):
    latitude = {value: i for i, value in enumerate(latitudes)}
    longitude = {value: i for i, value in enumerate(longitudes)}
    require(len(latitude) == len(latitudes) and len(longitude) == len(longitudes),
            "Duplicated ERA5 grid coordinates")
    tiles = defaultdict(lambda: defaultdict(dict))
    for location, cells in sorted(weights.items()):
        for (lat, lon, clock), residents in sorted(cells.items()):
            if clock:
                index = latitude[lat], longitude[lon % 360]
                tile = tuple(i // size for i, size in zip(index, sizes, strict=True))
                tiles[tile][location, clock][index] = residents
    return dict(sorted(tiles.items()))


def read_window(array, start, stop, window, indices, np, storage_error):
    for attempt in range(3):
        try:
            values = array[start:stop, *window][:, *indices]
            break
        except storage_error:
            if attempt == 2:
                raise
            sleep(2 ** attempt)
    require(values.shape == (stop - start, len(indices[0])), "Unexpected ERA5 tile window shape")
    values[~np.isfinite(values)] = np.nan
    return values


def derive_weather(temperature, dewpoint, pressure, np):
    # Use valid substitutes only while evaluating the pilot formula, then
    # mark the corresponding humidity entries missing. Temperature is independent.
    missing = np.isnan(dewpoint) | np.isnan(pressure)
    if missing.any():
        dewpoint = np.where(missing, 273.16, dewpoint)
        pressure = np.where(missing, 101325, pressure)
    temperature_c, humidity = hourly_weather(temperature, dewpoint, pressure, np)
    humidity[missing] = np.nan
    return temperature_c, humidity


def aggregate_tile(instantaneous, rain, columns, weights, offsets, np):
    daily_weather = local_daily(instantaneous[:, columns], offsets, np)
    # The array starts at the earliest opening midnight. Advance by one
    # hour so each reduction includes the right endpoint and omits the left.
    hourly_rain = rain[1:, columns]
    missing = ~np.isfinite(hourly_rain) | (hourly_rain < 0)
    totals = daily_mm(np.where(missing, 0, hourly_rain), offsets, np)
    starts = offsets[:-1] - offsets[0]
    totals[np.logical_or.reduceat(missing[offsets[0]:offsets[-1]], starts, axis=0)] = np.nan
    means = np.einsum("dcf,c->df", daily_weather, weights)
    return np.column_stack((means, np.einsum("dc,c->d", totals, weights)))


def fetch_tile(arrays, tile, groups, sizes, ranges, offsets, np, storage_error):
    cells = sorted(set().union(*(counts.keys() for counts in groups.values())))
    origin = [i * size for i, size in zip(tile, sizes, strict=True)]
    window = tuple(slice(i, i + size) for i, size in zip(origin, sizes, strict=True))
    indices = tuple(np.array([cell[dim] - origin[dim] for cell in cells]) for dim in range(2))
    cell_column = {cell: col for col, cell in enumerate(cells)}
    first, stop = ranges[0][0], ranges[-1][1]
    instantaneous = np.empty((stop - first, len(cells), 2), dtype=np.float64)
    rain = np.empty((stop - first, len(cells)), dtype=np.float32)
    for start, end in ranges:
        temperature, dewpoint, pressure, rain_metres = (
            read_window(array, start, end, window, indices, np, storage_error)
            for array in arrays.values()
        )
        window_hours = slice(start - first, end - first)
        instantaneous[window_hours, :, 0], instantaneous[window_hours, :, 1] = derive_weather(
            temperature, dewpoint, pressure, np
        )
        rain[window_hours] = rain_metres

    result = {}
    for key, counts in groups.items():
        location, clock = key
        columns = [cell_column[cell] for cell in counts]
        result[key] = aggregate_tile(instantaneous, rain, columns, list(counts.values()),
                                     offsets[location[:2], clock], np)
    return result


def cache_identity(weights_digest, snapshot, offsets, np):
    # Include the producing code and local-day UTC offsets so a changed
    # clock or algorithm cannot silently reuse earlier totals.
    code_files = ("stage_m9_daily_weather.py", "stage_first_panel_weather.py", "stage_m6_precipitation.py")
    identity = [ARCHIVE, GROUP, snapshot, weights_digest, np.__version__,
                [(name, sha_file(Path(__file__).with_name(name))) for name in code_files],
                [(key, hours.tolist()) for key, hours in sorted(offsets.items())]]
    return sha256(json.dumps(identity).encode()).hexdigest()


def load_tile(path, groups, offsets, np):
    try:
        with np.load(path, allow_pickle=False) as data:
            require(data["identity"].item() == path.stem, "Weather checkpoint identity mismatch")
            daily = {}
            for i, key in enumerate(groups):
                location, clock = key
                values = data[f"values_{i}"]
                require(values.shape == (len(offsets[location[:2], clock]) - 1, 3)
                        and values.dtype == np.float64 and not np.isinf(values).any(),
                        "Unexpected weather checkpoint array")
                daily[key] = values
            return daily
    except (BadZipFile, EOFError, KeyError, OSError, TypeError, ValueError):
        return None


def save_tile(path, daily, np):
    with TemporaryDirectory(dir=path.parent) as directory:
        temporary = Path(directory) / path.name
        np.savez(temporary, identity=np.array(path.stem),
                 **{f"values_{i}": values for i, values in enumerate(daily.values())})
        temporary.replace(path)


def collect_tiles(arrays, tiles, sizes, ranges, offsets, cache, identity, workers, pilot_tile, np, storage_error):
    cache.mkdir(parents=True, exist_ok=True)

    def get(tile):
        start = monotonic()
        groups = tiles[tile]
        path = cache / f"{identity}-{tile[0]}-{tile[1]}.npz"
        daily = load_tile(path, groups, offsets, np)
        if daily is not None:
            return daily, True, monotonic() - start
        daily = fetch_tile(arrays, tile, groups, sizes, ranges, offsets, np, storage_error)
        save_tile(path, daily, np)
        return daily, False, monotonic() - start

    tile_ids = list(tiles)
    if pilot_tile:
        tile = tile_ids[0]
        _, reused, elapsed = get(tile)
        print(f"Tile {tile} of {len(tiles)} {'restored' if reused else 'staged'} in {elapsed:.1f} s",
              flush=True)
        return None, None

    totals = {}
    restored = 0
    with ThreadPoolExecutor(max_workers=workers) as pool:
        for count, (daily, reused, elapsed) in enumerate(pool.map(get, tile_ids), start=1):
            for (location, _), values in daily.items():
                if location in totals:
                    totals[location] += values
                else:
                    totals[location] = values.copy()
            restored += reused
            print(f"Tile {count}/{len(tiles)} {'restored' if reused else 'staged'} in {elapsed:.1f} s", flush=True)
    return totals, restored


def finalize_weather(totals, weights, np):
    result = {}
    for location, cells in sorted(weights.items()):
        days = (LAST_DATE - FIRST_DATES[location[:2]]).days + 1
        if any(not clock for _, _, clock in cells):
            result[location] = np.full((days, 3), np.nan)
        else:
            result[location] = totals[location] / fsum(cells.values())
    return result


def write_daily(path, weather, np):
    with path.open("w", encoding="utf-8", newline="") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(HEADER)
        for location, values in sorted(weather.items()):
            beginning = FIRST_DATES[location[:2]].toordinal()
            for i, row in enumerate(values):
                writer.writerow((location, date.fromordinal(beginning + i),
                                 *(f"{value:.9f}" if np.isfinite(value) else "" for value in row)))


def stage(args, started, icechunk, np, zarr, snapshot):
    require(not args.output.exists() and not args.output.is_symlink(), "Choose a new output directory")
    require(not args.checkpoint_dir.resolve().is_relative_to(args.output.resolve()),
            "Keep the checkpoint directory outside the output directory")
    require(not TZPATH and version("tzdata") == "2025.2",
            "Set PYTHONTZPATH='' and install tzdata==2025.2")
    commit = subprocess.check_output(["git", "rev-parse", "HEAD"], text=True).strip()
    dirty = bool(subprocess.check_output(["git", "status", "--porcelain"]))
    weights = read_weights(args.weights)
    digest = sha_file(args.weights)
    first, last, offsets = utc_calendars(weights, np)
    storage = icechunk.s3_storage(bucket="earthmover-icechunk-era5", prefix="icechunkV2",
                                  region="us-east-1", anonymous=True)
    session = icechunk.Repository.open(storage).readonly_session(snapshot_id=snapshot)
    group = zarr.open_group(store=session.store, path=GROUP, mode="r")
    arrays, sizes, ranges = archive_arrays(group, first, last, np)
    tiles = plan_tiles(weights, group["latitude"][:], group["longitude"][:], sizes)
    identity = cache_identity(digest, snapshot, offsets, np)
    totals, restored = collect_tiles(arrays, tiles, sizes, ranges, offsets, args.checkpoint_dir,
                                    identity, args.workers, args.first_tile, np, icechunk.StorageError)
    if args.first_tile:
        return
    weather = finalize_weather(totals, weights, np)
    missing = sum((~np.isfinite(values)).sum(axis=0) for values in weather.values())
    settings = {
        "kind": "empirical",
        "commit": commit,
        "dirty": dirty,
        "command": "PYTHONTZPATH='' " + shlex.join([sys.executable, "-B", *sys.argv]),
        "started_utc": started.isoformat(),
        "finished_utc": datetime.now(timezone.utc).isoformat(),
        "python": platform.python_version(),
        "archive": ARCHIVE,
        "snapshot": snapshot,
        "group": GROUP,
        "license": "https://creativecommons.org/licenses/by/4.0/",
        "reference": "https://doi.org/10.24381/cds.adbb2d47",
        "acknowledgement": "Generated using Copernicus Climate Change Service information (ERA5).",
        "first_utc_inclusive": (ORIGIN + int(first) * HOUR).isoformat(),
        "last_rain_utc_inclusive": (ORIGIN + int(last) * HOUR).isoformat(),
        "first_japan_date": FIRST_DATES["JP"].isoformat(),
        "first_us_date": FIRST_DATES["US"].isoformat(),
        "last_date": LAST_DATE.isoformat(),
        "tiles": len(tiles),
        "reused_tiles": restored,
        "output_rows": sum(map(len, weather.values())),
        "weather_ids": len(weather),
    }
    sections = {
        "packages": {name: version(name) for name in PACKAGES},
        "native_units": NATIVE_UNITS,
        "inputs_sha256": {"weather_weights.csv": digest},
        "missing_values": dict(zip(HEADER[2:], map(int, missing), strict=True)),
    }
    args.output.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(dir=args.output.parent) as directory:
        staged = Path(directory) / "weather"
        staged.mkdir()
        path = staged / "weather_daily.csv"
        write_daily(path, weather, np)
        sections["outputs_sha256"] = {path.name: sha_file(path)}
        write_record(staged / "run.toml", settings, sections)
        staged.rename(args.output)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("weights", type=Path, help="M9 weather_weights.csv")
    parser.add_argument("output", type=Path, help="new directory for weather_daily.csv and run.toml")
    parser.add_argument("--checkpoint-dir", type=Path, required=True, help="reusable ERA5 tile cache")
    parser.add_argument("--workers", type=int, choices=range(1, 5), default=4)
    parser.add_argument("--first-tile", action="store_true",
                        help="time and cache only the first ERA5 tile")
    args = parser.parse_args()

    import icechunk
    import numpy as np
    import zarr

    try:
        with (Path(__file__).resolve().parents[1] / "data" / "analysis-inputs.toml").open("rb") as stream:
            snapshot = tomllib.load(stream)["unresolved"]["climate"]["snapshot"]
        stage(args, datetime.now(timezone.utc), icechunk, np, zarr, snapshot)
    except (OSError, KeyError, ValueError, icechunk.StorageError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")


if __name__ == "__main__":
    main()
