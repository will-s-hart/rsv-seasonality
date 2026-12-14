# Shared-neural refits under harmonic truth

**Work in progress.** The shared neural model gained 8.37 tuning log units in Hokkaido on one reporting-shift replicate with zero generating weather response. Harmonic forcing led at all other locations in the first two replicates of each scenario. Additional refits are in progress.

Four-location RSV pilot, milestone M3. These refits extend the completed harmonic and linear comparisons with the provisional M2 shared network of four hidden units and L2 penalty 0.1. The fitted harmonic scenario and the Japan reporting-shift scenario have zero generating temperature–humidity response. The reporting shift changes expected Japan reports by a factor of 1.5 from 1 July 2016 with the same latent trajectory. The comparison tests how often this shared neural candidate can win despite zero generating weather response. [Scenario generation](https://github.com/will-s-hart/rsv-seasonality/pull/406) · [Simpler refits](https://github.com/will-s-hart/rsv-seasonality/pull/407) · [M2 settings](https://github.com/will-s-hart/rsv-seasonality/pull/408)

## Synthetic results

### Fitted harmonic null

Completed 2 of 10 replicates (IDs 1, 2). All three fits met the gradient criterion in 2 replicates.

| Location | Wins harmonic / linear / neural | Neural gain over best simpler, median [range] | Neural response SD, median [range] |
| --- | --- | --- | --- |
| Hokkaido | 2/0/0 | −32.49 [−39.5, −25.47] | 0.1162 [0.1099, 0.1225] |
| Okinawa | 2/0/0 | −9.76 [−11.34, −8.17] | 0.2215 [0.2193, 0.2236] |
| HHS Region 1 | 2/0/0 | −5.83 [−6.12, −5.54] | 0.2062 [0.1831, 0.2293] |
| HHS Region 5 | 2/0/0 | −7.72 [−8.49, −6.94] | 0.1619 [0.1476, 0.1762] |

| Replicate | Neural maximum gradient | Selected fit converged | Passing initial starts out of eight | Best-three initial objective spread |
| --- | --- | --- | --- | --- |
| 1 | 7.1232e-05 | Yes | 0 | 18.583 |
| 2 | 3.289e-06 | Yes | 0 | 11.578 |

### Japan reporting shift

Completed 2 of 10 replicates (IDs 1, 2). All three fits met the gradient criterion in 2 replicates.

| Location | Wins harmonic / linear / neural | Neural gain over best simpler, median [range] | Neural response SD, median [range] |
| --- | --- | --- | --- |
| Hokkaido | 1/0/1 | 3.04 [−2.28, 8.37] | 0.0977 [0.0944, 0.101] |
| Okinawa | 2/0/0 | −11.47 [−12.98, −9.96] | 0.1548 [0.1508, 0.1587] |
| HHS Region 1 | 2/0/0 | −9.71 [−11.71, −7.72] | 0.1513 [0.1495, 0.1531] |
| HHS Region 5 | 2/0/0 | −8.74 [−10.16, −7.32] | 0.112 [0.1028, 0.1213] |

| Replicate | Neural maximum gradient | Selected fit converged | Passing initial starts out of eight | Best-three initial objective spread |
| --- | --- | --- | --- | --- |
| 1 | 2.735e-05 | Yes | 0 | 1.5007e-11 |
| 2 | 8.548e-10 | Yes | 0 | 8.8507 |

Each comparison uses 52 common complete 2017-equivalent weeks per location. The fits use complete 2013–2016 weeks, eight seeded starts, the pilot Japan NB2 site offset and US beta-binomial PCR law, and zero-day weather lag. The response SD measures variation of the fitted climate contribution on 1,461 training weather days within each location. The primary table requires all three selected fits to satisfy the maximum absolute gradient criterion of `1e-4`.

## Reproduction

Use the staged pilot panel and regional weather pinned for M1. Set `SCENARIO` to the generated scenario directory using seed `202612141` for the harmonic null or `202612142` for the Japan reporting shift. Set `REPLICATE` to one 1-based replicate index and `OUTPUT` to a fresh output directory. [Scenario generation](https://github.com/will-s-hart/rsv-seasonality/pull/406)

```sh
julia --startup-file=no --threads=1 --project=environments/pilot-profile \
  scripts/pilot_recovery_null_refit.jl "$PILOT_BUNDLE" "$REGIONAL_WEATHER" \
  "$SCENARIO" "$OUTPUT" "$REPLICATE" --shared-null 4 0.1
```

Pair the harmonic and linear scores with the shared-neural scores by scenario and replicate, then compare models within each location in `locations.csv`. The run records give all start objectives, gradient maxima, settings and input digests. The refit checks the training objective against the training likelihood and penalty when it scores the fixed trajectory. [Simpler refits](https://github.com/will-s-hart/rsv-seasonality/pull/407)

The scored fits ran at clean commit `0d7354f`. The code, tests and pinned fitting environment are identical after restacking on #409. [Restacked code](https://github.com/will-s-hart/rsv-seasonality/commit/9c2fdc2d0a2b53a84928d441648117fe9d78749e)

The local Julia 1.11.2 package setup and root suite and Julia 1.12.6 targeted recovery suite passed. The focused suite exercised the shared-null arguments, harmonic scenario handling, training-only observation selection, and null response SD.

## Handoff for Torkel

Shared neural outscoring the better of harmonics and linear weather is a false promotion in these two scenarios. The finite replicate set describes the size of such gains on this weather and observation design. The sample supports descriptive win counts. Will and Torkel need the remaining null refits, the country-mixed comparator, and the fitted-neural recovery results to set the pilot promotion threshold. [Fitted-neural recovery](https://github.com/will-s-hart/rsv-seasonality/pull/409)
