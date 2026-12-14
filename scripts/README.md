# Scripts

Run everything from the repository root. Each script's header gives its arguments. Julia scripts use `julia --startup-file=no --project=. scripts/<name>.jl`; Python scripts use `python3 -B scripts/<name>.py`.

## Model and experiments (Julia)

| Script | Purpose |
| --- | --- |
| `check_setup.jl` | Package load check. Run it after any code or environment change. |
| `build_daily_demography.jl` | Turns annual population and monthly births into the daily inputs for the renewal model. |
| `synthetic_two_country.jl`, `synthetic_*.jl` | Synthetic recovery and sensitivity experiments ([notes](../notes/synthetic/)). |
| `pilot_weather_directions.jl`, `pilot_pooling_contrast_grid.jl` | Diagnostics of the support and contrasts in the pilot training weather. |
| `replay_pilot_spatial_scores.jl`, `compare_synthetic_generation_scores.jl`, `export_synthetic_us_opening_grid.jl`, `resample_synthetic_pcr_opening_weeks.jl` | Older diagnostics. |

The fitting entry point for the pilot lands with milestone M1 ([plan](../notes/analysis-plan.md#m1-fitting-pipeline-on-main)).

## Pilot input staging and checks (Python)

| Script | Purpose |
| --- | --- |
| `stage_first_panel.py`, `stage_first_panel_weather.py` | Build the four-location weekly, demography and weather bundle from the pinned sources. |
| `export_weekly_observations.py`, `export_pilot_fit_observations.py` | Weekly observation exports, and the fitting and tuning files by fold. |
| `check_analysis_inputs.py` | Inventories and verifies the pinned inputs; `verify-pilot` checks a staged bundle. One check is enough ([data README](../data/README.md)). |
| `export_pilot_evaluation_observations.py`, `verify_pilot_evaluation_log_masses.py`, `verify_pilot_evaluation_score_totals.py` | The common held-out observation file and independent recomputation of weekly scores, for M5 only. |
| `stage_japan_natality.py`, `stage_us_natality.py`, `demographic_sources.py`, `japan_population.py` | Demographic staging. |
| `fetch_era5_pilot.py`, `build_japan_era5_reference_cells.py`, `build_us_clock_controls.py` | Weather acquisition and spatial weights. |

## Audit records (Python)

The scripts named `audit_*`, `check_*`, `compare_*`, `summarize_*` and `verify_*` (other than those listed above) reproduce completed audits and receiving checks. They are records, not a toolkit to extend. Under [R1 and R3](../notes/decisions.md#reset-14-december-2026), don't add new ones unless a current milestone needs it. Their fixtures run in CI:

```sh
python -B -m unittest discover -s scripts -p 'test_*.py'
```
