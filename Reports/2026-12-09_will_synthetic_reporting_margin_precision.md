# Numerical stability of synthetic PCR reporting-score margins

9 December 2026 · Starting main `73e6ed7b25fd0f50dbc6cb38a7e0c9f10d1779b2` · [Training contrasts #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)

All 24 training winners in the finite-concentration full-grid experiment survived the numerical checks. The closest comparison, seed 20261202 with the native opening and fitted concentration, puts weak +0.000 ahead of weak +0.025 by **0.00420373** log units. Allowing every exported probability to vary within its ten-significant-digit rounding interval still leaves a margin of at least **0.00334416** on that recorded fit grid. The maximum change from reversing the weekly summation order was `7.28e-12` log units. [Original synthetic replay](2026-12-09_will_synthetic_finite_full_readout.md) · [Independent review #200](https://github.com/will-s-hart/rsv-seasonality/pull/200#issuecomment-7551987698)

## Training decisions

Each pair of numbers gives the high-precision leader-to-runner-up margin and the lower bound after allowing for probability rounding against all 22 challengers. Values are shown in pooled training log units.

| Seed | Opening | Binomial margin / lower bound | Fixed-350 margin / lower bound | Fitted margin / lower bound | Winning concentration |
| --- | --- | ---: | ---: | ---: | ---: |
| 20261202 | Long | 1.571573 / 1.570715 | 0.004495 / 0.003637 | 0.004495 / 0.003636 | 350 |
| 20261202 | Native | 0.038863 / 0.038004 | 0.004204 / 0.003345 | 0.004204 / 0.003344 | 350 |
| 20261203 | Long | 0.039219 / 0.038359 | 0.019916 / 0.019056 | 0.019916 / 0.019055 | 350 |
| 20261203 | Native | 2.095086 / 2.094226 | 0.252913 / 0.252053 | 0.252913 / 0.252052 | 350 |
| 20261204 | Long | 0.177513 / 0.176652 | 0.344366 / 0.343506 | 0.344366 / 0.343505 | 350 |
| 20261204 | Native | 1.439602 / 1.438741 | 0.005664 / 0.004804 | 0.005664 / 0.004803 | 350 |
| 20261205 | Long | 0.148589 / 0.147728 | 0.333557 / 0.332696 | 0.031847 / 0.030985 | 299.069756 |
| 20261205 | Native | 0.070608 / 0.069747 | 0.008691 / 0.007830 | 0.020970 / 0.020108 | 299.069756 |

The eight selected concentrations also survive the rounding check at their winning candidates. Their smallest lower margin against another concentration or the binomial-limit decision is 0.52338 log units. The exact score comparisons establish the ordering on this simulated grid at the recorded nuisance fits. The small gaps still describe weak discrimination between nearby candidates. Will and Torkel can retain full-precision score differences on the agreed training keys when they compare the empirical reporting laws and opening assumptions. [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Verification and reproduction

The audit verifies the three digests from #200 and rescores all 8,464 recorded location fits on their 208 training weeks. It uses the same 23 candidates, two locations, two openings and 23 concentration choices, including the exact binomial limit. Forward, reversed and compensated sums recover all leaders and runners-up. Independent log-gamma evaluation at 50 and 80 decimal digits reproduces the 24 margins to within `7.33e-11` log units of the compensated double-precision results. The score differences omit the per-week binomial coefficients shared by every candidate and reporting law.

The rounding bound uses the fact that the absolute derivative of either weekly log mass with respect to log odds is at most the observed test count. In the binomial law the derivative is positives minus expected positives. In the beta-binomial law, the derivative of each positive or negative rising-factorial term has magnitude at most one. Multiplying the base odds by the recorded reporting factor adds a constant to log odds, so the same bound applies after that adjustment. The checker bounds the log-odds shift from the maximum relative probability rounding error of `5e-10`, multiplies it by the test count, and sums across both locations. For the fitted rule it allows all recorded concentration scores to move and includes the existing `1e-6` rule for preferring the exact binomial limit. The interval centers use compensated double-precision scores. The independent high-precision calculation checks the observed numerical error at the leading pairs. All opening states, intercepts, odds multipliers, and weekly counts stay fixed. Changes to the fitted nuisance trajectories or grid are outside this calculation. [Audit script](../scripts/audit_synthetic_reporting_margins.py) · [Original replay and digest definitions](2026-12-09_will_synthetic_finite_full_readout.md#design-and-replay)

Use the sample and fit directories from #200. The inputs are the finite-concentration simulated observations and trajectories, plus their recorded training-fit rows. The following run used Python 3.12.14, NumPy 2.3.5, SciPy 1.17.0 and mpmath 1.3.0.

```sh
python -B scripts/audit_synthetic_reporting_margins.py "$SAMPLES" "$FITS" > margin-50.csv
python -B scripts/audit_synthetic_reporting_margins.py --precision 80 "$SAMPLES" "$FITS" > margin-80.csv
cmp margin-50.csv margin-80.csv
sha256sum margin-50.csv
```

Both output files reproduced SHA-256 `811eb2522cf8554b1874831782832b96d06d3ff8a7c4b8f9e4c807804de6996c`. A changed control file failed before output. All 223 Python fixtures and Julia 1.11.2 package setup passed.
