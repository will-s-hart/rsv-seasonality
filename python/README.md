# Python: data staging and the independent score check

Python has two jobs in this project:

1. staging and checking the pinned pilot inputs;
2. recomputing held-out weekly scores independently for M5, in a different language from the Julia scorer.

Model, fitting and scoring code is Julia ([scripts/](../scripts/README.md)). Don't add new Python audit or verify scripts ([R1, R3](../notes/decisions.md#reset-14-december-2026)). Removed pre-reset audit scripts are kept at the [archive tag](../notes/archive.md).

Run from the repository root with Python 3.11 or later: `python3 -B python/<name>.py`. Each script's docstring and `--help` give its arguments. The modules import each other by name, so keep them in this folder.

## Entry points

| Script | Purpose |
| --- | --- |
| `stage_first_panel.py`, `stage_first_panel_weather.py` | Build the four-location weekly, demography and weather bundle from the pinned sources. |
| `stage_m6_precipitation.py` | Stage daily total precipitation on the native D13 pilot dates. |
| `check_analysis_inputs.py` | `inventory` lists the pinned sources; `verify-pilot` is the single receiving check for a staged bundle ([data README](../data/README.md#receiving-check-for-the-four-location-pilot)). |
| `export_pilot_fit_observations.py` | Fitting and tuning observations by fold; `scripts/pilot_training_profile.jl` calls it. |
| `export_weekly_observations.py`, `export_pilot_target_exposure.py` | The weekly observation grid, and the outcome-free exposure file by fold. |
| `stage_japan_natality.py`, `stage_us_natality.py`, `demographic_sources.py`, `japan_population.py` | Demographic staging. |
| `fetch_era5_pilot.py`, `build_japan_era5_reference_cells.py`, `build_us_clock_controls.py`, `japan_holiday_calendar.py` | Provenance for the committed weather, geography and calendar subsets under `data/pilots/`. |
| `export_pilot_evaluation_observations.py`, `verify_pilot_evaluation_log_masses.py`, `verify_pilot_evaluation_score_totals.py` | M5 only, after the freeze: the common held-out observation file and the independent recomputation of weekly scores. |

The other modules are helpers that these entry points import.

## Tests

```sh
python -m pip install -r python/requirements-demography.txt
python -B -m unittest discover -s python -p 'test_*.py'
```
