# Four-location RSV pilot comparator scores

Linear weather improved the 2017 log score over annual and semiannual harmonics in all four locations. The gains were 132.53 in Hokkaido, 5.94 in Okinawa, 38.25 in HHS Region 1 and 7.28 in HHS Region 5. The four-unit shared neural model with L2 0.1 gained another 62.61 in Hokkaido and scored lower than linear weather in the other three locations. Linear weather led the country-mixed readout in every location.

These are empirical M2 tuning results. Each cell pairs the unpenalized 2013–2016 training log likelihood with the fixed-parameter 2017 weekly log predictive mass. Each fit used 207 training weeks per Japan prefecture and 208 per US region. All fits used the same 52 complete 2017 weeks per location. The baseline uses Japan NB2 with the sentinel-site exposure offset, US beta-binomial PCR positives given tests, and zero-day lag. Each sensitivity changes one setting. Scores are reported separately by location and observation stream. [Pilot defaults](../notes/decisions.md#provisional-defaults-before-the-freeze)

| Fit | Hokkaido | Okinawa | HHS Region 1 | HHS Region 5 | Max absolute gradient | Convergence |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| Harmonics | −993.53 / −528.86 | −721.34 / −222.46 | −473.47 / −253.60 | −885.89 / −276.56 | 5.34e−5 | Pass |
| Linear weather | −1064.68 / −396.33 | −804.31 / −216.52 | −540.57 / −215.35 | −923.92 / −269.28 | 2.82e−7 | Pass |
| Shared neural, width 2, L2 0.1 | −1017.74 / −401.84 | −754.52 / −285.06 | −527.19 / −238.49 | −918.72 / −281.82 | 4.19e−5 | Pass |
| Shared neural, width 2, L2 1 | −1027.16 / −424.75 | −752.55 / −238.12 | −531.91 / −237.02 | −915.70 / −276.53 | 7.24e−7 | Pass |
| Shared neural, width 4, L2 0.1 | −972.04 / −333.72 | −731.66 / −284.27 | −516.13 / −226.39 | −910.53 / −271.84 | 6.25e−5 | Pass |
| Shared neural, width 4, L2 1 | −1000.37 / −381.90 | −748.98 / −232.11 | −526.10 / −253.57 | −927.18 / −271.90 | 1.89e−9 | Pass |
| Country-mixed neural, width 4, L2 0.1, deviation L2 0.4 | −960.41 / −467.14 | −732.85 / −218.54 | −499.60 / −244.31 | −896.78 / −304.70 | 9.80e−5 | Pass |
| Linear weather, lag 7 | −1076.80 / −382.15 | −811.33 / −219.74 | −541.46 / −216.77 | −922.84 / −269.78 | 4.94e−7 | Pass |
| Linear weather, binomial PCR | −1075.68 / −380.17 | −807.97 / −218.21 | −739.33 / −904.81 | −2702.49 / −1487.44 | 1.20e−8 | Pass |
| Shared neural, width 4, L2 0.1, lag 7 | −991.19 / −343.60 | −754.48 / −278.96 | −516.77 / −235.99 | −914.65 / −276.27 | 5.77e−5 | Pass |
| Shared neural, width 4, L2 0.1, binomial PCR, original search | −1055.66 / −319.17 | −835.36 / −316.90 | −570.29 / −1630.62 | −1837.95 / −4118.05 | 1.27 | Flag |
| Shared neural, width 4, L2 0.1, binomial PCR, wider search | −1067.65 / −330.97 | −841.55 / −310.48 | −566.52 / −1562.97 | −1816.41 / −4921.17 | 4.18e−8 | Pass |

The convergence threshold is `1e-4` for the selected fit's objective gradient, including the training penalty where used. The four-unit shared L2 0.1 and mixed fits met it after the selected-fit polish. The original binomial neural search returned the same flagged solution with eight and 16 starts. A separate eight-start search used an absolute weight guard of 12 and converged to a solution with maximum weight magnitude 9.470. At that solution, the standard guard of 10 gives the same objective and ForwardDiff gradient as the wider guard. The converged binomial fit loses 1,336.57 and 4,649.33 tuning log units relative to the matched beta-binomial fit in Regions 1 and 5. [Start diagnostics and neural grid](https://github.com/will-s-hart/rsv-seasonality/pull/408) · [Wider-search reproduction](https://github.com/will-s-hart/rsv-seasonality/blob/ed1a0e023b9e8e05765ce1af7ce6faee8a609949/Reports/2026-12-15_will_neural_binomial_wider_guard.md) · [Mixed fit](https://github.com/will-s-hart/rsv-seasonality/pull/410)

Lag seven improves Hokkaido's linear score and Okinawa's neural score. Zero lag leads in the other three locations within each family. The converged linear binomial fit scores substantially below beta-binomial in both US regions. For the freeze discussion, carry forward harmonics and zero-lag linear weather as the primary comparison. The four-unit/L2 0.1 shared fit remains the provisional neural recovery candidate. Its Hokkaido gain and Okinawa loss leave promotion to the synthetic recovery comparison and the joint freeze. Torkel owns the final neural settings and optimization review. [Recovery milestone](../notes/analysis-plan.md#m3-recovery-on-the-pilot-weather) · [Joint freeze](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Reproduce the table

Use the Julia 1.12.6 pinned pilot environment and the staged panel and regional daily weather. Set `FIT_ROOT` to a directory containing the saved fit directories below and set `OUTPUT` to a new directory. Recreate the fits using the published training commands. [M1](https://github.com/will-s-hart/rsv-seasonality/pull/402) · [Linear sensitivities](https://github.com/will-s-hart/rsv-seasonality/pull/405) · [Shared neural grid and sensitivities](https://github.com/will-s-hart/rsv-seasonality/pull/408) · [Country-mixed neural](https://github.com/will-s-hart/rsv-seasonality/pull/410) · [Wider binomial search](https://github.com/will-s-hart/rsv-seasonality/blob/ed1a0e023b9e8e05765ce1af7ce6faee8a609949/Reports/2026-12-15_will_neural_binomial_wider_guard.md)

```sh
julia --startup-file=no --project=environments/pilot-profile scripts/pilot_tuning_score.jl \
  "$PILOT_BUNDLE" "$REGIONAL_WEATHER" "$OUTPUT" \
  "$FIT_ROOT/harmonic" "$FIT_ROOT/linear" \
  "$FIT_ROOT/shared-neural-2-l2-0.1" "$FIT_ROOT/shared-neural-2-l2-1" \
  "$FIT_ROOT/shared-neural-4-l2-0.1" "$FIT_ROOT/shared-neural-4-l2-1" \
  "$FIT_ROOT/country-mixed-4-l2-0.1-deviation-0.4" \
  "$FIT_ROOT/linear-lag7" "$FIT_ROOT/linear-binomial" \
  "$FIT_ROOT/shared-neural-4-l2-0.1-lag7" "$FIT_ROOT/shared-neural-4-l2-0.1-binomial-16" \
  "$FIT_ROOT/shared-neural-4-l2-0.1-binomial-guard12"
```

One scorer run at clean `373085d` produced 48 fit-location rows, 2,496 weekly log masses and a `run.toml` with settings, input digests and all start diagnostics. The scorer reproduced each saved training likelihood within `1e-6` and required identical 2017 keys across the 12 fits. The fit and score windows span 2013–2017.
