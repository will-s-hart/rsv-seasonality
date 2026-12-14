# Synthetic PCR dispersion and climate-scale uncertainty

5 December 2026. Use the two US-like locations in the existing renewal fixture and the same synthetic weather draw for all replicates. Each location contributes 208 complete training weeks in 2013–2016. Time-varying PCR test totals are fixed at the rounded sum of the generating positive and background means. Positivity follows the existing conditional link. Generate 60 datasets under binomial counts and 60 under beta-binomial counts with concentration 350. [Renewal fixture](synthetic-two-country-renewal.md) · [Observation models](../modelling-methodology.md#aggregate-observation-interface)

For each dataset, fit both observation laws on the same weeks, using concentration 350 for the beta-binomial candidate. Hold the intercepts, opening states, observation scales and background testing at their generating settings. Search shared climate scales from 0.75 to 1.25 in increments of 0.0025, with coarse-to-fine evaluation. The planted scale is 1.0. Record the likelihood-ratio statistic at 1.0 against the maximum, and use the usual one-parameter 95% cutoff of 3.84146 as a calibration check. A separate implementation checked the entire grid in every fit.

| Generating observations | Fitted observations | Truth included at the nominal 95% cutoff | Median fitted scale | Fitted scale range | Mean likelihood-ratio statistic at truth |
| --- | --- | ---: | ---: | ---: | ---: |
| Binomial | Binomial | 59/60 | 1.0000 | 0.9800–1.0150 | 0.715 |
| Beta-binomial | Beta-binomial | 58/60 | 1.0000 | 0.9525–1.0475 | 0.867 |
| Beta-binomial | Binomial | 38/60 | 0.9975 | 0.9500–1.0625 | 6.490 |
| Binomial | Beta-binomial | 0/60 | 0.9075 | 0.8750–0.9350 | 14.715 |

The wrong observation law can change both calibration and the fitted scale, even with the same mean link and fixed test totals. In the binomial generator, averaging the fitted beta-binomial log probability over the true distribution at each week put the expected best scale at 0.91, with a 6.93 log-score gain over the planted scale. That independent calculation discarded at most `2e-12` binomial tail probability per week. The misplaced optimum therefore persists in the expected score for this weather draw. The reported frequencies describe finite synthetic replicates with fixed nuisance parameters and fixed dispersion. The test leaves the jointly estimated dispersion behavior open.

Will can re-estimate dispersion around training-fitted renewal means before using profile cutoffs with empirical PCR. The calendar-residual comparison supplies an observation sensitivity starting range. Torkel can keep the training histories and fixed-versus-refitted settings comparable across the weak response directions. [Issue #65](https://github.com/will-s-hart/rsv-seasonality/issues/65) · [Calendar-residual comparison](https://github.com/will-s-hart/rsv-seasonality/pull/77)

```sh
julia --startup-file=no --threads=4 --project=. scripts/synthetic_pcr_dispersion_slices.jl
```

The ignored output under `results/synthetic-pcr-dispersion-slices/` records the synthetic counts, predicted probabilities at every scale, fit summaries and provenance. An optional positive argument sets the number of replicates per generating law. Julia 1.11.2 produced 240 fit summaries from 49,920 synthetic weekly counts. The independent SciPy replay checked all 201 scale values, including 83,616 fixed probabilities, and matched the selected scale and truth-inclusion decision in every fit. Its largest absolute score or likelihood-ratio discrepancy was `5.64e-7`.
