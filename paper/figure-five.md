# Figure 5. Fit, prediction and other explanations

Run the renderer from the repository root with base R.

```sh
Rscript paper/plot-figure-five.R "$RUN_DIR/figure-five-mock.pdf" --mock
```

The PDF is marked **Mock data**. Its scores, fitted curves and detection
counts are invented. In the example, allowing Japan's baseline transmission
to change removes the minimum at intermediate weather conditions even
though the fit gain still exceeds its simulation cutoff. The figure plan is
in [the manuscript](main.tex). Keep the mock PDF in scratch.

## Supply analysis summaries

The plotting command accepts a directory of five CSVs in place of
`--mock`. Blank numeric fields mark unavailable values.

```sh
Rscript paper/plot-figure-five.R "$RUN_DIR/figure-five.pdf" "$SUMMARY_DIR"
```

| CSV | Columns and interpretation |
| --- | --- |
| `fit-gains.csv` | `setting,gain,cutoff`. One row per fitting configuration. The gain is the joint unpenalised log likelihood of the unconstrained fit minus the corresponding monotonic fit over paired 2013–2017 weeks. Each cutoff comes from monotonic calibration with that configuration. Include the Japan baseline change in the main figure if it changes the conclusion. |
| `geographic-gains.csv` | `country,group,total,gain`. Use `JP` and `US`, first with one `TRUE` country total each and then with a `FALSE` row per group of neighbours left out. The gain is the paired 2013–2017 log predictive score for the unconstrained model minus the monotonic model. Use the [geographic prediction summary](../scripts/README.md#score-prediction-for-locations-left-out-of-fitting), which also writes the coverage by location. A blank gain marks incomplete prediction or an undefined difference. An arrow denotes an infinite gain. |
| `climate-effects.csv` | `weather_index,temperature_c,specific_humidity_g_kg,without_rain,with_rain` and optional `japan_baseline_change`. Supply transmission multipliers on the same ordered weather path and common reference scale, where one means no change in transmission. Include the optional column for the climate effect from the fit allowing Japan's 2016–2017 baseline to change when this sensitivity changes the conclusion. Leave a multiplier blank to break the curve where the effect is unavailable or unsupported. If the optional column is absent or empty, the third curve is omitted. Record the path, reference and rainfall used to evaluate the effects in the result caption. |
| `alternative-scores.csv` | `model,gain`. The joint unpenalised log-likelihood gain over the reference monotonic fit on comparable weeks. Supply one row per alternative in display order. |
| `detection_summary.csv` | Use the [simulation detection summary](../scripts/simulation_detection_summary.jl) for non-monotonic effects. The plot reads `scenario,detection_frequency,lower_95,upper_95,possible_frequency_lower,possible_frequency_upper`. These quantities are proportions. Exact 95% binomial intervals accompany point estimates when every replicate is classified. Dashed ranges show possible frequencies when unresolved replicates could change the result. |

The detection panel marks the study aims of at most 5% under a monotonic
effect and at least 80% under a moderate non-monotonic effect. The analysis
and interpretation follow the
[approved model description once available](../notes/analysis-plan.md#m12-model-description-and-simulation-study).

For the Figure 5 text, use `geographic_detection_summary.csv` from the
[simulation detection summary](../scripts/README.md#simulation-study-detection-frequencies).
Report the proportion of the 100 moderate-effect simulations detected
after requiring geographic prediction and the percentage-point loss caused
by the requirement. Give bounds when eligible predictions or the evidence
needed to determine eligibility are missing. Also report how many
simulations were skipped after a failed shape or gain test.
