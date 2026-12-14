"""Verify and count early Region 5 NOAA buoy and coastal-station observation hours."""

import argparse
import csv
from datetime import datetime, timezone
import hashlib
import json
from pathlib import Path
from zoneinfo import ZoneInfo

import numpy as np
from scipy.io import netcdf_file


ROOT = Path(__file__).resolve().parents[1]
SOURCE_LEDGER = ROOT / "data/region5-ndbc-coverage-sources.csv"
CELL_FILE = ROOT / "data/pilots/us-era5-cells/retained-cells.csv"
CELL_PIN = "caf6ee3abf6011c29676bcd5830bb7e3957d90015da5f029ebd037dfed1720a0"
STATION_CLOCKS = {
    "45005": "America/New_York",
    "45027": "America/Chicago",
    "cndo1": "America/New_York",
    "dulm5": "America/Chicago",
    "sgnw3": "America/Chicago",
    "stdm4": "America/New_York",
}
FIELDS = {
    "air_temperature": (b"air_temperature", b"degree_Celsius"),
    "dewpt_temperature": (b"dew_point_temperature", b"degree_Celsius"),
    "air_pressure": (b"air_pressure_at_sea_level", b"hPa"),
}
CHECKS = ("source_rows", "air_temperature", "dewpoint", "sea_level_pressure",
          "temperature_and_sea_level_pressure", "complete")


def verify_archive(path, pin):
    if path.stat().st_size != int(pin["bytes"]):
        raise ValueError(f"{path.name}: byte size mismatch")
    with path.open("rb") as source:
        if hashlib.file_digest(source, "sha256").hexdigest() != pin["sha256"]:
            raise ValueError(f"{path.name}: SHA-256 mismatch")


def station_coverage(station, clock, paths, retained_cells):
    local = ZoneInfo(clock)
    start = int(datetime(2012, 12, 23, tzinfo=local).timestamp())
    stop = int(datetime(2014, 1, 1, tzinfo=local).timestamp())
    counts = {key: set() for key in CHECKS}
    locations = {}
    cell_keys = set()
    for path in paths:
        with netcdf_file(path, mmap=False) as archive:
            if archive.station.decode() != station:
                raise ValueError(f"{path.name}: station identifier mismatch")
            lat = round(float(archive.variables["latitude"].data.item()), 3)
            lon = round(float(archive.variables["longitude"].data.item()), 3)
            locations[path.name] = [lat, lon]
            cell_keys.add((round(lat * 4) / 4, round(lon * 4) / 4, clock))

            time = archive.variables["time"]
            seconds = time.data.astype(np.int64)
            if time.units != b"seconds since 1970-01-01 00:00:00 UTC" or np.any(np.diff(seconds) <= 0):
                raise ValueError(f"{path.name}: unexpected UTC time axis")
            nearest_hour = ((seconds + 1800) // 3600) * 3600
            eligible = (abs(seconds - nearest_hour) <= 600) & (nearest_hour >= start) & (nearest_hour < stop)
            available = []
            for field, (standard_name, units) in FIELDS.items():
                variable = archive.variables[field]
                if (variable.standard_name, variable.units) != (standard_name, units):
                    raise ValueError(f"{path.name}: unexpected units or reference for {field}")
                values = variable.data.reshape(-1)
                if len(values) != len(seconds):
                    raise ValueError(f"{path.name}: unexpected archive shape for {field}")
                available.append(eligible & np.isfinite(values) & (values != variable._FillValue))
            air, dew, slp = available
            for key, include in zip(CHECKS, (eligible, air, dew, slp, air & slp, air & dew & slp), strict=True):
                counts[key].update(nearest_hour[include].tolist())

    if len(cell_keys) != 1:
        raise ValueError(f"{station}: archives map to different nominal cells")
    cell_lat, cell_lon, _ = cell_key = cell_keys.pop()
    hours = range(start, stop, 3600)
    winter = {hour for hour in hours if datetime.fromtimestamp(hour, local).month in (12, 1, 2)}
    if len(hours) != 8976 or len(winter) != 2376:
        raise ValueError(f"{station}: unexpected local calendar")
    return {
        "clock": clock,
        "first_hour_utc": datetime.fromtimestamp(start, timezone.utc).isoformat(),
        "last_hour_utc": datetime.fromtimestamp(stop - 3600, timezone.utc).isoformat(),
        "archive_positions": locations,
        "nominal_cell": [cell_lat, cell_lon],
        "retained_cell_clock_residents": retained_cells.get(cell_key, 0),
        "eligible_hours": len(hours),
        "eligible_winter_hours": len(winter),
        "covered_hours": {key: len(seen) for key, seen in counts.items()},
        "covered_winter_hours": {key: len(seen & winter) for key, seen in counts.items()},
    }


def verify(directory):
    with SOURCE_LEDGER.open(newline="") as source:
        pins = {row["filename"]: row for row in csv.DictReader(source)}
    filenames = {station: [f"{station}h{year}.nc" for year in (2012, 2013, 2014)]
                 for station in STATION_CLOCKS}
    if {file for files in filenames.values() for file in files} != pins.keys():
        raise ValueError("source ledger does not match the six station calendars")
    for name, pin in pins.items():
        verify_archive(directory / name, pin)

    if hashlib.sha256(CELL_FILE.read_bytes()).hexdigest() != CELL_PIN:
        raise ValueError("retained cell SHA-256 mismatch")
    with CELL_FILE.open(newline="") as source:
        retained_cells = {
            (float(row["latitude"]), float(row["longitude"]), row["time_zone"]): int(row["allocated_residents"])
            for row in csv.DictReader(source)
            if row["hhs_region"] == "5"
        }
    return {
        station: station_coverage(station, clock, [directory / name for name in filenames[station]], retained_cells)
        for station, clock in STATION_CLOCKS.items()
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path, help="directory containing the pinned NDBC NetCDF archives")
    args = parser.parse_args()
    try:
        result = verify(args.directory)
    except (OSError, ValueError, KeyError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(result, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
