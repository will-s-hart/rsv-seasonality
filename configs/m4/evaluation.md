# Provisional pilot evaluation configurations

The baseline role uses the location-specific harmonics model. The comparison role uses zero-lag linear weather. Both use the baseline screen. The temporal comparison uses all four locations. The other targets are the four proposed same-country folds. Cross-country eligibility is part of the joint freeze decision. [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411) · [Approval issue](https://github.com/will-s-hart/rsv-seasonality/issues/108)

| Target | Blind baseline / comparison | Calibrated baseline / comparison |
| --- | --- | --- |
| Temporal (`none`) | [Harmonics](score-temporal-baseline.toml) / [Linear](score-temporal-comparison.toml) | — |
| Hokkaido (`JP-01`) | [Harmonics](score-hold-hokkaido-blind-baseline.toml) / [Linear](score-hold-hokkaido-blind-comparison.toml) | [Harmonics](score-hold-hokkaido-calibrated-baseline.toml) / [Linear](score-hold-hokkaido-calibrated-comparison.toml) |
| Okinawa (`JP-47`) | [Harmonics](score-hold-okinawa-blind-baseline.toml) / [Linear](score-hold-okinawa-blind-comparison.toml) | [Harmonics](score-hold-okinawa-calibrated-baseline.toml) / [Linear](score-hold-okinawa-calibrated-comparison.toml) |
| HHS Region 1 (`hhs1`) | [Harmonics](score-hold-hhs1-blind-baseline.toml) / [Linear](score-hold-hhs1-blind-comparison.toml) | [Harmonics](score-hold-hhs1-calibrated-baseline.toml) / [Linear](score-hold-hhs1-calibrated-comparison.toml) |
| HHS Region 5 (`hhs5`) | [Harmonics](score-hold-hhs5-blind-baseline.toml) / [Linear](score-hold-hhs5-blind-comparison.toml) | [Harmonics](score-hold-hhs5-calibrated-baseline.toml) / [Linear](score-hold-hhs5-calibrated-comparison.toml) |

After approval, supply the independently pinned producer record and exact evaluation distribution CSV for each role. For configured single-location blind scoring, the producer record must pin the evaluation-only CSV in `evaluation_score_inputs_sha256`. For calibrated scoring, take the per-role producer record and adjusted evaluation CSV from the calibration command. Score both roles against the same released evaluation observations. [Produce a calibrated pair](../../scripts/README.md#produce-a-calibrated-pair) · [Score pinned weekly distributions](../../notes/pilot/pilot-geographic-holdouts.md#score-pinned-weekly-distributions)

For each eligible geographic role that will also be calibrated, publish both files before releasing target calibration outcomes. Set `prediction_sha256` to the digest of the combined training and evaluation distribution CSV. Set `evaluation_score_inputs_sha256` to the digest of the evaluation-only slice of those same rows. Keep its original header and field text, sort by native week start, and use LF line endings including the final newline. Configured calibration binds the two artifacts by rebuilding this slice from the combined file. Configured blind scoring consumes the evaluation-only file.

The synthetic scorer fixture exercises all 18 configurations and compares their outputs to the positional scoring command.

```sh
julia --startup-file=no --project=. test/pilot_evaluation_score.jl
```
