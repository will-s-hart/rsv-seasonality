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

After joint approval, supply a baseline-screened `--purpose calibration` export from `python/export_pilot_fit_observations.py`. For each model, supply the fixed blind distribution CSV, its producer TOML and their independently published SHA-256 values. Each blind CSV contains the released 2013–2016 calibration keys and common complete 2018–2019 evaluation keys. Evaluation rows carry only distribution parameters. [Weekly distribution schema](../notes/pilot/pilot-geographic-holdouts.md#recompute-individual-weekly-log-masses)

```sh
julia --startup-file=no --project=. scripts/pilot_target_calibration.jl \
    "$CALIBRATION_CSV" \
    "$BASELINE_BLIND_CSV" "$BASELINE_BLIND_SHA256" \
    "$BASELINE_BLIND_PRODUCER" "$BASELINE_BLIND_PRODUCER_SHA256" \
    "$COMPARISON_BLIND_CSV" "$COMPARISON_BLIND_SHA256" \
    "$COMPARISON_BLIND_PRODUCER" "$COMPARISON_BLIND_PRODUCER_SHA256" \
    results/pilot_target_calibration/"$RUN_ID" --config "$CALIBRATION_CONFIG"
```

Each calibration configuration sets the target, baseline screen, log multiplier bounds and US beta-binomial objective tolerance. Japan NB2 uses the configured bounds and still requires an interior score root. The run record embeds the settings in `run_configuration` and the supplied TOML's SHA-256 in `run_configuration_sha256`. The positional command also accepts the target as the first argument with no `--config` and records the resolved defaults. [Provisional calibration and scoring configurations](../configs/m4/evaluation.md)

Each blind producer TOML specifies `target`, `weekly_sha256` and `prediction_exposure_sha256`. It carries two distribution pins for its model. `prediction_sha256` pins the complete blind CSV of training and evaluation weeks. `evaluation_score_inputs_sha256` pins the evaluation-only CSV passed to the blind scorer. To produce the evaluation-only CSV, use the same header, sort complete evaluation rows by `week_start`, preserve each comma-separated field as written, and use LF after the header and every row, including the last. Use the same producer TOML and its published digest for both commands. The calibration command compares the pinned slice to the evaluation rows of the complete CSV before it opens calibration outcomes. Use `--synthetic` with synthetic inputs and mark both blind producer records with `synthetic = true`.

Both fits must succeed before the command publishes the pair. Each fit changes one multiplier while holding the dispersion fixed. Exact evaluation boundaries are allowed. A decimal that falls outside the supported float range or rounds to a different boundary stops calibration.

Publish the digest of the pair's `run.toml` and the digests of the two producer TOMLs and their adjusted CSVs before the evaluation outcome release. Each `<role>-producer.toml` pins the pair record and the matching evaluation-only `<role>-distributions.csv`. Give the scorer those two files and their published digests for the same role and the `baseline` screen. [Evaluation scorer](https://github.com/will-s-hart/rsv-seasonality/pull/420)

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
