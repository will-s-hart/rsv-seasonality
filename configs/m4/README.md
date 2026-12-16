# Provisional M4 pilot configurations

This candidate brings the training, tuning, recovery, calibration and scoring settings together for review. Will and Torkel decide fold eligibility and approve the final configuration set for M5. The candidate proposes recording both country holdouts as unavailable until the owners specify eligible target observation rules. [Freeze proposal](../../notes/decisions.md#pilot-freeze-m4-proposal-15-december-2026) · [Approval issue](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The candidate integrates the current review branches. Review and merge each dependency through its own pull request before preparing the approved configuration set.

| Stage | Review and dependency |
| --- | --- |
| Freeze proposal and eligibility | [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411) and [cross-country eligibility follow-up](https://github.com/will-s-hart/rsv-seasonality/compare/will/m4-pilot-freeze-proposal...will/m4-cross-country-observation-eligibility) |
| Fit and tune | [Training configuration on main](https://github.com/will-s-hart/rsv-seasonality/pull/431) and [configured tuning](https://github.com/will-s-hart/rsv-seasonality/pull/432) |
| Recovery | [Configured generation and refits](https://github.com/will-s-hart/rsv-seasonality/pull/435) |
| Target calibration | [Calibration configuration](https://github.com/will-s-hart/rsv-seasonality/pull/433) and [blind distribution slice follow-up](https://github.com/will-s-hart/rsv-seasonality/compare/will/m4-pilot-calibration-config...will/m4-calibration-evaluation-slice) |
| Evaluation scoring | [Fixed-distribution scorer](https://github.com/will-s-hart/rsv-seasonality/pull/420), [configured evaluation](https://github.com/will-s-hart/rsv-seasonality/pull/434) and [paired score reporting follow-up](https://github.com/will-s-hart/rsv-seasonality/compare/will/m4-configured-evaluation...will/m5-configured-score-totals-handoff) |

## Fit and tune

These pairs fit location-specific harmonics and zero-lag linear weather on complete 2013–2016 weeks. The fold names identify the target excluded from training. The [temporal fit pair](score-temporal.toml) retains all four locations.

| Held location | Retained locations | Harmonics | Linear weather | 2017 comparison |
| --- | --- | --- | --- | --- |
| Hokkaido (`JP-01`) | `JP-47`, `hhs1`, `hhs5` | [24 starts](harmonic-hold-hokkaido.toml) | [8 starts](linear-hold-hokkaido.toml) | [Score pair](score-hold-hokkaido.toml) |
| Okinawa (`JP-47`) | `JP-01`, `hhs1`, `hhs5` | [8 starts](harmonic-hold-okinawa.toml) | [8 starts](linear-hold-okinawa.toml) | [Score pair](score-hold-okinawa.toml) |
| HHS Region 1 (`hhs1`) | `JP-01`, `JP-47`, `hhs5` | [8 starts](harmonic-hold-hhs1.toml) | [8 starts](linear-hold-hhs1.toml) | [Score pair](score-hold-hhs1.toml) |
| HHS Region 5 (`hhs5`) | `JP-01`, `JP-47`, `hhs1` | [24 starts](harmonic-hold-hhs5.toml) | [8 starts](linear-hold-hhs5.toml) | [Score pair](score-hold-hhs5.toml) |

All configurations use the baseline screen, Japan NB2 with the sentinel-site offset, US beta-binomial PCR, an opening prehistory cap of 0.02, seed `20261209`, and 1,000 maximum iterations. Supply the retained training export for the held location named in the configuration. [Isolated input instructions](../../environments/pilot-profile/README.md#use-isolated-retained-observations) · [Retained-fold results](../../reports/2026-12-15_will_pilot_retained_fold_fits.md)

```sh
julia --startup-file=no --project=environments/pilot-profile \
  scripts/pilot_training_fit.jl --retained-observations \
  "$DEMOGRAPHY_DIR" "$RETAINED_TRAINING_CSV" "$REGIONAL_WEATHER" "$NEW_OUTPUT" \
  --config configs/m4/harmonic-hold-hokkaido.toml
```

Use the matching retained tuning export and pass the model directories in the order listed in each score configuration.

```sh
julia --startup-file=no --project=environments/pilot-profile \
  scripts/pilot_tuning_score.jl --retained-observations \
  "$DEMOGRAPHY_DIR" "$RETAINED_TRAINING_CSV" "$RETAINED_TUNING_CSV" "$REGIONAL_WEATHER" \
  "$NEW_SCORES" --config configs/m4/score-hold-hokkaido.toml "$HARMONIC_FIT" "$LINEAR_FIT"
```

## Reproduce synthetic recovery

Use the isolated four-location inputs and the saved training fit appropriate to the scenario. The scenario files pin the [harmonic null](recovery-harmonic-scenario.toml), [Japan reporting shift](recovery-reporting-shift-scenario.toml) and [shared-neural positive control](recovery-shared-teacher-scenario.toml). Refit the simple pair and neural settings on the matching draws. [Refit commands and settings](../../environments/pilot-profile/README.md#generate-and-refit-synthetic-recovery-draws)

## Calibrate and score after approval

Use the [evaluation configuration index](evaluation.md) for the blind temporal pair and each single-location fold's calibration and two score pairs. Torkel supplies the pinned blind predictions first. Will supplies eligible target calibration outcomes and publishes the adjusted predictions before releasing evaluation outcomes. Run the scorer for each role on the same released observations, and use those weekly inputs for independent score recomputation. [Proposed access order](../../notes/decisions.md#pilot-freeze-m4-proposal-15-december-2026)
