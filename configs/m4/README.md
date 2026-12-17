# Provisional M4 same-country fits

These pairs fit location-specific harmonics and zero-lag linear weather on complete 2013–2016 weeks from the three retained locations. The fold names identify the target excluded from training. Will and Torkel decide fold eligibility and approve the final configurations at M4. [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411) · [Approval issue](https://github.com/will-s-hart/rsv-seasonality/issues/108)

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

Use the matching retained tuning export and pass the model directories in the order listed in each score configuration. The [temporal comparison](score-temporal.toml) uses the four-location training and tuning exports.

```sh
julia --startup-file=no --project=environments/pilot-profile \
  scripts/pilot_tuning_score.jl --retained-observations \
  "$DEMOGRAPHY_DIR" "$RETAINED_TRAINING_CSV" "$RETAINED_TUNING_CSV" "$REGIONAL_WEATHER" \
  "$NEW_SCORES" --config configs/m4/score-hold-hokkaido.toml "$HARMONIC_FIT" "$LINEAR_FIT"
```
