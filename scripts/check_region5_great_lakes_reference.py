#!/usr/bin/env python3
"""Audit an illustrative NOAA station sample against retained hourly Region 5 ERA5 cells."""

import argparse
from collections import Counter, defaultdict
import csv
from datetime import UTC, date, datetime, time, timedelta
import gzip
from hashlib import sha256
import json
from math import asin, cos, exp, fsum, radians, sin, sqrt
from pathlib import Path
import re
from zoneinfo import ZoneInfo

from check_analysis_inputs import load_manifest, verify_sha256
from stage_first_panel_weather import read_weights


STATIONS = {
    "KDYT": ("727456-04919", "America/Chicago"),
    "KDLH": ("727450-14913", "America/Chicago"),
    "KMKE": ("726400-14839", "America/Chicago"),
    "KMKG": ("726360-14840", "America/New_York"),
    "KGYY": ("725337-04807", "America/Chicago"),
    "KAPN": ("726390-94849", "America/New_York"),
    "KBKL": ("725245-04853", "America/New_York"),
}
FIRST_DAY, STOP_DAY = date(2012, 12, 23), date(2014, 1, 1)
HOUR = timedelta(hours=1)
MA1 = re.compile(r"MA1[0-9]{5}[0-9M]([0-9]{5})([0-9M])")
QC = "0145"
SEASONS = ("DJF", "MAM", "JJA", "SON")


def station_value(raw, flag, accepted, missing, scale):
    return int(raw) * scale if flag in accepted and raw != missing else None


def read_metar(line):
    """Read a regular ISD METAR's UTC timestamp, Celsius fields and station pressure in Pa."""
    if line[41:46] != "FM-15":
        return None
    reported = datetime.strptime(line[15:27], "%Y%m%d%H%M").replace(tzinfo=UTC)
    temperature = station_value(line[87:92], line[92], QC + "C", "+9999", 0.1)
    dewpoint = station_value(line[93:98], line[98], QC + "C", "+9999", 0.1)
    # The station pressure is the second item in MA1. The altimeter setting and SLP
    # are reduced pressures and must not replace a missing pressure at the station.
    additional = line[105:].partition("REM")[0].partition("EQD")[0]
    pressure_field = MA1.search(additional)
    pressure = station_value(*pressure_field.groups(), QC, "99999", 10) if pressure_field else None
    return reported, (temperature, dewpoint, pressure), "C" in (line[92], line[98])


def nominal_hour(reported):
    return reported.replace(minute=0) + HOUR * (reported.minute >= 30)


def select_observations(rows, start, stop, *, require_pressure):
    applicable = defaultdict(list)
    for reported, values, awos in rows:
        fields = values if require_pressure else values[:2]
        if None in fields:
            continue
        hour = nominal_hour(reported)
        offset = int((reported - hour).total_seconds() / 60)
        if start <= hour < stop and abs(offset) <= 15:
            applicable[hour].append((offset, fields, awos))

    chosen = {}
    for hour, candidates in applicable.items():
        candidates.sort(key=lambda item: (abs(item[0]), item[0]))
        nearest = candidates[0]
        tied = {(fields, awos) for offset, fields, awos in candidates if offset == nearest[0]}
        if len(tied) == 1:
            chosen[hour] = nearest
    return chosen


def local_window(clock):
    zone = ZoneInfo(clock)
    return tuple(datetime.combine(day, time.min, zone).astimezone(UTC) for day in (FIRST_DAY, STOP_DAY))


def station_hours(archives, station_id, start, stop):
    records = []
    pins = {}
    for year in (2012, 2013, 2014):
        path = archives / f"{station_id}-{year}.gz"
        pins[path.name] = sha256(path.read_bytes()).hexdigest()
        with gzip.open(path, "rt", encoding="latin-1") as stream:
            for line in stream:
                if line[4:15] != station_id.replace("-", ""):
                    raise ValueError(f"{path.name}: record from an unexpected station")
                report = read_metar(line)
                if report is not None:
                    records.append(report)
    pair = select_observations(records, start, stop, require_pressure=False)
    triple = select_observations(records, start, stop, require_pressure=True)

    def offsets(matches):
        return {str(limit): sum(abs(offset) <= limit for offset, _, _ in matches.values())
                for limit in (0, 5, 10, 15)}

    return triple, {
        "archive_sha256": pins,
        "window_hours": (stop - start) // HOUR,
        "temperature_dewpoint_hours_by_maximum_minute_offset": offsets(pair),
        "temperature_dewpoint_pressure_hours_by_maximum_minute_offset": offsets(triple),
        "triple_offsets_at_10_minutes": dict(Counter(offset for offset, _, _ in triple.values()
                                                   if abs(offset) <= 10)),
        "triple_awos_whole_degree_hours_at_10_minutes": sum(
            abs(offset) <= 10 and awos for offset, _, awos in triple.values()
        ),
    }


def distance_km(first, second):
    lat1, lon1, lat2, lon2 = map(radians, (*first, *second))
    half_chord_squared = sin((lat2 - lat1) / 2)**2 + cos(lat1) * cos(lat2) * sin((lon2 - lon1) / 2)**2
    return 6371.0088 * 2 * asin(sqrt(half_chord_squared))


def station_cells(history, weights):
    cells = {}
    rows = {row["ICAO"]: row for row in history
            if row["ICAO"] in STATIONS and row["BEGIN"] <= "20121223" and row["END"] >= "20140101"
            and f'{row["USAF"]}-{row["WBAN"]}' == STATIONS[row["ICAO"]][0]}
    for code, (_, clock) in STATIONS.items():
        row = rows[code]
        coordinates = tuple(float(row[key]) for key in ("LAT", "LON"))
        cell = tuple(round(value * 4) / 4 for value in coordinates)
        cells[code] = {
            "cell": cell,
            "station_location": coordinates,
            "history_elevation_m": float(row["ELEV(M)"]),
            "station_to_cell_center_km": distance_km(coordinates, cell),
            "clock": clock,
            "cell_clock_residents": int(weights["hhs5", clock][cell]),
        }
    return cells


def specific_humidity(dewpoint_kelvin, station_pressure):
    vapour = 611.21 * exp(17.502 * (dewpoint_kelvin - 273.16) / (dewpoint_kelvin - 32.19))
    if not 0 < vapour < station_pressure:
        raise ValueError("Unphysical dewpoint and pressure for specific humidity")
    return 622 * vapour / (station_pressure - 0.378 * vapour)


def hourly_comparison(source, cell, clock, start, stop, station):
    import numpy as np

    stamps = [start + HOUR * k for k in range((stop - start) // HOUR)]
    stamps_np = np.array([stamp.replace(tzinfo=None) for stamp in stamps], dtype="datetime64[h]")
    fields = {"t2m": "K", "d2m": "K", "sp": "Pa"}
    native = source[list(fields)].sel(latitude=cell[0], longitude=cell[1] % 360,
                                     valid_time=slice(stamps_np[0], stamps_np[-1])).load()
    if not np.array_equal(native.valid_time, stamps_np):
        raise ValueError(f"Unexpected hourly ERA5 timestamps at {cell}")
    for field, units in fields.items():
        values = native[field]
        if (values.dims != ("valid_time",) or values.dtype != np.dtype("float32")
                or values.attrs.get("units") != units or not np.isfinite(values).all()):
            raise ValueError(f"Unexpected ERA5 type, units or missing values in {field} at {cell}")

    zone = ZoneInfo(clock)
    daily, differences = defaultdict(list), defaultdict(list)
    for stamp, t, d, p in zip(stamps, *(native[k].values for k in fields), strict=True):
        day = stamp.astimezone(zone).date()
        weather = float(t) - 273.15, specific_humidity(float(d), float(p))
        daily[day.isoformat()].append(weather)
        if stamp in station:
            offset, (st, sd, sp), _ = station[stamp]
            season = SEASONS[(day.month % 12) // 3]
            differences[season].append(
                (abs(offset), (weather[0] - st, weather[1] - specific_humidity(sd + 273.15, sp))),
            )

    def column_means(values):
        return tuple(fsum(column) / len(values) for column in zip(*values, strict=True))

    results = {}
    for limit in (10, 15):
        seasons = {}
        for season, candidates in differences.items():
            values = [values for offset, values in candidates if offset <= limit]
            if values:
                temperature, humidity = column_means(values)
                seasons[season] = {
                    "hours": len(values), "mean_temperature_c": temperature,
                    "mean_specific_humidity_g_kg": humidity,
                }
        results[limit] = seasons

    return {
        "era5_float32_sha256": {name: sha256(np.asarray(native[name], dtype="<f4").tobytes()).hexdigest()
                               for name in fields},
        "seasonal_era5_minus_station_by_maximum_minute_offset": results,
    }, {day: column_means(values) for day, values in daily.items()}


def verify_delivery(path, expected, pin):
    verify_sha256(path, pin)
    max_error = 0.0
    with gzip.open(path, "rt", encoding="ascii", newline="") as stream:
        for row in csv.DictReader(stream):
            if row["location_id"] != "hhs5" or not "2012-12-23" <= row["date"] < "2014-01-01":
                continue
            key = (row["time_zone"], float(row["latitude"]), float(row["longitude"]), row["date"])
            if key in expected:
                field_values = float(row["temperature_c"]), float(row["specific_humidity_g_kg"])
                max_error = max(max_error, *(abs(a - b) for a, b in zip(expected.pop(key), field_values, strict=True)))
    if expected or max_error > 5.01e-10:
        raise ValueError(f"Hourly snapshot disagrees with the pinned cell-day delivery ({max_error=})")
    return max_error


def audit(archives, cell_daily, inventory):
    import icechunk
    import xarray as xr

    history = archives / "isd-history.csv"
    weights, weight_pins = read_weights()
    with history.open(encoding="utf-8", newline="") as stream:
        stations = station_cells(csv.DictReader(stream), weights)
    climate = inventory["unresolved"]["climate"]
    storage = icechunk.s3_storage(bucket="earthmover-icechunk-era5", prefix="icechunkV2",
                                  region="us-east-1", anonymous=True)
    session = icechunk.Repository.open(storage).readonly_session(snapshot_id=climate["snapshot"])
    expected = {}
    with xr.open_zarr(session.store, group=climate["group"], consolidated=False, chunks=None) as source:
        surface = source[["z_sfc", "lsm"]].load()
        if any(surface[field].dims != ("latitude", "longitude") or surface[field].attrs.get("units") != units
               for field, units in (("z_sfc", "m**2 s**-2"), ("lsm", "1"))):
            raise ValueError("Unexpected units or dimensions of the static ERA5 fields")
        for code, meta in stations.items():
            clock, cell = meta["clock"], meta["cell"]
            point = surface.sel(latitude=cell[0], longitude=cell[1] % 360)
            meta["era5_geopotential_height_m"] = float(point["z_sfc"]) / 9.80665
            meta["era5_land_sea_mask_value"] = float(point["lsm"])
            start, stop = local_window(clock)
            choices, coverage = station_hours(archives, STATIONS[code][0], start, stop)
            comparison, daily = hourly_comparison(source, cell, clock, start, stop, choices)
            expected.update({(clock, *cell, day): values for day, values in daily.items()})
            meta.update(coverage, **comparison)

    cell_daily_pin = climate["sha256"]["cell_daily.csv.gz"]
    count = len(expected)
    error = verify_delivery(cell_daily, expected, cell_daily_pin)
    return {
        "stations": stations,
        "station_history_sha256": sha256(history.read_bytes()).hexdigest(),
        "us_weights_sha256": weight_pins["retained-cells.csv"],
        "era5_snapshot": climate["snapshot"],
        "era5_group": climate["group"],
        "pinned_cell_daily_sha256": cell_daily_pin,
        "verified_cell_clock_days": count,
        "maximum_absolute_daily_rounding_error": error,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archives", type=Path, help="NOAA station history and fixed-width station/year gzip files")
    parser.add_argument("cell_daily", type=Path, help="verified measured pilot cell_daily.csv.gz")
    args = parser.parse_args()
    result = audit(args.archives, args.cell_daily, load_manifest())
    print(json.dumps(result, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
