# Figure 5. Predictions for omitted groups of locations

[The prediction command](../scripts/m13_geographic_prediction.jl) runs
one group at a time. Use an M9 bundle with 2013–2017 data. The main fits
and the simulation study await Methods approval. The command below tests
the calculations now, with mock fitted parameters and synthetic reports.

```sh
julia --startup-file=no --project=environments/pilot-profile test/m13_geographic_prediction.jl
```

## Fourteen validation groups

After approval, run once per group and dataset. Use distinct output
directories. A full group requires 12 fits through 2016 and up to three
through 2017, each with eight ordinary starts. Budget for these before
launching a full group. The script runs in the foreground.

```sh
julia --startup-file=no --project=environments/pilot-profile --threads=4 \
  scripts/m13_geographic_prediction.jl "$BUNDLE" "$GROUP" "$OUTPUT"
```

The [groups](../src/geographic_validation.jl) are `hokkaido`, `tohoku`,
`kanto`, `chubu`, `kinki`, `chugoku`, `shikoku`, `kyushu`, `okinawa`,
`hhs_1_2`, `hhs_3_4`, `hhs_5_7`, `hhs_6_8` and `hhs_9_10`.

For each network the [inner comparison](../scripts/m10_smoothing.jl)
uses the retained locations alone. Each strength (0, 1, 10 or 100)
uses 2013–2016 for fitting and complete weeks in 2017 for prediction.
The highest total log predictive score wins, with ties going to less
smoothing. An incomplete grid leaves the model unresolved. Both
monotonic directions have to converge. The larger penalised likelihood
selects the direction in each training fit and again in the 2013–2017
refit. Both networks estimate mean immunity duration.

If a trial leaves too few susceptible and recovered people to account
for demographic exits, the optimiser rejects the trial. A continuation
with this problem leaves the tuning score missing. If it arises in a
transferred trajectory, the prediction for that location is unavailable.
Direct renewal simulations still raise an error by default.

The retained weather scale and mean log effect carry over to the omitted
locations. The calculation first evaluates each state's weather effect
and then averages the log effects using daily population shares.
Opening susceptibility and prehistory use mean fractions from the same
country. The baseline uses the mean log reproduction number. The reporting
coefficient uses the geometric mean after adjustment for opening population
and, for PCR, median positive weekly testing volume. Predictions use each
target’s own exposures. Target reports first enter the comparison when
scoring the predictions.

- `run.toml` records the retained locations, donors, searches, convergence
  diagnostics, 2017 scores, selected smoothing and final parameters.
- `weekly.csv` gives each complete native week, with exposure, observation
  and pairing flags, and both predictive log masses. Gain is free minus
  monotonic. A blank means unavailable. Preserve impossible observations
  with log mass `-Inf`. Expected activity is cases per sentinel in Japan
  and PCR positivity as a proportion in the US. Keep the full calendar
  for checking coverage and the first year separately.
- `GeographicPrediction.score_group(bundle, group)` also returns the
  [paired score objects](../src/geographic_validation.jl) for the Figure 5
  summary. Require complete pairs before using an aggregate gain.

## Separate simulated omission of Kyushu and Yamaguchi

Use the directory of one **synthetic draw** with the M9 layout. This
example omits Yamaguchi and the seven Kyushu prefectures together.
It overlaps the planned groups and must never contribute to their gains.

```sh
julia --startup-file=no --project=environments/pilot-profile --threads=4 \
  scripts/m13_geographic_prediction.jl "$SYNTHETIC_DRAW" kyushu_yamaguchi "$EXAMPLE_OUTPUT"
```

The script rejects empirical inputs for this example. It writes
`validation_group = false` in the run record, `example-weekly.csv` and
`example-outbreaks.csv`. The last table compares annual counts in
simulated reports and the two expected surveillance series. Seasonal
years begin in each location's quietest recurring week in the simulated
reports. A missing week leaves the affected count blank. A complete
season with no qualifying peak has count zero. No extra group is added
to the validation list.
