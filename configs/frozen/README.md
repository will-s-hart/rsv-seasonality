# M4 pilot freeze configuration candidate

This directory stages the settings for the temporal comparison and four same-country folds. Will recorded joint approval of the M4 proposal at `b04ea3b`. Cross-country folds await their target observation rules, and the Japan-donor harmonic fit requires resolution of its gradient before use. [Approved proposal](https://github.com/will-s-hart/rsv-seasonality/blob/b04ea3b5a69f333cf15bdcf57c4542ca49f30d33/notes/decisions.md#pilot-freeze-m4-proposal-15-december-2026) · [Approval in #108](https://github.com/will-s-hart/rsv-seasonality/issues/108#issuecomment-7769698502)

The snapshot contains 10 training configurations, five 2017 tuning pairs, four target calibration configurations and 18 evaluation scoring roles. The baseline role uses harmonics and the comparison role uses zero-lag linear weather. Each tuning file resolves its two training files relative to this directory. The TOMLs preserve the reviewed `configs/m4` bytes, including comments, so their digests and recorded settings carry over unchanged.

| Fold | Training and 2017 score pair | Target calibration | Evaluation score configurations |
| --- | --- | --- | --- |
| Temporal | [All four locations](score-temporal.toml) | — | [Blind baseline](score-temporal-baseline.toml) / [blind comparison](score-temporal-comparison.toml) |
| Hokkaido | [Retain Okinawa and both US regions](score-hold-hokkaido.toml) | [Hokkaido](calibration-hokkaido.toml) | `score-hold-hokkaido-{blind,calibrated}-{baseline,comparison}.toml` |
| Okinawa | [Retain Hokkaido and both US regions](score-hold-okinawa.toml) | [Okinawa](calibration-okinawa.toml) | `score-hold-okinawa-{blind,calibrated}-{baseline,comparison}.toml` |
| HHS Region 1 | [Retain both Japan locations and Region 5](score-hold-hhs1.toml) | [Region 1](calibration-hhs1.toml) | `score-hold-hhs1-{blind,calibrated}-{baseline,comparison}.toml` |
| HHS Region 5 | [Retain both Japan locations and Region 1](score-hold-hhs5.toml) | [Region 5](calibration-hhs5.toml) | `score-hold-hhs5-{blind,calibrated}-{baseline,comparison}.toml` |

## Integration and release

The fitting, tuning and target calibration commands are on `main`. [Fitting #431](https://github.com/will-s-hart/rsv-seasonality/pull/431) · [Tuning #432](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [Calibration #433](https://github.com/will-s-hart/rsv-seasonality/pull/433)

This configuration set is stacked on the configured scorer. Retarget it to `main` once the scorer stack merges, and merge the approved proposal before releasing the configuration set. Will tags the committed set once the dependencies are ready. [Scorer #420](https://github.com/will-s-hart/rsv-seasonality/pull/420) · [Configured scorer #434](https://github.com/will-s-hart/rsv-seasonality/pull/434) · [Freeze proposal #411](https://github.com/will-s-hart/rsv-seasonality/pull/411)

After Will tags the configuration set, Torkel pins both blind distributions for each eligible fold. Will follows the approved release order for calibration and evaluation, using the matching configuration here for each role. [Fit and tune commands](https://github.com/will-s-hart/rsv-seasonality/blob/c0cc774696f81f3d8468012998663556509d26ca/configs/m4/README.md) · [Evaluation input and scoring commands](../../notes/pilot/pilot-geographic-holdouts.md#score-pinned-weekly-distributions)
