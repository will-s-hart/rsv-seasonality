# ERA5 hourly ingestion pilot

The three NetCDF4 files contain final ERA5 single-level reanalysis for the
Hokkaido, Okinawa and US HHS Region 1 pilot boxes in [issue #22](https://github.com/will-s-hart/rsv-seasonality/issues/22).
They were extracted on 3 December 2026 from Earthmover's public Icechunk ERA5
archive, `s3://earthmover-icechunk-era5/icechunkV2`, group `single/temporal`,
snapshot `VKGPX45BPEQJMVZZXZEG`. The snapshot spans 1940-01-01 00:00 through
2026-06-30 23:00 UTC. Its metadata describes final ERA5 as `expver=0001`;
the 2012–2013 pilot is historical final reanalysis. The archive was assembled
from the NSF NCAR Curated ERA5 archive and the Copernicus Climate Data Store.
[Archive and reuse terms](https://registry.opendata.aws/earthmover-era5/)

| File | Latitude range, north to south | Longitude range, west to east | Grid cells | Hourly records per cell |
| --- | --- | --- | ---: | ---: |
| `hokkaido.nc` | 46° to 41° | 139° to 147° | 693 | 504 |
| `okinawa.nc` | 28° to 23.5° | 122.5° to 132° | 741 | 504 |
| `hhs1.nc` | 48° to 40.5° | −74° to −66.5° | 961 | 504 |

Each file preserves the original 0.25° grid and float32 values. US longitudes
are expressed as signed degrees east. The hourly fields are `t2m` (2 m air
temperature, K), `d2m` (2 m dewpoint temperature, K) and `sp` (surface
pressure, Pa). Time is UTC.

| Local reporting week | Japan UTC start → stop | Japan hours | HHS Region 1 UTC start → stop | US hours |
| --- | --- | ---: | --- | ---: |
| 2013 W01 | 2012-12-30 15:00 → 2013-01-06 15:00 | 168 | 2012-12-30 05:00 → 2013-01-06 05:00 | 168 |
| 2013 W11 | 2013-03-10 15:00 → 2013-03-17 15:00 | 168 | 2013-03-10 05:00 → 2013-03-17 04:00 | 167 |
| 2013 W45 | 2013-11-03 15:00 → 2013-11-10 15:00 | 168 | 2013-11-03 04:00 → 2013-11-10 05:00 | 169 |

The start is inclusive and the stop exclusive. Every expected hour appears
once with finite values at every cell in each field. Both occurrences of
01:00 local time on 3 November have distinct UTC timestamps. The files cover
bounding boxes, including ocean cells. Region masks, weights, precipitation,
lag and run-in coverage are outside this pilot.

From the repository root, verify the committed files with
`(cd data/pilots/era5 && sha256sum -c SHA256SUMS)`.

Run the daily ERA5 check with the system netCDF-C library.

```sh
julia --startup-file=no --project=. scripts/check_era5_pilot.jl
```

If the system provides only a versioned library, set `RSV_NETCDF_LIBRARY` to
its installed path for the same command. For example, with a path stored in
`NETCDF_LIBRARY_PATH`, run:

```sh
RSV_NETCDF_LIBRARY="$NETCDF_LIBRARY_PATH" \
  julia --startup-file=no --project=. scripts/check_era5_pilot.jl
```

To rebuild in a Python 3.12 environment, run:

```sh
python -m pip install 'icechunk==2.4.1' 'xarray==2026.12.0' 'zarr==3.4.2' \
  'numcodecs[pcodec]==0.17.1' 'h5netcdf==1.8.3' 'h5py==3.16.0'
python scripts/fetch_era5_pilot.py data/processed/era5-pilot
```

The subset is available under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
Generated using Copernicus Climate Change Service information (2026).
Neither the European Commission nor ECMWF is responsible for any use of the
Copernicus information it contains. The project selected the boxes and hours,
converted the longitude coordinates and packaged the result as NetCDF.
[ERA5 single-levels DOI](https://doi.org/10.24381/cds.adbb2d47) ·
[NSF NCAR archive DOI](https://doi.org/10.5065/BH6N-5N20)
