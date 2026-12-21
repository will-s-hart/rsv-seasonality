# Temporal common dispersion

The [M5 freeze addendum](../../notes/decisions.md#freeze-addendum-20-december-2026)
calls for two paired scores on the primary temporal weeks. In one pair both
forecasts use the harmonic fit's Japan NB2 shape and US PCR concentration. In
the other pair both forecasts use the linear fit's estimates. Each forecast
keeps its own NB2 mean and PCR positivity, with the original exposures.

## Produce before the evaluation outcome release

Use both pinned primary temporal producer records and evaluation distribution
CSVs from the [frozen workflow](../frozen/README.md). Supply their published
SHA-256 values and choose a new output directory. The
[secondary configuration](temporal-common-dispersion.toml) specifies the two
temporal fit pins from the freeze. The producer takes only the primary pairing
artifacts and reads the fitted dispersion from their distribution columns.

```sh
julia --startup-file=no --project=. scripts/pilot_temporal_common_dispersion.jl \
    --config configs/m5/temporal-common-dispersion.toml \
    "$BASELINE_RUN" "$BASELINE_RUN_SHA256" "$BASELINE_CSV" "$BASELINE_CSV_SHA256" \
    "$COMPARISON_RUN" "$COMPARISON_RUN_SHA256" "$COMPARISON_CSV" "$COMPARISON_CSV_SHA256" \
    "$COMMON_OUTPUT"
```

The command writes `run.toml` and `distributions.csv` for each forecast in
`$COMMON_OUTPUT/{baseline,comparison}-dispersion/{baseline,comparison}/`.
The outer directory identifies the fit supplying the shape and concentration.
The inner directory identifies the forecast. Pin the four producer records
and their distribution CSVs before the release.

## Score after the evaluation outcome release

For each outer directory, score both roles using the matching
[frozen temporal score configuration](../frozen/README.md). Set
`PRODUCER_TOML` and `DISTRIBUTIONS_CSV` to the two files for one role and supply
the corresponding pre-release hashes. Set `ROLE` to `baseline` or
`comparison`, and use a new `SCORE_OUTPUT` for each combination.

```sh
julia --startup-file=no --project=. scripts/pilot_evaluation_score.jl \
    --config "configs/frozen/score-temporal-$ROLE.toml" \
    "$PRODUCER_TOML" "$PRODUCER_SHA256" "$DISTRIBUTIONS_CSV" "$DISTRIBUTIONS_SHA256" \
    "$OBSERVATIONS_CSV" "$OBSERVATIONS_SHA256" "$SCORE_OUTPUT"
```
