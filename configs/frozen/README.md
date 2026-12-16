# M4 pilot freeze configuration candidate

This directory snapshots the settings for the temporal comparison and four same-country folds from the [approved proposal](https://github.com/will-s-hart/rsv-seasonality/blob/b04ea3b5a69f333cf15bdcf57c4542ca49f30d33/notes/decisions.md#pilot-freeze-m4-proposal-15-december-2026). Will recorded joint approval in [#108](https://github.com/will-s-hart/rsv-seasonality/issues/108#issuecomment-7769698502). Use this set for M5 once the freeze proposal and configuration dependencies are on main and Will tags the committed set. Cross-country folds remain pending their target observation rules.

The snapshot contains 10 training configurations, five 2017 tuning pairs, four target calibration configurations and 18 evaluation scoring roles. The baseline role uses harmonics and the comparison role uses zero-lag linear weather. Each tuning file resolves its two training files relative to this directory. The TOMLs preserve the reviewed `configs/m4` bytes, including comments, so their digests and recorded settings carry over unchanged.

| Fold | Training and 2017 score pair | Target calibration | Evaluation score configurations |
| --- | --- | --- | --- |
| Temporal | [All four locations](score-temporal.toml) | — | [Blind baseline](score-temporal-baseline.toml) / [blind comparison](score-temporal-comparison.toml) |
| Hokkaido | [Retain Okinawa and both US regions](score-hold-hokkaido.toml) | [Hokkaido](calibration-hokkaido.toml) | `score-hold-hokkaido-{blind,calibrated}-{baseline,comparison}.toml` |
| Okinawa | [Retain Hokkaido and both US regions](score-hold-okinawa.toml) | [Okinawa](calibration-okinawa.toml) | `score-hold-okinawa-{blind,calibrated}-{baseline,comparison}.toml` |
| HHS Region 1 | [Retain both Japan locations and Region 5](score-hold-hhs1.toml) | [Region 1](calibration-hhs1.toml) | `score-hold-hhs1-{blind,calibrated}-{baseline,comparison}.toml` |
| HHS Region 5 | [Retain both Japan locations and Region 1](score-hold-hhs5.toml) | [Region 5](calibration-hhs5.toml) | `score-hold-hhs5-{blind,calibrated}-{baseline,comparison}.toml` |

## Integration and release

The snapshot is stacked on the [M4 integration candidate](https://github.com/will-s-hart/rsv-seasonality/tree/94b6c97404f6aa43315fafde9c350d214352db31). Carry the configuration commit onto main after [the proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411), [tuning](https://github.com/will-s-hart/rsv-seasonality/pull/432), [calibration](https://github.com/will-s-hart/rsv-seasonality/pull/433), [scoring](https://github.com/will-s-hart/rsv-seasonality/pull/420) and [configured evaluation](https://github.com/will-s-hart/rsv-seasonality/pull/434) are integrated. The candidate also includes follow-ups for [binding calibration to the blind evaluation slice](https://github.com/will-s-hart/rsv-seasonality/commit/2fdafa906145bec71521de3b3fc2a53932746339) and [paired reporting](https://github.com/will-s-hart/rsv-seasonality/commit/97a0db561637b821418b38b9b9ed68206aff68bd). The [synthetic recovery configurations](https://github.com/will-s-hart/rsv-seasonality/pull/435) reproduce M3 results.

After Will tags the configuration set, Torkel pins both blind distributions for each eligible fold. Will follows the approved release order for calibration and evaluation, using the matching configuration here for each role. [Fit and tune commands](../m4/README.md) · [Evaluation input and scoring commands](../../notes/pilot/pilot-geographic-holdouts.md#score-pinned-weekly-distributions)
