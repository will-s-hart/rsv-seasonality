# Bounded odds calibration for fixed beta-binomial predictions

12 December 2026 · [Starting main `4d2ffbd2fdb42f5e0afb9dadc4c55dbebe63ddfa`](https://github.com/will-s-hart/rsv-seasonality/commit/4d2ffbd2fdb42f5e0afb9dadc4c55dbebe63ddfa) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

Given one location’s tested training weeks and fixed beta-binomial predictions, the fitter applies one log-odds multiplier with concentration fixed. It compares the ends of the prespecified interval and subdivides until the largest remaining likelihood bound is within the requested score tolerance of the best value found. This covers cases in which a single root search can stop at the lower peak. The result records the multiplier, the attained log likelihood and its numerical upper bound. The tolerance covers the score and permits distinct near-optimal multipliers. [Motivating fixture #290](https://github.com/will-s-hart/rsv-seasonality/pull/290) · [Implementation](../src/beta_binomial_calibration.jl)

With two weeks of 100 tests, predicted positivity of 0.05 and 0.95, concentration 350 and detections of 49 and 50, the independent 60-digit reference gives two peaks:

| Peak | Log-odds multiplier | Log likelihood |
| --- | ---: | ---: |
| Left | −2.68751517 | −87.5941617851 |
| Right | +2.63661811 | −89.4408044706 |

The score difference is 1.8466426855 log units. The bounded fit selects the left peak. With 50 detections in both weeks the two peaks tie. With all negative or all positive tests in one week the fit selects the appropriate bound. These are synthetic checks.

## Bounding the fit

For one week, write $z$ for its fixed log odds plus the common log multiplier. The terms that depend on the multiplier are $\log(p+c)$ and $\log(1-p+c)$, with $p=1/(1+e^{-z})$ and $c$ equal to a rising-factorial index divided by concentration. Each term is a shifted softplus minus softplus of $z$, up to constants and affine limits. Its second derivative is therefore at most $1/4$. Summing over $N$ reported tests bounds the full score on an interval of radius $r$ by $L(m)+r|L'(m)|+Nr^2/8$, with $m$ the midpoint. The implementation uses the package likelihood for $L$ and the rising-factorial derivative for $L'$. Floating-point rounding applies to the returned gap. Distinct multipliers can have the same score.

The gradient check exposed a derivative error at equal log weights in the existing beta-binomial likelihood. The softplus and log-sum expressions now select the same branch for both terms at equality. The scaled likelihood’s forward derivative agrees with central differences on both sides and at equality. [Likelihood implementation](../src/observations.jl) · [Regression fixtures](../test/beta_binomial_calibration.jl)

## Reproduction

```sh
julia --startup-file=no --project=. scripts/check_setup.jl
julia --startup-file=no --project=. test/runtests.jl
```

The full package suite passed on Julia 1.11.2 and 1.12.6. A separate SciPy log-beta and digamma calculation compared 26 synthetic cases and 297 input weeks, including a 208-week target example, concentrations from 0.01 to 5,000, and constrained endpoint fits. The reference compared both bounds and all roots isolated on a 4,097-point log-odds scan. All reference scores lay within the Julia score intervals to $5\times 10^{-10}$ log units. The largest difference between attained and reference scores was $1.78\times 10^{-8}$ log units, and the maximum returned gap was $9.93\times 10^{-7}$. Both installed Julia versions emitted identical result bytes. The exact two-peak calculation also agreed with the independent 60-digit beta-function reference. [Executable core fixtures](../test/beta_binomial_calibration.jl)

For empirical calibration, Torkel can supply the fixed target prediction and pinned producing record. If Will and Torkel select this law, they can agree the concentration and multiplier bounds before Will fits one multiplier per target on its complete training weeks, records the gap, and applies it on the common scoring calendar after the freeze. [Common-week scoring and calibration](../notes/pilot/pilot-geographic-holdouts.md)
