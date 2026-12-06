"""Build the three ERA5 ingestion pilot files from a pinned public snapshot."""

import argparse
from pathlib import Path
from tempfile import TemporaryDirectory

import icechunk
import numpy as np
import xarray as xr


SNAPSHOT = "VKGPX45BPEQJMVZZXZEG"
FIELDS = {"t2m": "K", "d2m": "K", "sp": "Pa"}
BOXES = {
    "hokkaido": ((46, 139, 41, 147), "Asia/Tokyo"),
    "okinawa": ((28, 122.5, 23.5, 132), "Asia/Tokyo"),
    "hhs1": ((48, -74, 40.5, -66.5), "America/New_York"),
}
WINDOWS = {
    "Asia/Tokyo": (
        ("2012-12-30T15", "2013-01-06T15"),
        ("2013-03-10T15", "2013-03-17T15"),
        ("2013-11-03T15", "2013-11-10T15"),
    ),
    "America/New_York": (
        ("2012-12-30T05", "2013-01-06T05"),
        ("2013-03-10T05", "2013-03-17T04"),
        ("2013-11-03T04", "2013-11-10T05"),
    ),
}


def extract(source, bounds, clock):
    north, west, south, east = bounds
    latitudes = np.arange(north, south - 0.25, -0.25)
    longitudes = np.arange(west, east + 0.25, 0.25)
    box = source[list(FIELDS)].reset_coords(drop=True).sel(
        latitude=slice(north, south), longitude=slice(west % 360, east % 360)
    )
    if not np.array_equal(box.latitude, latitudes) or not np.array_equal(
        box.longitude, longitudes % 360
    ):
        raise ValueError(f"Unexpected ERA5 coordinates for {bounds}")

    windows = []
    for start, stop in WINDOWS[clock]:
        hours = np.arange(np.datetime64(start, "h"), np.datetime64(stop, "h"))
        window = box.sel(valid_time=slice(hours[0], hours[-1]))
        if not np.array_equal(window.valid_time, hours):
            raise ValueError(f"Incomplete or duplicated ERA5 timestamps for {bounds} at {start}")
        windows.append(window)
    pilot = xr.concat(windows, dim="valid_time").load()
    for name, units in FIELDS.items():
        field = pilot[name]
        if (
            field.dims != ("valid_time", "latitude", "longitude")
            or field.dtype != np.float32
            or field.attrs.get("units") != units
            or not np.isfinite(field.values).all()
        ):
            raise ValueError(f"Unexpected metadata or missing values for {name} in {bounds}")
        field.attrs = {"units": units, "long_name": field.attrs["long_name"]}

    pilot = pilot.assign_coords(longitude=("longitude", longitudes))
    pilot.longitude.attrs = {"units": "degrees_east", "standard_name": "longitude"}
    pilot.latitude.attrs = {"units": "degrees_north", "standard_name": "latitude"}
    pilot.valid_time.attrs = {"standard_name": "time", "long_name": "UTC valid time"}
    pilot.attrs = {
        "Conventions": "CF-1.7",
        "title": "Hourly ERA5 ingestion pilot",
        "source": "Earthmover Icechunk ERA5 single/temporal",
        "icechunk_snapshot": SNAPSHOT,
        "reporting_clock": clock,
        "license": "https://creativecommons.org/licenses/by/4.0/",
        "acknowledgement": "Generated using Copernicus Climate Change Service information (ERA5).",
        "references": "https://registry.opendata.aws/earthmover-era5/ https://doi.org/10.24381/cds.adbb2d47",
    }
    return pilot


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output_dir", type=Path, help="directory for the three NetCDF files")
    args = parser.parse_args()
    args.output_dir.mkdir(parents=True, exist_ok=True)
    storage = icechunk.s3_storage(
        bucket="earthmover-icechunk-era5", prefix="icechunkV2", region="us-east-1", anonymous=True
    )
    repo = icechunk.Repository.open(storage)
    session = repo.readonly_session(snapshot_id=SNAPSHOT)
    encoding = {name: {"zlib": True, "complevel": 6, "shuffle": True} for name in FIELDS}
    encoding["valid_time"] = {"units": "hours since 2012-12-30 00:00:00", "dtype": "int32"}
    with xr.open_zarr(session.store, group="single/temporal", consolidated=False, chunks=None) as source:
        with TemporaryDirectory(dir=args.output_dir) as tmp:
            for name, (bounds, clock) in BOXES.items():
                path = Path(tmp) / f"{name}.nc"
                pilot = extract(source, bounds, clock)
                pilot.to_netcdf(path, engine="h5netcdf", encoding=encoding)
                print(f"{name}: {dict(pilot.sizes)}", flush=True)
            for path in Path(tmp).iterdir():
                path.replace(args.output_dir / path.name)


if __name__ == "__main__":
    main()
