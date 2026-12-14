# Faster bounded calibration of fixed beta-binomial predictions

12 December 2026 · [Starting main `5e8472664e8cac8771142b41857ddfa235b858e6`](https://github.com/will-s-hart/rsv-seasonality/commit/5e8472664e8cac8771142b41857ddfa235b858e6) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The bounded beta-binomial fit now uses each interval’s probability range to tighten its likelihood upper bound. At the released Region 5 test volume, three synthetic calibrations took 4.0–6.7 seconds, compared with 6.5–20.6 seconds using the earlier bound. Every case attained a score within the requested `1e-6` log units of the reported upper bound. The fit still permits multiple near-optimal multipliers. [Bounded fitter](../src/beta_binomial_calibration.jl) · [Earlier derivation](2026-12-12_will_pilot_beta_binomial_bounded_fit.md)

## Curvature bound

For a calibration week, write $z$ for its fixed log odds plus the common log multiplier and $p=1/(1+e^{-z})$. The terms that depend on $z$ have the form $\log(p+c)$ for positive tests and $\log(1-p+c)$ for negative tests, for nonnegative rising-factorial indices scaled by the concentration. Each term has a second derivative bounded above by $1/4$. Both $c=0$ terms are concave. For $z\le 0$, $1-p$ is concave and so is $\log(1-p+c)$. For $z\ge 0$, the corresponding conclusion holds for $\log(p+c)$.

On an interval entirely below zero, only the terms with positive-test indices greater than zero can add positive curvature. Above zero, only the corresponding negative-test terms can. Across zero, count the larger group because at each point at most one group can contribute positive curvature. The two groups may differ greatly in size at low positivity. Add the bounds over weeks and apply the same midpoint likelihood and derivative inequality to each subinterval. [Implementation](../src/beta_binomial_calibration.jl)

## Validation

| Target exposure | Fixed concentration | Earlier bound, s | Interval-specific bound, s |
| --- | ---: | ---: | ---: |
| HHS Region 1, 208 weeks and 53,365 tests | 35 | 1.53 | 0.78 |
| | 350 | 1.01 | 0.60 |
| | 3,500 | 0.83 | 0.51 |
| HHS Region 5, 208 weeks and 344,733 tests | 35 | 20.65 | 6.68 |
| | 350 | 10.67 | 4.30 |
| | 3,500 | 6.51 | 4.02 |

The table gives one warmed Julia 1.11.2 measurement per cell on the same runner. The two exposure vectors come from the pinned baseline calibration export. The probabilities and positive counts are synthetic. An independent SciPy calculation compared the log-beta likelihood at both endpoints and at maxima isolated on a 4,097-point derivative scan. All six reference scores fell within the bounded fits’ score intervals to $2\times10^{-9}$ log units. The largest difference from the revised attained score was $1.04\times10^{-7}$ log units.

The same calculation checked 97 additional small synthetic fits covering mixed probabilities, five concentrations from 0.5 to 3,500, four brackets, and all-negative and all-positive cases. It found two cases with two peaks, and the largest attained score difference was $8.75\times10^{-8}$ log units. A 60-digit beta-function calculation checked both peaks in the new three-week regression fixture. The fitter chose the better peak at log multiplier 1.980909 with score −74.55067142075535. Julia 1.11.2 and 1.12.6 each passed setup and all 25 root test sets, including 32 bounded-fit assertions. [Regression fixture](../test/beta_binomial_calibration.jl)

## Reproduction

From the [pinned staged release](../data/README.md#pilot-release-receipt-index), export the US fold’s held calibration input and use its ordered test denominators. This command writes the released calibration export in the scoring workspace. The benchmark reads only the location and test-denominator columns. [Calibration input rules](../notes/pilot/pilot-geographic-holdouts.md#observation-files-for-fitting-and-tuning)

```sh
python3 -B scripts/export_pilot_fit_observations.py "$PILOT_BUNDLE" \
    --target us --purpose calibration --screen baseline > "$CALIBRATION_CSV"
julia --startup-file=no --project=. scripts/check_setup.jl
julia --startup-file=no --project=. test/runtests.jl
```

For each ordered location vector $n_i$, starting at $i=1$, set $p_i=0.07+0.06\cos(2\pi(i+8)/52)$ and use the integer count nearest $n_i\,1.25p_i/(1-p_i+1.25p_i)$. For each fixed concentration in the table, construct `USObservation(PCR, count, ReportedTests(PCR, n))` and `BetaBinomialPositivity(p, concentration)` vectors. Time `fit_beta_binomial_scale(observations, models; log_bounds=(-2.0, 2.0))` after compiling it on one synthetic week. Repeat with the same inputs on the starting commit for the earlier bound.

If Will and Torkel select this law for the pilot, Torkel can supply the fixed prediction and producing record. Will can verify the held calibration export and record the agreed bracket, concentration, fit and score gap before any empirical scoring. [Calibration delivery receipt](2026-12-11_will_pilot_calibration_delivery_receipt.md)
