# Provisional pilot calibration and evaluation settings

The baseline role is the location-specific harmonics model. The comparison role is the zero-lag linear weather model. Both use the baseline screen. The temporal comparison uses all four locations. The four single-location folds each have a same-country donor and a proposed blind and calibrated comparison. Cross-country eligibility awaits the target observation rules and the joint freeze. [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411) · [Approval issue](https://github.com/will-s-hart/rsv-seasonality/issues/108)

| Target | Paired calibration | Blind baseline / comparison | Calibrated baseline / comparison |
| --- | --- | --- | --- |
| Temporal (`none`) | — | [Harmonics](score-temporal-baseline.toml) / [Linear](score-temporal-comparison.toml) | — |
| Hokkaido (`JP-01`) | [Calibration](calibration-hokkaido.toml) | [Harmonics](score-hold-hokkaido-blind-baseline.toml) / [Linear](score-hold-hokkaido-blind-comparison.toml) | [Harmonics](score-hold-hokkaido-calibrated-baseline.toml) / [Linear](score-hold-hokkaido-calibrated-comparison.toml) |
| Okinawa (`JP-47`) | [Calibration](calibration-okinawa.toml) | [Harmonics](score-hold-okinawa-blind-baseline.toml) / [Linear](score-hold-okinawa-blind-comparison.toml) | [Harmonics](score-hold-okinawa-calibrated-baseline.toml) / [Linear](score-hold-okinawa-calibrated-comparison.toml) |
| HHS Region 1 (`hhs1`) | [Calibration](calibration-hhs1.toml) | [Harmonics](score-hold-hhs1-blind-baseline.toml) / [Linear](score-hold-hhs1-blind-comparison.toml) | [Harmonics](score-hold-hhs1-calibrated-baseline.toml) / [Linear](score-hold-hhs1-calibrated-comparison.toml) |
| HHS Region 5 (`hhs5`) | [Calibration](calibration-hhs5.toml) | [Harmonics](score-hold-hhs5-blind-baseline.toml) / [Linear](score-hold-hhs5-blind-comparison.toml) | [Harmonics](score-hold-hhs5-calibrated-baseline.toml) / [Linear](score-hold-hhs5-calibrated-comparison.toml) |

After approval, obtain the two blind distribution CSVs for each geographic role and their separately pinned producing records and digests. The calibration command takes blind distributions covering complete target training and evaluation weeks. The blind scorer takes the evaluation-only CSV. For calibrated scoring, use the evaluation-only files and role-specific producer records emitted by the calibration command. Score both roles against the same released evaluation observations. [Produce a calibrated pair](../../scripts/README.md#produce-a-calibrated-pair) · [Score pinned weekly distributions](../../notes/pilot/pilot-geographic-holdouts.md#score-pinned-weekly-distributions)

Reproduce the synthetic handoff with the committed configuration files. The geographic fixture invokes both commands for all four single-location folds. The temporal fixture invokes both scoring roles.

```sh
julia --startup-file=no --project=. test/pilot_target_calibration.jl scripts/pilot_evaluation_score.jl
julia --startup-file=no --project=. test/pilot_evaluation_score.jl
```
