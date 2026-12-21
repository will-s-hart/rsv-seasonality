# Seasonal-profile linear temporal secondary

This entry point fits and propagates the seasonal-profile comparator from the M5 freeze addendum. It uses the location-specific mean of the 2013–2016 regional weather for each calendar date, with the same centre and scale as the pinned primary temporal linear fit. February 29 is the mean of February 28 and March 1. The profile repeats continuously from each location's native opening in December 2012 through its last complete evaluation week. The refit uses the frozen temporal linear recipe, including its eight starts. [Freeze addendum](../../notes/decisions.md#freeze-addendum-20-december-2026) · [2017 profile refit](../../reports/2026-12-18_will_temporal_seasonal_profile_refit.md)

Run from the repository root with the pinned fitting environment. Supply the primary temporal linear fit directory, its isolated baseline training CSV, the pinned demography and regional weather, and a fresh output directory. The secondary configuration records the SHA-256 pins of the primary fit record and parameters and refers to the unchanged `linear-temporal` recipe.

```sh
PROFILE_CONFIG=configs/m5/seasonal-profile-linear-temporal.toml
julia --startup-file=no --threads=1 --project=environments/pilot-profile \
    scripts/pilot_temporal_seasonal_profile.jl fit \
    "$PROFILE_CONFIG" "$PRIMARY_LINEAR_FIT" "$DEMOGRAPHY_DIR" \
    "$TRAINING_CSV" "$REGIONAL_WEATHER" "$PROFILE_FIT_OUTPUT"
```

Pin the refit's `run.toml` and `parameters.toml`. Supply their SHA-256 values and the released outcome-free exposure for target `none` to generate the weekly NB2 and beta-binomial distributions on the same native weeks as both primaries. The producer checks the recorded configuration, fit convergence and exposure before publishing a `seasonal-profile-linear` role record and `distributions.csv`. [Outcome-free exposure](../../notes/pilot/pilot-geographic-holdouts.md#recorded-exposure-for-target-predictions)

```sh
julia --startup-file=no --project=environments/pilot-profile \
    scripts/pilot_temporal_seasonal_profile.jl predict \
    "$PROFILE_CONFIG" "$PROFILE_FIT_OUTPUT" "$PROFILE_RUN_SHA256" "$PROFILE_PARAMETERS_SHA256" \
    "$DEMOGRAPHY_DIR" "$REGIONAL_WEATHER" "$EXPOSURE_CSV" "$PROFILE_PREDICTION_OUTPUT"
```

Publish the dated producer record and the SHA-256 values of its `run.toml` and `distributions.csv` before the outcome release. Score it on the primary weeks as a descriptive secondary paired with both primary models. [Pre-registered secondaries](../../notes/decisions.md#freeze-addendum-20-december-2026)
