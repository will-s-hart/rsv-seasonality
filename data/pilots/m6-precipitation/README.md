# Daily total precipitation for the M6 pilot

This empirical series supplies the four locations for the [D13 comparison](../../../notes/decisions.md#precipitation-as-a-rival-weather-driver-23-december-2026). The CSV gives one regional value per local civil day in millimetres of water equivalent, including snow. The data come from the public Earthmover ERA5 Icechunk snapshot `VKGPX45BPEQJMVZZXZEG`, group `single/temporal`, field `tp`. [Archive, accessed 24 December 2026](https://registry.opendata.aws/earthmover-era5/) · [ERA5 single-level archive DOI](https://doi.org/10.24381/cds.adbb2d47) · [Historical archive DOI](https://doi.org/10.5065/BH6N-5N20)

The timestamp labels the end of an hourly accumulation. For UTC instants `S` and `E` at successive local midnights, the script sums exactly the values with `S < valid_time ≤ E` at each cell and converts metres to millimetres. The US clocks keep 23 hourly totals on the spring transition days and 25 on the autumn transition days. The regional mean uses the committed 2010 resident weights. For cells shared by the two Region 5 clocks, the script computes both local-day totals and applies the resident weight for each clock. These resident weights represent the pilot footprints. [ECMWF accumulation conventions](https://confluence.ecmwf.int/plugins/viewsource/viewpagesrc.action?pageId=197702797) · [Japan weights](../japan-era5-reference-cells/README.md) · [US weights and clocks](../us-era5-cells/README.md)

| Location | Native opening | Final day | Days | Mean daily total (mm) |
| --- | --- | --- | ---: | ---: |
| Hokkaido (`JP-01`) | 2012-12-31 | 2017-12-31 | 1,827 | 3.609 |
| Okinawa (`JP-47`) | 2012-12-31 | 2017-12-31 | 1,827 | 4.993 |
| HHS Region 1 (`hhs1`) | 2012-12-30 | 2017-12-31 | 1,828 | 2.979 |
| HHS Region 5 (`hhs5`) | 2012-12-30 | 2017-12-31 | 1,828 | 2.853 |

## Rebuild

From the repository root in a Python 3.14 environment, use a new directory for `M6_PRECIPITATION_REPLAY`.

```sh
python -m pip install 'icechunk==2.4.1' 'zarr==3.4.2' 'numpy==2.4.6' \
  'numcodecs[pcodec]==0.17.1' 'pcodec==1.1.0'
python -B python/stage_m6_precipitation.py "$M6_PRECIPITATION_REPLAY"
cmp "$M6_PRECIPITATION_REPLAY/weather_precipitation_daily.csv" \
  data/pilots/m6-precipitation/weather_precipitation_daily.csv
(cd data/pilots/m6-precipitation && sha256sum -c SHA256SUMS)
```

The script checks complete UTC coverage, finite nonnegative depths at retained cells and complete local-day keys. It writes a run record beside the CSV with the source metadata, first and last UTC labels by clock, and source and output digests.

This subset is available under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Generated using Copernicus Climate Change Service information (2026). Neither the European Commission nor ECMWF is responsible for any use of the Copernicus information it contains. The project selected the cells and hours, converted the units and combined the values into population-weighted daily totals.
