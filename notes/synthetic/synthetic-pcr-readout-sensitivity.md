# US PCR likelihood sensitivity near the synthetic pooling solution

The merged pooling experiment has two correlated daily features. In seed `20261206`, the separate US readout `(-0.25, 0)` scored better in training than the generating `(-0.125, -0.125)` and worse on the 2017 tuning weeks. The comparison below asks whether that ranking survives changing the PCR observation likelihood or calibrating its reporting scale. [Pooling prototype](../modelling-methodology.md#synthetic-comparison-of-shared-and-country-specific-neural-weights) · [Exact-head seed replay](https://github.com/will-s-hart/rsv-seasonality/pull/83#pullrequestreview-6207333378)

## Comparison

Replay the pooling fixture for seeds `20261202` through `20261213`. At each US location compare `(-0.25, 0)`, `(-0.125, -0.125)` and `(0, -0.25)`. The pairs all sum to −0.25. Use the same underlying binomial synthetic counts and test totals for every readout and scoring law. Both hidden features, the renewal intercept, the opening state, immunity and the negative-test background stay fixed. Each comparison uses 416 complete 2013–2016 US location-weeks for training and 104 complete 2017 location-weeks for tuning. [Source-week support](../modelling-methodology.md#retrospective-surveillance-cutoffs)

Score the same expected probabilities under the generating binomial law and a beta-binomial sensitivity with fixed concentration 350. For each candidate and family, compare its predictions at the generating reporting scale with predictions after training one odds multiplier per location. The calibrated probability is `m*p / (1 - p + m*p)`. The same bounded one-dimensional search over multipliers from 0.5 to 2 applies to all fits. The tuning log score uses the frozen multiplier. [Observation likelihoods](../modelling-methodology.md#aggregate-observation-interface)

## Results

The table counts the 12 seeds won by each candidate, after adding the two location log likelihoods within a family and calibration. Each vector gives the win counts for `(-0.25, 0)`, `(-0.125, -0.125)` and `(0, -0.25)`, respectively.

| PCR scoring family | Reporting scale | Training wins by candidate | Tuning wins by candidate |
| --- | --- | ---: | ---: |
| Binomial | Fixed | 2 / 10 / 0 | 1 / 10 / 1 |
| Binomial | Calibrated per location | 2 / 10 / 0 | 0 / 11 / 1 |
| Beta-binomial, concentration 350 | Fixed | 0 / 0 / 12 | 0 / 0 / 12 |
| Beta-binomial, concentration 350 | Calibrated per location | 0 / 0 / 12 | 0 / 0 / 12 |

In seed `20261206`, the fixed binomial fit gives `(-0.25, 0)` a 2.47-unit training gain and a 4.45-unit tuning loss relative to the generating pair. Calibrating the binomial odds changes those differences to +2.20 and −4.96. The fixed beta-binomial scoring law moved the winner to `(0, -0.25)` on every seed. Calibrated multipliers ranged from 0.9768 to 1.1112, inside the search limits. This result conditions on binomial data generation and the fixed concentration sensitivity. An empirical dispersion family and concentration still require independent validation.

An independent numerical calculation matched the 288 fitted summaries using 18,720 weekly rows. It matched each score within `7.0e-8` and reached optima within `1.3e-6` log units of the Julia fit. Replacing all tuning detections in `20261206` left all 24 tested training fits identical. The existing pooling command’s grid and fits remained byte-identical for that seed.

## Replay

```sh
julia --startup-file=no --project=. scripts/synthetic_pcr_readout_sensitivity.jl
```

The command accepts optional explicit integer seeds. It writes the fitted and weekly comparison tables and a run record under `results/synthetic-pcr-readout-sensitivity/`. The example isolates a fixed three-point slice with known generating hidden features. A more general recovery check requires the weak directions in the full coefficient space, refitted opening states and independent evidence for reporting dispersion. [Issue #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)
