# Python: data staging and the independent score check

Python has two jobs in this project:

1. staging inputs for the pilot and the full analysis;
2. recomputing held-out weekly scores independently for M5, in a different language from the Julia scorer.

Model, fitting and scoring code is Julia ([scripts/](../scripts/README.md)). Don't add new Python audit or verify scripts ([R1, R3](../notes/decisions.md#reset-14-december-2026)). Removed pre-reset audit scripts are kept at the [archive tag](../notes/archive.md).

Run from the repository root with Python 3.11 or later: `python3 -B python/<name>.py`. Each script's docstring and `--help` give its arguments. The modules import each other by name, so keep them in this folder.

## Entry points

| Script | Purpose |
| --- | --- |
| `stage_first_panel.py`, `stage_first_panel_weather.py` | Build the four-location weekly, demography and weather bundle from the pinned sources. |
| `stage_m9_weather_weights.py` | Build resident weights for daily weather in the 47 Japanese prefectures and 51 US states or districts. |
| `stage_m6_precipitation.py` | Stage daily total precipitation on the native D13 pilot dates. |
| `check_analysis_inputs.py` | `inventory` lists the pinned sources; `verify-pilot` is the single receiving check for a staged bundle ([data README](../data/README.md#receiving-check-for-the-four-location-pilot)). |
| `export_pilot_fit_observations.py` | Fitting and tuning observations by fold; `scripts/pilot_training_profile.jl` calls it. |
| `export_weekly_observations.py`, `export_pilot_target_exposure.py` | The weekly observation grid, and the outcome-free exposure file by fold. |
| `stage_japan_natality.py`, `stage_us_natality.py`, `demographic_sources.py`, `japan_population.py` | Demographic staging. |
| `fetch_era5_pilot.py`, `build_japan_era5_reference_cells.py`, `build_us_clock_controls.py`, `japan_holiday_calendar.py` | Provenance for the committed weather, geography and calendar subsets under `data/pilots/`. |
| `export_pilot_evaluation_observations.py`, `verify_pilot_evaluation_log_masses.py`, `verify_pilot_evaluation_score_totals.py` | M5 only, after the freeze: the common held-out observation file and the independent recomputation of weekly scores. |

The other modules are helpers that these entry points import.

## Resident weights for daily weather

The weather staging uses the 2015 population raster throughout 2013–2017 to weight ERA5 by where residents live within each prefecture, state or district. The official demographic series supplies the populations used to combine state-level climate effects within each HHS region.

Save the four source files with the names below in one input directory.

| Local file | Source |
| --- | --- |
| `ghs-pop-2015.tif` | 2015 GHS-POP R2023A, WGS84 at 30 arc seconds. Schiavina, Freire, Carioli and MacManus, European Commission Joint Research Centre, CC BY 4.0. [Dataset](https://doi.org/10.2905/2FF68A52-5B5B-4A22-8F40-C41DA8332CFE) · [GeoTIFF](https://jrc-ghsl.s3.eu-central-1.amazonaws.com/ghs-pop/r2023a/4326/30asec/2015/GHS_POP_E2015_GLOBE_R2023A_4326_30ss_V1_0.tif) |
| `jpn-adm1.geojson` | geoBoundaries gbOpen v6.0.0, Japan ADM1, full resolution. OpenStreetMap and Wambacher, ODbL 1.0. [GeoJSON](https://media.githubusercontent.com/media/wmgeolab/geoBoundaries/v6.0.0/releaseData/gbOpen/JPN/ADM1/geoBoundaries-JPN-ADM1.geojson) |
| `usa-adm1.geojson` | geoBoundaries gbOpen v6.0.0, US ADM1, full resolution. US Census Bureau, public domain. [GeoJSON](https://media.githubusercontent.com/media/wmgeolab/geoBoundaries/v6.0.0/releaseData/gbOpen/USA/ADM1/geoBoundaries-USA-ADM1.geojson) |
| `timezones-1970.geojson.zip` | Timezone Boundary Builder 2025b polygons grouped by IANA clock history since 1970, derived from OpenStreetMap, ODbL 1.0. [Release](https://github.com/evansiroky/timezone-boundary-builder/releases/tag/2025b) · [GeoJSON ZIP](https://github.com/evansiroky/timezone-boundary-builder/releases/download/2025b/timezones-1970.geojson.zip) |

Run from the repository root with Python 3.12. Set `WEATHER_ENV`, `WEATHER_INPUTS` and `WEATHER_WEIGHTS` to the environment, source and new output directories.

```sh
python3.12 -m venv "$WEATHER_ENV"
"$WEATHER_ENV/bin/python" -m pip install -r python/requirements-m9-weather-weights.txt
"$WEATHER_ENV/bin/python" -B python/stage_m9_weather_weights.py "$WEATHER_INPUTS" "$WEATHER_WEIGHTS"
"$WEATHER_ENV/bin/python" -B -m unittest discover -s python -p test_stage_m9_weather_weights.py
```

Assign each positive population pixel by its centre to a Japanese prefecture, a US state or DC. If its centre falls outside these boundaries, include it when its pixel touches one of them. This recovers residents near shorelines where the raster and the boundary dataset differ. Where multiple areas claim a pixel by the same rule, the lowest location ID takes precedence. Pixels outside both rules and masked or zero-population pixels contribute no weight. District and state outputs use Census FIPS codes, and prefectures use the same two-digit codes as NESID.

Assign an included pixel to the quarter-degree ERA5 cell containing its centre, with the west and south edges inclusive and the east and north edges exclusive. Keep offshore ERA5 centres when assigned pixels contribute residents, including in the Aleutians. Store longitudes on `[-180, 180)` and use `longitude % 360` to look them up in the ERA5 archive.

Japan uses `Asia/Tokyo`. Assign included US pixel centres by intersection with the polygons for US identifiers in the IANA `zone1970.tab` table. If no US polygon contains the centre, assign the nearest US clock polygon when it lies within 0.05 degrees in the source coordinates and gives an unambiguous clock. The coverage table records those residents separately. Any unresolved clock has an empty `time_zone` and retains its population share, which makes daily weather unavailable for that location until the assignment is resolved.

`weather_weights.csv` has one row per `weather_id,latitude,longitude,time_zone` with positive `resident_count`. The `population_share` column sums to one per location, including any unresolved clock. Keep every clock row even when multiple clocks share a cell. In the daily weather step, use the IANA rules for the date from the `tzdata==2025.2` wheel. Run Python with `PYTHONTZPATH=""` to use the wheel with `zoneinfo`. Aggregate each clock's local day before applying its weight, including the 23 or 25 hours on clock-change dates. Treat a required ERA5 field with missing hours or cells as missing for the day. [Hourly aggregation conventions](../notes/data-sources.md#hourly-precipitation-at-reporting-week-boundaries)

`weather_weights_coverage.csv` gives the cell and clock counts, allocated population and boundary or clock assignments for each location. `run.toml` records the command, code revision, dependency versions and checksums. Keep the source and generated files in private staging storage while redistribution terms are established.

## Tests

```sh
python -m pip install -r python/requirements-demography.txt
python -B -m unittest discover -s python -p 'test_*.py'
```
