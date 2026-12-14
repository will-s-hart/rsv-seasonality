# Fit one held-location observation multiplier on fixed predictions

11 December 2026 · [Starting main `4be67303ac96ddd9cfb625b0058de4d15eaeaaa0`](https://github.com/will-s-hart/rsv-seasonality/commit/4be67303ac96ddd9cfb625b0058de4d15eaeaaa0) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The held-location calibration rehearsal now uses the package’s `fit_observation_scale` and `scale_observation` functions. The fit receives only the selected calibration observations and their fixed predictions for one location. For Japan NB2 it scales the expected weekly count at fixed shape. For US binomial positivity it scales the odds at fixed reported tests. Both log-scale scores decrease with the multiplier, so bisection finds the single interior root when the caller’s prespecified bounds bracket one. Bounds without an interior root produce an explicit error. [Protocol for the separate calibration](../notes/modelling-methodology.md#climate-transfer-in-the-four-location-pilot) · [Package implementation](../src/observation_link.jl)

The fitter rejects a slice containing both Japan NB2 and US binomial observations or both US PCR and antigen observations. The calling export identifies the calibration location for all rows. Regression fixtures cover both mixed cases and recover the expected multiplier from an antigen-only slice. [Independent review](https://github.com/will-s-hart/rsv-seasonality/pull/281#issuecomment-7646959248)

Unit scaling preserves each binomial probability exactly. Near the limits of the working precision, the odds transform forms the smaller tail directly and rejects a result that rounds to a boundary. Supply higher-precision probabilities and scales in that case. The binomial score uses the smaller scaled tail directly. For a scaled probability above one-half, the score subtracts the observed negative-test count from its directly computed expectation. This preserves the small contribution of nearly all-positive weeks. The fit verifies that the returned scale keeps each calibration probability interior. For NB2, the score uses the reciprocal mean-to-shape ratio if the direct ratio overflows. [Numerical review](https://github.com/will-s-hart/rsv-seasonality/pull/281#issuecomment-7663410054)

Build the calibration slice from the [held target's training export](../notes/pilot/pilot-geographic-holdouts.md#observation-files-for-fitting-and-tuning). When the producer has selected an observation law, apply the same multiplier to the target’s fixed predictions on the verified common-week score calendar. Record the law, fitted multiplier, bounds, calibration keys, and fixed prediction digest. Keep the calibration and blind reporting rules separately named. [Paired scoring receipt](../scripts/verify_pilot_score_delivery.py)

```julia
scale = fit_observation_scale(calibration_observations, calibration_predictions;
                              log_bounds=(-4.0, 4.0))
calibrated_predictions = scale_observation.(fixed_evaluation_predictions, scale)
```

The bounds in the example match the synthetic rehearsal. Will and Torkel still need to choose the empirical law, bounds and other freeze settings for each comparison. The fit supports the two synthetic-rehearsal laws. A fixed-concentration beta-binomial calibration remains a separate method.

## Verification

On Julia 1.11.2, the main baseline and the new implementation produced byte-identical synthetic tables across 12 seeds, four locations and the stable and changed reporting scenarios. The synthetic loop verified that replacing the evaluation outcomes leaves the calibration multiplier unchanged. It produced 96 summary rows and 29,856 weekly replay rows. Analytical fixtures recover a multiplier of two for both laws, validate error cases, and match dual-number derivatives of the scaled score to central differences. Julia 1.11.2 and 1.12.6 both passed setup and all 24 package test sets. [Synthetic scenario and intervals](../notes/synthetic/synthetic-two-country-renewal.md#target-observation-scale-calibration)

The 12 December refresh reproduced both synthetic table digests and passed package setup and all 25 root test sets on Julia 1.11.2 and 1.12.6, including 26 fixed-prediction calibration assertions.

The 13 December refresh reproduced both table digests across the same 12 seeds. The binomial fixtures check both floating-point endpoints, exact unit scaling and its derivative, a finite score for 99 positive tests out of 100 after doubling the odds at the nearest interior Float64 to one, and a finite 1-out-of-100 log likelihood after halving the smallest positive Float64 odds in BigFloat. With the original review bracket `(-4, 709)`, the NB2 fit for 20 reports against a fixed mean of 10 and shape of 15 returns a multiplier of 2 to within `1e-9`. A small-shape fixture also exercises overflow of the ratio alone.

A second 13 December regression balances one positive PCR test at `prevfloat(1.0)` with one negative PCR test at `eps()/4`. The Float64 fit recovers the analytical multiplier of about 1.41421356237 to within `1e-10`, agrees with the same fit in BigFloat, and retains both scaled probabilities inside (0, 1). The dual-number score gradient at this root agrees with a central difference. [Independent review](https://github.com/will-s-hart/rsv-seasonality/pull/281#issuecomment-7667922942)

The NB2 application and fit now reject an overflowed scaled mean or a positive mean rounded to zero. The fit checks representability at its final multiplier, so intermediate trial scales still use the stable score. Both cases from the independent review produce a higher-precision diagnostic in Float64. In 256-bit BigFloat they recover multipliers of 2 and 15/112 with positive finite fitted means and finite likelihoods. Unit and zero-mean behaviour and the binomial fit checks remain covered. [Independent review of the NB2 cases](https://github.com/will-s-hart/rsv-seasonality/pull/281#issuecomment-7672784812)

| Synthetic artifact | SHA-256 |
| --- | --- |
| `summary.csv` | `99c7c18e273c88cc512b3db39d6fb506654eda5a15d18964080619e02fefc909` |
| `weekly_replay.csv` | `b5b0c862e14f2ae4ea7352c1a806a33438f9181ffafdd5be996bedd0754a8677` |

```sh
julia --startup-file=no --project=. scripts/check_setup.jl
julia --startup-file=no --project=. test/runtests.jl
julia --startup-file=no --project=. scripts/synthetic_target_observation_calibration.jl
```

Torkel can supply the fixed target predictions and their exposure and run digests. Will can apply the selected observation calibration to complete target training intervals only and keep the comparison in the common-week scoring receipt. The empirical calibration and evaluation have yet to run. [Pilot release handoff](https://github.com/will-s-hart/rsv-seasonality/issues/108)
