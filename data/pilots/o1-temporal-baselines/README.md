# O1 post hoc temporal baseline predictions

These empirical, outcome-free predictions implement the first phase of the [one-time O1 comparison](../../../notes/decisions.md#one-time-post-hoc-comparison-o1) approved in [#628](https://github.com/will-s-hart/rsv-seasonality/issues/628). All six arms cover the 414 complete native weeks in the registered temporal fold. The rows contain predicted distributions with the original exposure. The registered M5 scores and class stand.

| Arm | Fit |
| --- | --- |
| `c1-step-1` | C1 temporal harmonics from the pooled starts at the 1.05 floor |
| `c1-step-2` | C1 temporal harmonics at the 0.5 floor |
| `c2-a` | C2 calendar regression with location-specific annual and semiannual harmonics |
| `c2-b` | C2 renewal with shared annual and semiannual harmonics |
| `c2-c` | C2 renewal with constant local transmission |
| `c2-d` | C2 renewal with location-specific annual harmonics |

Each arm has `own`, `common_harmonic` and `common_linear` distribution CSVs and M5-compatible producer records. The two common settings use the frozen temporal harmonic and linear dispersions, respectively, and preserve each arm's forecast mean or PCR positivity probability. The corresponding linear files are already pinned in [M5 blind](../m5-blind/README.md). Use `predictions/temporal/linear/` for `own`. Use `predictions/temporal-common-dispersion/baseline-dispersion/comparison/` for `common_harmonic` and `predictions/temporal-common-dispersion/comparison-dispersion/comparison/` for `common_linear`.

`SHA256SUMS` identifies the prediction CSVs and records for scoring. Check the published pins with `sha256sum -c SHA256SUMS` in this directory. The top-level `run.toml` records all six arm statuses. Scoring begins only once every approved prediction is on `main`. Report all comparisons together under O1 with the existing M5 temporal scorer and the `score-temporal-baseline.toml` and `score-temporal-comparison.toml` configurations. [M5 scorer command](../../../configs/m5/temporal-common-dispersion.md#score-after-the-evaluation-outcome-release)

## Reproduce the predictions

Use Julia 1.12.7, the pinned weather and demography, and the existing M5 outcome-free exposure export for the temporal fold. Use the retained C1 temporal fit directory from [#637](https://github.com/will-s-hart/rsv-seasonality/pull/637) as `C1_TEMPORAL` and the retained arm (c) fit directory from [#633](https://github.com/will-s-hart/rsv-seasonality/pull/633) as `C2_CONSTANT`. The archives' SHA-256 values are `9f6b0b97008cafe75e8170f302163f6e7a9e6f5a56fbb797b856c96b7a2df7a9` and `15de78e2088d573427ccaa1222fbe13644dc567ed2c215009fbe76af71bf0f93`, respectively.

Regenerate the other three C2 endpoints with the merged [C2 recipes](https://github.com/will-s-hart/rsv-seasonality/pull/633). These commands select endpoints on 2013–2016 before scoring 2017. Set `TRAINING_CSV` and `TUNING_CSV` to the isolated temporal exports and `OUT_A`, `OUT_BCD` and `OUT_O1` to fresh directories. Use the original archived arm (c) for its own forecasts. The renewal command regenerates arm (c) as part of the fixed warm-start procedure for arms (b) and (d).

```sh
export OPENBLAS_NUM_THREADS=1
julia --startup-file=no --project=environments/pilot-profile scripts/pilot_calendar_regression.jl \
  --retained-observations "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" "$OUT_A"
julia --startup-file=no --threads=4 --project=environments/pilot-profile scripts/pilot_calendar_renewal.jl \
  --retained-observations "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" "$OUT_BCD"
julia --startup-file=no --project=environments/pilot-profile scripts/pilot_o1_predictions.jl \
  "$DEMOGRAPHY_DIR" "$REGIONAL_WEATHER" "$TEMPORAL_EXPOSURE_CSV" \
  "$C1_TEMPORAL" "$OUT_A" "$OUT_BCD" "$C2_CONSTANT" "$OUT_O1"
```

The prediction command uses the selected fit records, the outcome-free exposure export, the pinned weather and demography, and the existing M5 forecast files. It starts renewal trajectories at their 2013 opening states, with no reset in 2017 or 2018. It requires an exact match to the M5 linear week keys and records the source fit digests and convergence diagnostics. Producer record digests include timestamps. The published files identify the exact forecasts to score.
