# A fixed-concentration PCR calibration can have two likelihood peaks

11 December 2026 · Will · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

A single multiplier on the odds of fixed weekly predictions can produce two local maxima under a beta-binomial likelihood. In a two-week fixture, the score derivative has opposite signs at the ends of the calibration bracket, yet bisection finds a peak 1.847 log units below another candidate. The concentration stays fixed at 350 throughout. The fixture informs the choice of optimizer if Will and Torkel include beta-binomial calibration. The pending [NB2 and binomial fitter](https://github.com/will-s-hart/rsv-seasonality/pull/281) uses bisection on a decreasing score derivative, which remains valid for those two laws.

## Two synthetic calibration weeks

Each week has 100 tests, with fixed positive probabilities 0.05 and 0.95. The fitted log multiplier \(x\) maps each fixed probability \(p_0\) to \(p(x) = \operatorname{logit}^{-1}(\operatorname{logit}(p_0) + x)\). Both rows use the same \(x\) in the interval \([-3, 4]\). The rows deliberately put predictions and outcomes far apart to test the optimizer. No measured trajectory, calibration outcome or held evaluation was used.

| Fixture and candidate | Log multiplier | Beta-binomial log likelihood | Second derivative |
| --- | ---: | ---: | ---: |
| 50/100 and 50/100, left peak | −2.685759 | −89.645679 | −15.878 |
| 50/100 and 50/100, local minimum | 0.000000 | −109.155540 | +12.365 |
| 50/100 and 50/100, right peak | +2.685759 | −89.645679 | −15.878 |
| 49/100 and 50/100, left peak | −2.687515 | −87.594162 | −15.915 |
| 49/100 and 50/100, local minimum | +0.024136 | −107.429357 | +12.155 |
| 49/100 and 50/100, right peak | +2.636618 | −89.440804 | −15.610 |

Bisection on the full bracket selects the right peak in the second fixture. With the same inputs, binomial calibration has one peak per fixture at log multipliers 0 and −0.105125. The derivative there is a sum of observed minus expected positives, and its derivative is strictly negative.

For a beta-binomial week, the log mass is concave in its probability because its probability-dependent factors are \(\kappa p + j\) for the successes and \(\kappa(1-p) + j\) for the failures, with fixed concentration \(\kappa\). The shared odds multiplier applies a different nonlinear map to each week's probability. The odds-scale curvature can be positive, as at both local minima above. A tangent to each weekly log mass bounds that term over the probability range reached on an interval of \(x\). Summing those upper bounds over each of 8,192 subintervals gives a maximum upper bound within 0.0043 log units of the best candidate in each fixture, in Float64 arithmetic.

## Reproduction and next action

```sh
julia --startup-file=no --project=. scripts/synthetic_beta_binomial_calibration_modes.jl
```

The command uses the package likelihood, evaluates analytic derivatives of the finite products and checks the stationary points with central differences. An independent SciPy 1.17.0 calculation used log-beta masses and digamma derivatives. Across the six stationary points, the maximum coordinate discrepancy was \(3.64 \times 10^{-12}\) and the maximum score discrepancy was \(1.26 \times 10^{-12}\). Julia 1.11.2 and 1.12.6 produced identical tables with SHA-256 `0c9a7e6e3474cb30b64eaf418f3fc29c455b99d418d7bc640fbb98f270d76a8c`. Package setup, all 23 root test sets and 265 Python fixtures passed. The result establishes a numerical failure mode for the optimizer, and the actual pilot profile remains unmeasured.

If fixed-concentration beta-binomial calibration is selected, Will can compare all admissible peaks and interval endpoints on the independently pinned target calibration records and carry competing maxima to the joint scoring decision. Torkel can supply the fixed predictions and producer digest. Both owners still need to agree the concentration source, allowed multiplier range and scorer policy. [Calibration receiving proposal](https://github.com/will-s-hart/rsv-seasonality/pull/283)
