# Provisional pilot evaluation configurations

The baseline role uses the location-specific harmonics model. The comparison role uses zero-lag linear weather. Both use the baseline screen. The temporal comparison uses all four locations. The other targets are the four proposed same-country folds. Cross-country eligibility is part of the joint freeze decision. [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411) · [Approval issue](https://github.com/will-s-hart/rsv-seasonality/issues/108)

| Target | Blind baseline / comparison | Calibrated baseline / comparison |
| --- | --- | --- |
| Temporal (`none`) | [Harmonics](score-temporal-baseline.toml) / [Linear](score-temporal-comparison.toml) | — |
| Hokkaido (`JP-01`) | [Harmonics](score-hold-hokkaido-blind-baseline.toml) / [Linear](score-hold-hokkaido-blind-comparison.toml) | [Harmonics](score-hold-hokkaido-calibrated-baseline.toml) / [Linear](score-hold-hokkaido-calibrated-comparison.toml) |
| Okinawa (`JP-47`) | [Harmonics](score-hold-okinawa-blind-baseline.toml) / [Linear](score-hold-okinawa-blind-comparison.toml) | [Harmonics](score-hold-okinawa-calibrated-baseline.toml) / [Linear](score-hold-okinawa-calibrated-comparison.toml) |
| HHS Region 1 (`hhs1`) | [Harmonics](score-hold-hhs1-blind-baseline.toml) / [Linear](score-hold-hhs1-blind-comparison.toml) | [Harmonics](score-hold-hhs1-calibrated-baseline.toml) / [Linear](score-hold-hhs1-calibrated-comparison.toml) |
| HHS Region 5 (`hhs5`) | [Harmonics](score-hold-hhs5-blind-baseline.toml) / [Linear](score-hold-hhs5-blind-comparison.toml) | [Harmonics](score-hold-hhs5-calibrated-baseline.toml) / [Linear](score-hold-hhs5-calibrated-comparison.toml) |

After approval, supply the independently pinned producer record and exact evaluation distribution CSV for each role. Both temporal and single-location blind producer records must contain `role` and `screen` matching the scoring configuration. Single-location blind records must also pin the evaluation-only CSV in `evaluation_score_inputs_sha256`. For calibrated scoring, take the per-role producer record and adjusted evaluation CSV from the calibration command. Score both roles against the same released evaluation observations. [Produce a calibrated pair](../../scripts/README.md#produce-a-calibrated-pair) · [Score pinned weekly distributions](../../notes/pilot/pilot-geographic-holdouts.md#score-pinned-weekly-distributions)

The synthetic scorer fixture exercises all 18 configurations and compares their outputs to the positional scoring command.

```sh
julia --startup-file=no --project=. test/pilot_evaluation_score.jl
```

## Report paired location scores

After both roles have been scored for a fold and mode, supply their score directories, independently published run digests and the pinned evaluation exposure receipt. Use the same target and screen for both roles. The command checks that both score runs use the same released observations and eligible native weeks, and that each role has its own producer record. [Independent per-role recomputation](../../notes/pilot/pilot-geographic-holdouts.md#recompute-individual-weekly-log-masses)

```sh
python3 -B python/verify_pilot_evaluation_score_totals.py "$EVALUATION_EXPOSURE" \
    --target hhs5 --screen baseline --by-evaluation-year \
    --baseline-keys "$BASELINE_SCORE/keys.csv" \
    --baseline-run "$BASELINE_SCORE/run.toml" --baseline-run-sha256 "$BASELINE_RUN_SHA256" \
    --baseline-scores "$BASELINE_SCORE/weekly-scores.csv" \
    --comparison-keys "$COMPARISON_SCORE/keys.csv" \
    --comparison-run "$COMPARISON_SCORE/run.toml" --comparison-run-sha256 "$COMPARISON_RUN_SHA256" \
    --comparison-scores "$COMPARISON_SCORE/weekly-scores.csv" > results/hhs5-paired-scores.json
```

The report gives each location's common week count, paired log-mass totals and comparison-minus-baseline difference. The optional `--by-evaluation-year` flag adds the same score summaries by the year of each native week's midpoint. A week starting 30 December 2018 therefore counts toward 2019. The difference is undefined when both totals are `-Inf` and appears as JSON `null`. Report blind and calibrated pairs in separate invocations. A calibrated report records the common `calibration_run_sha256` from the two roles' shared calibration run. Keep both per-role recomputation receipts with the report.
