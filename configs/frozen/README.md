# M4 pilot freeze configuration candidate

This directory stages the settings for the temporal comparison and four same-country folds. Will and Torkel approved the M4 proposal at `b04ea3b` and recorded the ten fit pins on 20 December. Both cross-country folds are unavailable, so no fold uses the Japan-donor harmonic fit. Will tags this set as `pilot-freeze`, and M5 runs it unchanged. [Approved proposal](https://github.com/will-s-hart/rsv-seasonality/blob/b04ea3b5a69f333cf15bdcf57c4542ca49f30d33/notes/decisions.md#pilot-freeze-m4-proposal-15-december-2026) · [Approval in #108](https://github.com/will-s-hart/rsv-seasonality/issues/108#issuecomment-7769698502) · [Fit pins](https://github.com/will-s-hart/rsv-seasonality/issues/108#issuecomment-7891441653) · [Pilot freeze](../../notes/decisions.md#pilot-freeze)

The snapshot contains 10 training configurations, five 2017 tuning pairs, four target calibration configurations and 18 evaluation scoring roles. The baseline role uses harmonics and the comparison role uses zero-lag linear weather. Each tuning file resolves its two training files relative to this directory. The TOMLs preserve the reviewed `configs/m4` bytes, including comments, so their digests and recorded settings carry over unchanged.

| Fold and target | Fit filename suffix and 2017 score pair | Same-country donor and calibration | Evaluation score configurations |
| --- | --- | --- | --- |
| Temporal (`none`) | [`temporal`](score-temporal.toml) | — | [Blind baseline](score-temporal-baseline.toml) / [blind comparison](score-temporal-comparison.toml) |
| Hokkaido (`JP-01`) | [`hold-hokkaido`](score-hold-hokkaido.toml) | Okinawa · [Calibration](calibration-hokkaido.toml) | `score-hold-hokkaido-{blind,calibrated}-{baseline,comparison}.toml` |
| Okinawa (`JP-47`) | [`hold-okinawa`](score-hold-okinawa.toml) | Hokkaido · [Calibration](calibration-okinawa.toml) | `score-hold-okinawa-{blind,calibrated}-{baseline,comparison}.toml` |
| HHS Region 1 (`hhs1`) | [`hold-hhs1`](score-hold-hhs1.toml) | Region 5 · [Calibration](calibration-hhs1.toml) | `score-hold-hhs1-{blind,calibrated}-{baseline,comparison}.toml` |
| HHS Region 5 (`hhs5`) | [`hold-hhs5`](score-hold-hhs5.toml) | Region 1 · [Calibration](calibration-hhs5.toml) | `score-hold-hhs5-{blind,calibrated}-{baseline,comparison}.toml` |

## Merge and tag the configuration set

The fixed-distribution scorer, configured score entry point and calibration binding are on `main`. The approved proposal is merged, and Will and Torkel recorded the selected `run.toml` and `parameters.toml` SHA-256 values for each fold and role in the M4 tracking issue. Will tags the commit that merges the freeze addendum as `pilot-freeze`. Use the tagged configuration files unchanged for M5. [Scorer #420](https://github.com/will-s-hart/rsv-seasonality/pull/420) · [Configured scorer #434](https://github.com/will-s-hart/rsv-seasonality/pull/434) · [Freeze proposal #411](https://github.com/will-s-hart/rsv-seasonality/pull/411) · [M4 tracking #108](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Calibration binding #438](https://github.com/will-s-hart/rsv-seasonality/pull/438)

## Select the fits and pin blind distributions

Use the saved all-location fits for the temporal comparison. Each geographic pair fits all three retained locations on isolated baseline-screened 2013–2016 training exports. Use Japan NB2 with a sentinel-site offset, US beta-binomial PCR, lag zero and an opening prehistory cap of 0.02. Use 24 starts for temporal, Hokkaido-held and HHS Region 5-held harmonics, and eight starts for every other fit. The 2017 check compares harmonics first and linear second on the same retained weeks. [Isolated export commands](../../notes/pilot/pilot-geographic-holdouts.md#observation-files-for-fitting-and-tuning)

The configurations specify the fit recipes. The selected saved `run.toml` and `parameters.toml` for each fold and role are the #432 records whose SHA-256 values are [pinned in #108](https://github.com/will-s-hart/rsv-seasonality/issues/108#issuecomment-7891441653). They have matching configuration digests and maximum absolute gradients below `1e-4`. The tuning records list both fit digests under `fits` in role order. Report the spread of the best three objectives from `start_diagnostics` with each selected gradient. Rerunning a recipe creates a new run record. [Fit records and reproduction](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [Candidate digests](https://github.com/will-s-hart/rsv-seasonality/pull/437)

The pinned fits, copied from the [#108 record](https://github.com/will-s-hart/rsv-seasonality/issues/108#issuecomment-7891441653) so the tag carries them. The baseline role is harmonics and the comparison role is linear weather.

| Fold | Role | `run.toml` SHA-256 | `parameters.toml` SHA-256 |
| --- | --- | --- | --- |
| temporal | baseline | `a746091ac8ac5f7a9638fc25c4a013cacbfde2851b7186386d4823cb96099adc` | `9da07a3a05105c14a56d8f14a0789e9aba3c8bf6fa6a5deace181d374dabc3a2` |
| temporal | comparison | `62b47a0487a01424f3b0e05eb99fae4dfdca8c1ed6abe520361b19781ffda28d` | `9224e28d1494da122950a0fb9b546323d288bed4114ffb7a9856461c9ca19821` |
| hold-hokkaido | baseline | `8f2f51e0f2b1530b623de965d203e9d2e5f6e05e89deb63d5aabb5db2f8c3ba9` | `6fb7b7cbf7826672548f33c357893950de5b5bb2663c360716309637096084f7` |
| hold-hokkaido | comparison | `992b8e7ce30b7656d056030028963b8524cf8625a8bbfd507a54dcb8176f06e5` | `4e8683b43d88a4927c4826adc2a2024a4ca393071a9e31385672f254c7a6ecee` |
| hold-okinawa | baseline | `0a07d7b6f85e295fbfd43e5fe343d958841f97148d7f972738d9f3494da737ec` | `3d245ef29415465124faae0bba90171f45b3782d0475a8417f4a1c69111c8fc3` |
| hold-okinawa | comparison | `628d073d96d51ccafe4d07d3dcfbc952dc64341211d77f0723ceac315011da12` | `92b99f00784cb1f976fcf20628c1a6db9a8570a8e5487b1f7c4237ff90dfda6a` |
| hold-hhs1 | baseline | `d19d753be97a8f5c7d697a2ec8984ee6ec20ad2201b613a0526dde84c1ced236` | `88c8210cd31d593f7cf045bccfde05e07842db71aceb9235c77c766a04be5184` |
| hold-hhs1 | comparison | `c8e4c31a620c612679e13612562a4e8258d48fe32d19c6b051a8d1d81150054c` | `8e973eefa09cee6fd01d0908849bc9ee862b25eb15b6f35db757937152835d98` |
| hold-hhs5 | baseline | `8d677ebabe41f94787d504e50d3dc0139ecfa7842fe3a4c6cc9782844d2a523d` | `a171dac51f97c5f7b3d55e0acd13f885c8760bac7a50ab85ef30c2b473e1dba2` |
| hold-hhs5 | comparison | `50300ff3375e3352339bdf74b7d93e104c003aa9b1792ce9380425d2d2b1fb86` | `98dcd59bc3a0fa138336391533f8aae9e73ab715ad7f166652f9420a394f9a6f` |

For a retained fit, set `FOLD` to the filename suffix above and supply only the matching training and tuning exports, the daily demography inputs and the pinned regional weather. This example uses Julia 1.12.6 and new output directories. Use the same two role directories in the 2017 scoring command.

```sh
FROZEN=configs/frozen
for model in harmonic linear; do
  julia --startup-file=no --threads=1 --project=environments/pilot-profile \
    scripts/pilot_training_fit.jl --retained-observations \
    "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$REGIONAL_WEATHER" "$FIT_OUTPUT/$model" \
    --config "$FROZEN/$model-$FOLD.toml" || exit 1
done
julia --startup-file=no --threads=1 --project=environments/pilot-profile \
  scripts/pilot_tuning_score.jl --retained-observations \
  "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" "$TUNING_OUTPUT" \
  --config "$FROZEN/score-$FOLD.toml" "$FIT_OUTPUT/harmonic" "$FIT_OUTPUT/linear"
```

Will's side produces both blind distributions ([D12](../../notes/decisions.md#m5-production-on-wills-side-22-december-2026)) from the pinned fits, outcome-free target exposures, weather and demography. For a same-country fold use the named donor's intercept, opening fractions, reporting scale and dispersion. Keep the fitted calendar phase and the fold's retained weather reference. Supply a dated producer TOML for each role with `target`, `role`, `screen = "baseline"`, `weekly_sha256`, `prediction_exposure_sha256`, producing code, fit pins and distribution digests. [Donor and opening-state rules](../../notes/modelling-methodology.md#proposed-target-transmission-intercept-and-opening-state) · [Outcome-free exposure export](../../notes/pilot/pilot-geographic-holdouts.md#recorded-exposure-for-target-predictions) · [Distribution schema](../../notes/pilot/pilot-geographic-holdouts.md#recompute-individual-weekly-log-masses)

| Fold | Blind delivery per role |
| --- | --- |
| Temporal | One evaluation-only weekly distribution CSV. Pin it in `prediction_sha256`, or give its exact digest in `evaluation_score_inputs_sha256` if the producer also has another prediction artifact. |
| Same-country | One full distribution CSV on complete calibration and evaluation weeks, pinned in `prediction_sha256`, plus a separate evaluation-only CSV pinned in `evaluation_score_inputs_sha256`. Keep the header and exact field text from the full file, order the slice by native week and write LF line endings so calibration can reconstruct the pinned slice. |

The temporal and same-country producers are on `main`. Will's side runs them. Target calibration outcomes are released after both weekly distributions and role records are on `main`. [Temporal producer](../../scripts/README.md#produce-the-temporal-distributions) · [Same-country producer](../../scripts/README.md#produce-the-same-country-blind-distributions)

## Calibrate the target pair

After both blind roles are pinned, Will supplies the `--purpose calibration --screen baseline` export for a same-country target. Set `CALIBRATION_CONFIG` to the matching file in the table and pass each role's full blind CSV, its independently published SHA-256, and the independently pinned producer TOML. Use a fresh output directory. [Calibration observation exporter](../../python/export_pilot_fit_observations.py)

```sh
julia --startup-file=no --project=. scripts/pilot_target_calibration.jl \
  "$CALIBRATION_CSV" \
  "$BASELINE_BLIND_CSV" "$BASELINE_BLIND_SHA256" "$BASELINE_PRODUCER" "$BASELINE_PRODUCER_SHA256" \
  "$COMPARISON_BLIND_CSV" "$COMPARISON_BLIND_SHA256" "$COMPARISON_PRODUCER" "$COMPARISON_PRODUCER_SHA256" \
  "$CALIBRATION_OUTPUT" --config "$CALIBRATION_CONFIG"
```

The command changes one reporting multiplier per role and keeps the fitted dispersion. Pin the output `run.toml` and each role's `<role>-producer.toml` and `<role>-distributions.csv` before evaluation outcomes are released. If either multiplier is unavailable, record the calibrated pair as unavailable and carry forward the blind pair. [Calibration inputs and outputs](../../scripts/README.md#produce-a-calibrated-pair)

## Score the released outcomes

Will releases evaluation observations after the blind and eligible calibrated distributions are pinned. Use the same baseline-screened observation CSV for both roles in a fold. Set `SCORE_CONFIG` to the matching fold, mode and role above. For blind runs use the original producer record and evaluation-only distributions. For calibrated runs use the adjusted per-role files from the calibration output. [Evaluation observation exporter](../../python/export_pilot_evaluation_observations.py)

```sh
julia --startup-file=no --project=. scripts/pilot_evaluation_score.jl \
  --config "$SCORE_CONFIG" "$PRODUCER" "$PRODUCER_SHA256" \
  "$EVALUATION_DISTRIBUTIONS" "$EVALUATION_DISTRIBUTIONS_SHA256" \
  "$EVALUATION_OBSERVATIONS" "$EVALUATION_OBSERVATIONS_SHA256" "$SCORE_OUTPUT"
```

Pass each role's pinned scorer record, distribution CSV and `weekly-scores.csv` to the independent reviewer for the two per-role log-mass recomputations. Use the paired reporting command to generate the location rows for each fold and mode, including exposure, week counts and midpoint-year subtotals. [Paired report command](../../notes/pilot/pilot-geographic-holdouts.md#report-paired-scores-by-fold-and-location) · [Independent recomputation](../../notes/pilot/pilot-geographic-holdouts.md#recompute-individual-weekly-log-masses)
