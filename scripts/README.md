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
| Produce a fixed temporal distribution | `pilot_temporal_predictions.jl` | pilot-profile |
| Produce a fixed same-country blind distribution | `pilot_same_country_predictions.jl` | pilot-profile |
| Test the neural promotion rule on constructed linear responses | [`synthetic_linear_promotion.jl`](synthetic_linear_promotion.jl) ([example](../notes/synthetic/synthetic-linear-promotion.md)) | pilot-profile |
| Calibrate both pinned blind models for one same-country target | `pilot_target_calibration.jl` | root |

Each run writes a run record ([results conventions](../results/README.md)).

### Produce the temporal distributions

After the freeze configurations are tagged, Torkel runs one producer per comparator using the selected, saved 2013–2016 fit. Supply that role's frozen training configuration and the independently published SHA-256 values of the fit's `run.toml` and `parameters.toml`. The training record must pin the exact configuration bytes. Obtain the outcome-free exposure for `--target none` with the [release exporter](../notes/pilot/pilot-geographic-holdouts.md#recorded-exposure-for-target-predictions). Run in a prediction workspace containing the released exposure, demography and regional weather.

```sh
julia --startup-file=no --project=environments/pilot-profile scripts/pilot_temporal_predictions.jl \
    "$FROZEN_TRAINING_CONFIG" "$FIT_DIRECTORY" "$FIT_RUN_SHA256" "$FIT_PARAMETERS_SHA256" \
    "$DEMOGRAPHY_DIR" "$REGIONAL_WEATHER" "$EXPOSURE_CSV" \
    results/pilot_temporal_predictions/"$RUN_ID"
```

The command maps harmonic forcing to the baseline role and linear weather to the comparison role. It uses the fitted opening state, dynamics and reporting scale at each location, and the fitted training-weather reference. It propagates every native day from the opening through the last complete evaluation week. Japan's predicted NB2 mean uses the released number of sentinel sites. US beta-binomial positivity uses the released number of PCR tests. Both likelihoods use their fitted dispersion.

Publish the date and separate SHA-256 values for each role's `run.toml` and `distributions.csv` before the evaluation outcome release. The run record binds the distribution to the role, exposure, frozen recipe and saved fit. Pass these two files and pins to the corresponding blind temporal configuration in the [evaluation scorer](https://github.com/will-s-hart/rsv-seasonality/pull/434). The two prediction runs use the same baseline exposure release.

### Produce the same-country blind distributions

After the freeze configurations are tagged, run one producer per model and held location. Supply the frozen training configuration for that fold and comparator, plus the independently published SHA-256 values of the saved fit's `run.toml` and `parameters.toml`. Set `TARGET` to `JP-01`, `JP-47`, `hhs1` or `hhs5` and use the [outcome-free exposure export](../notes/pilot/pilot-geographic-holdouts.md#recorded-exposure-for-target-predictions) for the same target.

```sh
julia --startup-file=no --project=environments/pilot-profile scripts/pilot_same_country_predictions.jl \
    "$TARGET" "$FROZEN_TRAINING_CONFIG" "$FIT_DIRECTORY" "$FIT_RUN_SHA256" "$FIT_PARAMETERS_SHA256" \
    "$DEMOGRAPHY_DIR" "$REGIONAL_WEATHER" "$EXPOSURE_CSV" \
    results/pilot_same_country_predictions/"$RUN_ID"
```

Hokkaido and Okinawa donate to each other, as do HHS Regions 1 and 5. Both models carry the donor's intercept, opening fractions and reporting scale onto the target's daily demography. Harmonics use the target dates on the fitted calendar phase. Linear weather uses the training reference from the three retained locations. The target's released sentinel-site count or reported PCR tests enter its observation link with the fitted dispersion. The trajectory advances continuously from the native opening through the final evaluation week.

Publish each role's `run.toml` and both CSV digests before the calibration outcome release. Use `distributions.csv`, containing 2013–2016 calibration and 2018–2019 evaluation rows, with the calibration command below. Give `evaluation-distributions.csv` and the same `run.toml` to the appropriate [configured blind scorer](https://github.com/will-s-hart/rsv-seasonality/pull/434) after the evaluation outcome release. Both paths use the same evaluation rows and exact numeric text.

### Produce a calibrated pair

After the freeze is tagged and both blind roles are pinned, use the released baseline-screened `--purpose calibration` export from `python/export_pilot_fit_observations.py`. For each model, supply the fixed blind distribution CSV, its producer TOML and their independently published SHA-256 values. Each blind CSV contains the released 2013–2016 calibration keys and common complete 2018–2019 evaluation keys. Evaluation rows carry only distribution parameters. [Weekly distribution schema](../notes/pilot/pilot-geographic-holdouts.md#recompute-individual-weekly-log-masses)

```sh
julia --startup-file=no --project=. scripts/pilot_target_calibration.jl \
    "$CALIBRATION_CSV" \
    "$BASELINE_BLIND_CSV" "$BASELINE_BLIND_SHA256" \
    "$BASELINE_BLIND_PRODUCER" "$BASELINE_BLIND_PRODUCER_SHA256" \
    "$COMPARISON_BLIND_CSV" "$COMPARISON_BLIND_SHA256" \
    "$COMPARISON_BLIND_PRODUCER" "$COMPARISON_BLIND_PRODUCER_SHA256" \
    results/pilot_target_calibration/"$RUN_ID" --config "$CALIBRATION_CONFIG"
```

Set `CALIBRATION_CONFIG` to the file for the target from the approved freeze tag’s `configs/frozen/` directory. [Frozen calibration configurations](../configs/frozen/README.md#calibrate-the-target-pair) Each gives the target, baseline screen and log multiplier bounds. Japan NB2 requires an interior score root. US beta-binomial searches the closed bounds and uses the configured absolute log-likelihood tolerance. The run record embeds the settings in `run_configuration` and the supplied TOML's SHA-256 in `run_configuration_sha256`. The positional command accepts the target as the first argument and records the resolved defaults.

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
| `pilot_training_weather_support.jl` | Daily temperature and specific-humidity coverage for the four pilot locations. |
| [`pilot_harmonic_starts.jl`](pilot_harmonic_starts.jl) | [M4 synthetic start sensitivity](../reports/2026-12-17_2_torkel_codex.md) in the pilot-profile environment. |

```sh
julia --startup-file=no --project=. scripts/pilot_training_weather_support.jl \
  "$REGIONAL_CSV" results/pilot_training_weather_support/"$RUN_ID"
```

Supply the pinned regional weather CSV. The command writes a run record and
`training_weather_support.csv` for 1 January 2013 through 31 December 2016.
The default cell widths are 2 °C and 1 g/kg. To change them, pass both widths
as positive integers after the output directory. Bin edges are multiples of the
width from zero, with the lower edge included and the upper edge excluded.
The table includes all cells in the occupied grid's rectangular extent,
with counts for each location and country totals in location-days. A cell is
marked as occupied in both countries if each contributes at least one day.
This rule describes weather coverage at the chosen resolution.

## Country contrasts and the shared neural comparator (M6)

The [draft figure](pilot_country_profile_figure.jl) uses the published
aggregate training tables from [#408](https://github.com/will-s-hart/rsv-seasonality/pull/408),
[#410](../reports/2026-12-14_will_pilot_comparator_scores.md),
[#544](https://github.com/will-s-hart/rsv-seasonality/pull/544) and
[#551](https://github.com/will-s-hart/rsv-seasonality/pull/551).
The command needs only the root Julia project and a fresh output directory.
It writes `figure.svg`, the plotted profile and weather summaries in
`contrasts.csv`, and `run.toml` with the transcribed tables and their sources.
The tables use the precision printed in the original reports.

```sh
julia --startup-file=no --project=. scripts/pilot_country_profile_figure.jl \
  results/pilot_country_profile_figure/"$RUN_ID"
```

For full precision, supply the original [#408 shared fit](https://github.com/will-s-hart/rsv-seasonality/pull/408)
(`run.toml`, `locations.csv`), [#551 profile](pilot_fixed_hidden_country_profile.jl)
(`run.toml`, `profile.csv`, `locations.csv`) and [#544 map](pilot_mixed_weather_map.jl)
(`run.toml`, `cells.csv`). The profile and map must use the same mixed weights.
This mode uses the scale-one profile rows for the mixed fit, checks agreement
with the published precision and retains the unrounded inputs in the run record.

```sh
julia --startup-file=no --project=. scripts/pilot_country_profile_figure.jl \
  "$SHARED_FIT" "$FIXED_HIDDEN_PROFILE" "$MIXED_MAP" \
  results/pilot_country_profile_figure/"$RUN_ID"
```

**Draft caption.** Country differences in the fitted RSV weather response,
2013–2016. A compares four fits on the mixed network’s fixed hidden features
with a shared four-unit network that learnt its own features. Zero removes
the country deviation and one restores its fitted value. At each scale the
profile refits the common output weights, local parameters and both dispersions.
Positive gains favour the profile point. B shows the median and full range
of the Japan-to-US weather multiplier ratio across shared 2 °C by 1 g/kg
cells. Each country supplies half the weather weight within each cell.
The second series requires ten location-days per country. The bars describe
variation across weather, with no sampling uncertainty estimated.
C shows how the mixed model’s unpenalised training gain at scale one changes
with the choice of shared comparator. Each Japanese location supplies 207
complete weeks and each US location 208. The comparison uses the saved fits
that met the maximum absolute gradient cutoff of `1e-4`. In the
[restart check](https://github.com/will-s-hart/rsv-seasonality/pull/559),
a shared fit with a lower penalised objective reached the weight limit and
missed that cutoff. The gains describe the selected fits.

**Calculation.** The shared fit’s log likelihood is its penalty minus its
minimised objective. The penalised gain is the shared objective minus the
profile objective. The joint calculations use these published totals to
avoid summing rounded local values. For a fixed hidden response vector
`h`, the two readouts have weights `w + s d` and `w − s d` at scale `s`.
At a common weather pair `x`, relative to the [same reference](#reading-the-maps)
`r`, the log ratio is `2s dᵀ(h(x) − h(r))`. The refitted common weights
cancel. Averaging log ratios in each cell preserves this identity, so each
cell ratio at scale `s` is the scale-one ratio raised to `s`. The same
transformation applies to the extrema and the middle observation of each
odd-sized set of cells. It cannot recover either country's absolute curve.

## Shared climate response and training-weather support (M6)

Use the default [training-weather support export](pilot_training_weather_support.jl)
and the [fitted-response exports](pilot_fitted_weather_response.jl) for the saved
four-location, zero-lag linear and four-unit shared-neural fits (L2 penalty 0.1).
Pass the three producer directories, each containing its CSV and `run.toml`.
The [figure command](pilot_primary_weather_figure.jl) matches the daily weather
pairs across models and checks their cell counts against the support table.

```sh
julia --startup-file=no --project=. scripts/pilot_primary_weather_figure.jl \
  "$SUPPORT_DIR" "$LINEAR_RESPONSE_DIR" "$SHARED_NEURAL_RESPONSE_DIR" \
  results/pilot_primary_weather_figure/"$RUN_ID"
```

The new directory contains `figure.svg` and a `run.toml` with input digests,
producer records and the response scale.

**Draft caption.** A–B count observed location-days in Japan (Hokkaido and
Okinawa) and the United States (HHS Regions 1 and 5) over 2013–2016. Each
location contributes 1,461 days. A country occupies a cell when at least one
of its locations contributes a day. C–D show the mean fitted weather term in
log daily reproduction potential at the observed temperature and specific
humidity pairs. Each observed location-day in a cell receives equal weight
across the pooled panel. The linear fit uses pooled training-standardised
weather, and the neural fit centres its features on the same pooled training
weather. A value of zero is the fit-centred weather contribution, with the
location intercept and susceptible fraction outside this term. All panels
use 2 °C by 1 g/kg cells with lower-inclusive edges. Blank cells have no
observed days for the country in A–B or the pooled panel in C–D. C–D use the
same colour scale and show training-fit point estimates.

## Country-mixed climate response on common weather (M6)

Use the [saved country-mixed fit](../reports/2026-12-14_will_pilot_comparator_scores.md#reproduce-the-table)
(`run.toml` and `parameters.toml`) and the [pinned regional weather CSV](../data/analysis-inputs.toml).
The [map command](pilot_mixed_weather_map.jl) takes a converged all-location training fit at lag zero.
It needs no surveillance file. Choose a new output directory.

```sh
julia --startup-file=no --project=environments/pilot-profile scripts/pilot_mixed_weather_map.jl \
  "$MIXED_FIT_DIRECTORY" "$REGIONAL_WEATHER" results/pilot_mixed_weather_map/"$RUN_ID"
```

- `map.svg` shows the Japanese and US climate multipliers, their ratio and the smaller of the two country counts. Hover over a cell for both counts. Each location supplies its 1,461 local days in 2013–2016. Cells are 2 °C by 1 g/kg, starting at multiples of those widths and including the lower edge. One-country cells show coverage only.
- `cells.csv` gives one row per occupied cell, with the lower edges, counts by location and natural log contrasts. Empty fields indicate no comparison. The colour scale in the first three panels applies the exponential function to the mean log values.
- `run.toml` records the source fit, input digests, settings and exact reference weather pair.

### Reading the maps

For the [daily climate multiplier](../notes/modelling-methodology.md#central-hypothesis-and-estimand),
each curve uses its own value at the **same observed reference point**. Choose the cell with the largest
minimum country count, breaking ties by lower temperature then lower humidity. Within it, choose the
observed point nearest the average of the two country mean coordinates in training-standardised units.
Ties use location order (`JP-01`, `JP-47`, `hhs1`, `hhs5`), then date. Only weather enters this choice.

Within a shared cell, evaluate both curves on every observed pair of temperature and specific humidity.
Subtract each curve's value at the reference point. Average the resulting log multipliers over each
country's location-days separately, then give the two samples equal weight. Panels A and B show
these geometric mean multipliers. Panel C divides A by B. A ratio above one means a larger relative
climate multiplier in the Japanese curve at the same weather.

The [paired comparison](../src/climate_response.jl) separates the difference between curves from
differences in weather *within* a cell. In `cells.csv`, `own_weather_log_ratio` compares the Japanese
curve on Japanese days with the US curve on US days. It equals `paired_log_ratio` plus
`composition_log_difference`. The latter measures the change in the average of the two log curves
between the two weather samples. The last two columns show the paired contrast on each sample separately.

Shared occupancy can rest on a single day or one location per country. It does not establish exact
matches or identify the fitted difference from weekly surveillance. The curves exclude local
intercepts, susceptible depletion and reporting effects. Use the [training likelihood profiles](../notes/modelling-methodology.md#what-the-training-weather-can-identify-in-the-two-feature-ude)
to investigate which differences the observations can resolve.

## Synthetic experiments (completed)

`synthetic_two_country.jl` and the other `synthetic_*.jl` scripts, with `compare_synthetic_generation_scores.jl`, reproduce the synthetic experiments recorded in [notes/synthetic](../notes/synthetic/). M3 uses the `pilot_recovery_*` scripts instead.

Older diagnostics were removed at the reset and are kept at the [archive tag](../notes/archive.md).
