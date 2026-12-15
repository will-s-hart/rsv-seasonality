# Scripts

Julia entry points. Run them from the repository root. The model, fitting, scoring and recovery code is Julia; Python is only for data staging and the M5 independent score check ([python/](../python/README.md)).

- Package scripts use `julia --startup-file=no --project=. scripts/<name>.jl`.
- Fitting scripts use the pinned environment: `julia --startup-file=no --project=environments/pilot-profile scripts/<name>.jl`. Its [README](../environments/pilot-profile/README.md) gives the arguments.

## Pilot pipeline (M1–M5)

| Step | Script | Environment |
| --- | --- | --- |
| Fit a model variant to the 2013–2016 training weeks | `pilot_training_fit.jl` (wraps `pilot_training_profile.jl`) | pilot-profile |
| Score saved fits on 2017 | `pilot_tuning_score.jl` | pilot-profile |
| Generate synthetic observations from a saved fit | `pilot_recovery_scenarios.jl`, `pilot_recovery_observations.jl` | pilot-profile |
| Refit the comparators to synthetic replicates | `pilot_recovery_null_refit.jl` | pilot-profile |
| Summarise the recovery grid | `pilot_recovery_grid_summary.jl` | pilot-profile |
| Calibrate both pinned blind models for one same-country target | `pilot_target_calibration.jl` | root |

Each run writes a run record ([results conventions](../results/README.md)).

### Produce a calibrated pair

After joint approval, supply a baseline-screened `--purpose calibration` export from `python/export_pilot_fit_observations.py` and the two fixed blind CSVs with independently published SHA-256 values. Each blind CSV uses the [weekly distribution schema](../notes/pilot/pilot-geographic-holdouts.md#recompute-individual-weekly-log-masses) and contains the released 2013–2016 calibration keys and common complete 2018–2019 evaluation keys. Evaluation rows carry distribution parameters only.

```sh
julia --startup-file=no --project=. scripts/pilot_target_calibration.jl \
    "$TARGET" "$CALIBRATION_CSV" \
    "$BASELINE_BLIND_CSV" "$BASELINE_BLIND_SHA256" \
    "$COMPARISON_BLIND_CSV" "$COMPARISON_BLIND_SHA256" \
    results/pilot_target_calibration/"$RUN_ID"
```

The command checks both blind pins before opening the calibration outcomes. It fits one multiplier per model with fixed dispersion and publishes two evaluation-only distributions and `run.toml` together when both fits succeed. Use `--synthetic` to mark generated inputs.

## Inputs and diagnostics

| Script | Purpose |
| --- | --- |
| `check_setup.jl` | Package load check. Run it after any code or environment change. |
| `build_daily_demography.jl` | Turns annual population and monthly births into daily renewal inputs; `python/stage_first_panel.py` calls it. |
| `check_era5_pilot.jl` | Reads the frozen ERA5 ingestion boxes ([ERA5 pilot](../data/pilots/era5/)). |
| `pilot_weather_directions.jl`, `pilot_pooling_contrast_grid.jl` | Support and contrasts in the pilot training weather. |

## Synthetic experiments (completed)

`synthetic_two_country.jl` and the other `synthetic_*.jl` scripts, with `compare_synthetic_generation_scores.jl`, reproduce the synthetic experiments recorded in [notes/synthetic](../notes/synthetic/). M3 uses the `pilot_recovery_*` scripts instead.

Older diagnostics were removed at the reset and are kept at the [archive tag](../notes/archive.md).
