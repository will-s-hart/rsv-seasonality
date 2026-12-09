# Conditional PCR information on the shared pilot training weeks

9 December 2026 · Starting integration commit `cc793aa23854900812343f364c732eb87a81f95e` · [Training profile #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)

At a common hypothetical positivity of 10%, HHS Region 5 supplies **86.60%** of the binomial information about a common log-odds shift and **67.03%** under the beta-binomial at concentration 350. Both laws use the same 416 complete PCR training weeks and their actual test totals. The lower Region 5 share follows from how finite concentration changes the information contributed by weeks with large test totals. [Source-specific observation laws](../notes/modelling-methodology.md#aggregate-observation-interface)

| Training support | Observation law | Region 1 information | Region 5 information | Region 5 share |
| --- | --- | ---: | ---: | ---: |
| Baseline, 416 PCR weeks | Binomial | 4,802.85 | 31,025.97 | 86.60% |
| Baseline, 416 PCR weeks | Beta-binomial, 299 | 2,337.17 | 4,513.96 | 65.89% |
| Baseline, 416 PCR weeks | Beta-binomial, 350 | 2,512.77 | 5,109.31 | 67.03% |
| 100-test floor, 380 PCR weeks | Binomial | 4,659.66 | 31,025.97 | 86.94% |
| 100-test floor, 380 PCR weeks | Beta-binomial, 299 | 2,221.44 | 4,513.96 | 67.02% |
| 100-test floor, 380 PCR weeks | Beta-binomial, 350 | 2,393.82 | 5,109.31 | 68.10% |

Across hypothetical positivities of 2%, 10% and 20%, the Region 5 share is 65.83–67.47% on the baseline and 66.96–68.51% on the 100-test floor under finite concentration. The floor removes 36 Region 1 weeks and 1,591 tests. All 208 Region 5 weeks are retained. [Exact training denominators](2026-12-09_will_pilot_training_denominators.md)

## Calculation and replay

For each weekly denominator `n`, compute the expected squared log-mass derivative with respect to log odds at a fixed `p`. The binomial expression is `n p(1 − p)`. For the beta-binomial, use `a = p κ` and `b = (1 − p) κ` and sum the squared derivative over `k = 0,…,n`, weighted by its beta-binomial mass. The derivative is `κ p(1 − p) [ψ(a + k) − ψ(a) − ψ(b + n − k) + ψ(b)]`. Sum weekly information by region as in a product likelihood. The two finite concentrations are illustrative values from the synthetic reporting replay. [Synthetic concentration recovery](2026-12-09_will_synthetic_pcr_finite_concentration.md)

```sh
python3 -B scripts/audit_pilot_pcr_information.py "$PILOT_BUNDLE" \
  > results/pilot-pcr-information.json
```

On NumPy 2.3.5 and SciPy 1.17.0, the receipt reproduced SHA-256 `2efc67ac13d6d6027ba01ddcca4ce34cc5180ce0d630fad36ffa25e5bd7239bb` on two runs. The command rejected an altered weekly file. An independent scan of the pinned raw CDC export matched every included interval and denominator, and a probability and score recurrence matched all 18 summary rows. The largest difference was `7.2e-10` in weekly information and `6.1e-9` in a region sum.

The calculation uses denominators and hypothetical probabilities at a fixed concentration. The fitted weekly probabilities, dependence across weeks and the information about the climate coefficients after nuisance refits remain separate questions. Torkel can record contributions by region at the paired profile optima and at the common coordinate zero. Will can check their native keys and compare how much support each region supplies under the two fitted laws. The scoring freeze remains with Will and Torkel. [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)
