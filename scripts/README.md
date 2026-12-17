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
| Compare shared, country-mixed and local neural responses in a synthetic recovery study | [`synthetic_neural_pooling.jl`](synthetic_neural_pooling.jl) | pilot-profile |
| Calibrate both pinned blind models for one same-country target | `pilot_target_calibration.jl` | root |

Each run writes a run record ([results conventions](../results/README.md)).

### Compare neural pooling on synthetic observations

Run `scripts/synthetic_neural_pooling.jl OUTPUT SCENARIO FIRST LAST` in the fitting environment with four threads. Choose `shared`, `country` or `local` for the generating response and an inclusive draw range within 1–10. Each draw fits all three alternatives and writes `locations.csv`, `contrasts.csv` and `run.toml` under `OUTPUT/SCENARIO/DRAW`. The local networks share only the training weather reference and the observation dispersion within each country. The contrast table compares the four fitted curves at the same training points with nearby weather in every location. Use complete draws with `qualified = true` for comparisons.

The default uses constructed weather. An optional final argument supplies the [pinned regional weather](../data/analysis-inputs.toml) in its place. Both versions use illustrative demography, fixed exposures and simulated counts. [Design and results](../reports/2026-12-17_3_torkel_codex.md)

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

The four provisional configurations cover [Hokkaido](../configs/m4/calibration-hokkaido.toml), [Okinawa](../configs/m4/calibration-okinawa.toml), [HHS Region 1](../configs/m4/calibration-hhs1.toml) and [HHS Region 5](../configs/m4/calibration-hhs5.toml). Each gives the target, baseline screen and log multiplier bounds. Japan NB2 requires an interior score root. US beta-binomial searches the closed bounds and uses the configured absolute log-likelihood tolerance. The run record embeds the settings in `run_configuration` and the supplied TOML's SHA-256 in `run_configuration_sha256`. The positional command accepts the target as the first argument and records the resolved defaults.

The command checks both blind producer records and distribution pins before opening calibration observations. Each record gives `target`, `weekly_sha256`, `prediction_exposure_sha256` and `prediction_sha256`. The last field pins the full blind CSV with calibration and evaluation weeks. For a configured run, each producer must declare the `role` matching its `baseline` or `comparison` argument position and the `screen` in the TOML. The positional command accepts older records that omit these fields and checks either field when present.

A configured run also requires `evaluation_score_inputs_sha256` to pin the separate evaluation-only CSV used for blind scoring. Use the original header and evaluation field text, sort by `week_start`, and end every line with LF. The command reconstructs those bytes from the full CSV and checks both producer pins. A positional run checks the evaluation digest when supplied. Use `--synthetic` with synthetic inputs and mark both producer records with `synthetic = true`.

Both fits must succeed before the command publishes the pair. Each fit changes one multiplier while holding the dispersion fixed. Exact evaluation boundaries are allowed. A decimal that falls outside the supported float range or rounds to a different boundary stops calibration.

Each role in the pair's `run.toml` records the original evaluation slice digest as `blind_evaluation_score_inputs_sha256` and the adjusted evaluation CSV digest as `evaluation_score_inputs_sha256`. Publish the pair record digest and the digests of the two producer TOMLs and their adjusted CSVs before the evaluation outcome release. Each `<role>-producer.toml` pins the pair record and the matching evaluation-only `<role>-distributions.csv`. Give the scorer those two files and their published digests for the same role and the `baseline` screen. [Evaluation scorer](https://github.com/will-s-hart/rsv-seasonality/pull/420)

## Inputs and diagnostics

| Script | Purpose |
| --- | --- |
| `check_setup.jl` | Package load check. Run it after any code or environment change. |
| `build_daily_demography.jl` | Turns annual population and monthly births into daily renewal inputs; `python/stage_first_panel.py` calls it. |
| `check_era5_pilot.jl` | Reads the frozen ERA5 ingestion boxes ([ERA5 pilot](../data/pilots/era5/)). |
| `pilot_weather_directions.jl`, `pilot_pooling_contrast_grid.jl` | Support and contrasts in the pilot training weather. |

## Earlier synthetic experiments

`synthetic_two_country.jl` and the other `synthetic_*.jl` scripts, with `compare_synthetic_generation_scores.jl`, reproduce the synthetic experiments recorded in [notes/synthetic](../notes/synthetic/). The primary M3 runs use `pilot_recovery_*`. The [neural pooling sensitivity](#compare-neural-pooling-on-synthetic-observations) uses the same fitter and recovery scores.

Older diagnostics were removed at the reset and are kept at the [archive tag](../notes/archive.md).
