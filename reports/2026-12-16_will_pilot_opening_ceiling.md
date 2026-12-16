# The temporal model ranking survives a tighter opening-state ceiling

Zero-lag linear weather beat annual and semiannual harmonics at all four pilot locations when the daily prehistory ceiling fell from 0.02 to 0.005. All four selected fits met the `1e-4` gradient criterion. This empirical sensitivity informs the [M4 opening-state decision](https://github.com/will-s-hart/rsv-seasonality/issues/108). Keep 0.02 as the provisional ceiling. The comparison covers training and tuning for the temporal pair.

## Empirical comparison

All fits used the same 830 complete 2013–2016 native weeks and baseline screen, the Japan NB2 sentinel-site offset and US beta-binomial PCR law. Harmonics used 24 starts and linear used eight, with the original seed and iteration budget. Saved parameters scored 52 complete 2017 weeks per location. The 0.02 fits are from [#432](https://github.com/will-s-hart/rsv-seasonality/pull/432).

| Location | Linear 2017 gain at 0.02 | Linear 2017 gain at 0.005 | Change in harmonic score | Change in linear score |
| --- | ---: | ---: | ---: | ---: |
| Hokkaido | +132.53 | +153.89 | −23.76 | −2.40 |
| Okinawa | +5.94 | +6.69 | −0.49 | +0.26 |
| HHS Region 1 | +48.76 | +45.31 | <0.01 | −3.44 |
| HHS Region 5 | +21.91 | +22.21 | <0.01 | +0.30 |

Gains compare linear weather with harmonics within each ceiling. Score changes compare 0.005 with 0.02 within each model. Both US harmonic score changes were smaller than `2e-7` log units.

| Model | Ceiling | Training log likelihood | Maximum absolute gradient | Best-three start objective spread |
| --- | ---: | ---: | ---: | ---: |
| Harmonics | 0.02 | −3054.59 | `5.81e-5` | 19.65 |
| Harmonics | 0.005 | −3049.86 | `3.46e-5` | 17.23 |
| Linear | 0.02 | −3333.47 | `2.82e-7` | `2.76e-7` |
| Linear | 0.005 | −3339.69 | `6.38e-5` | `1.71e-7` |

The tighter linear fit reached the new limit in Region 1. Its fitted daily prehistory moved from 0.009672 to 0.005 and its opening susceptible fraction rose from 0.564 to 0.665. Region 1's linear training likelihood fell by 6.23 log units. The other three locations' linear prehistories moved by at most 0.000053 per resident per day.

The tighter harmonic search found a better training solution that was feasible at both ceilings. All four fitted harmonic prehistories remained below 0.005. In Hokkaido, the selected prehistory fell from 0.002684 to 0.001999 and the susceptible fraction rose from 0.170 to 0.338. That location contributed 4.27 of the 4.72 log-unit training improvement and scored 23.76 lower in 2017. The change in the optimization bounds led the seeded search to a different solution. Torkel can use it as a feasible start when pinning the primary harmonic fit and assess it on training likelihood. The selected gradient and the spread across starts describe different aspects of the fit.

## Reproduction

The analysis ran on Julia 1.12.6 with one Julia thread and one BLAS thread at `637f63e`. Use the baseline-screened exports from [#432](https://github.com/will-s-hart/rsv-seasonality/pull/432), with complete 2013–2016 native training weeks and 2017 native tuning weeks for all four locations. Set `TRAINING_EXPORT` and `TUNING_EXPORT` to those two separate CSVs, `DEMOGRAPHY_DIR` and `REGIONAL_WEATHER` to the pinned inputs, and `BASELINE_FITS` to the directory containing the 24-start harmonic and eight-start linear baseline fits. Use a new `OUTPUT` directory.

```sh
export OPENBLAS_NUM_THREADS=1
export RSV_PROFILE_HISTORY_MAX=0.005
for variant in harmonic linear; do
  julia --startup-file=no --threads=1 --project=environments/pilot-profile \
    scripts/pilot_training_fit.jl --retained-observations \
    "$DEMOGRAPHY_DIR" "$TRAINING_EXPORT" "$REGIONAL_WEATHER" \
    "$OUTPUT/$variant" --config "configs/m4/$variant-temporal-low-prehistory.toml"
done
julia --startup-file=no --threads=1 --project=environments/pilot-profile \
  scripts/pilot_tuning_score.jl --retained-observations \
  "$DEMOGRAPHY_DIR" "$TRAINING_EXPORT" "$TUNING_EXPORT" "$REGIONAL_WEATHER" \
  "$OUTPUT/tuning" "$BASELINE_FITS/harmonic" "$BASELINE_FITS/linear" \
  "$OUTPUT/harmonic" "$OUTPUT/linear"
```

The scorer writes four fixed-fit tables in this order and checks the common tuning-week keys. The fitting records include the configurations and digests plus the objective and gradient for every start. The combined score reproduced every saved baseline weekly log mass exactly. `make docs` and `git diff --check` passed. It receives only the separate training and tuning exports.

Run: 2026-12-16 10:00
