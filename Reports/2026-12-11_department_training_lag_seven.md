# Seven-day weather-lag training sensitivity

11 December 2026 · Run code `07bca164a5f9bc36e8a0a685e7e514f387d9a3df` · [Training contrasts #65](https://github.com/will-s-hart/rsv-seasonality/issues/65) · [Pilot freeze #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The seven-day weather lag gives lower training likelihoods than contemporaneous weather under both PCR reporting laws in the four-location mixed model. Allowing different Japan and US joint-feature weights still improves the tested training-grid scores. These are empirical training diagnostics under the [first profile specification](2026-12-09_department_training_likelihood_profiles.md); no tuning or holdout outcome was fitted or scored, and no final lag or reporting law is selected here. The lag-seven binomial equality point retains an explicit convergence flag.

## Matched specification

Only the weather lag changes from the wider-history lag-zero run. Both runs use the same 830 complete 2013–2016 native intervals, 5,838 continuous propagation location-days, mixed climate readout, eight seeded starts, 1,000-iteration budget and history ceiling 0.020 per resident per day. Japan retains NB2 shape 15 without a sentinel-size offset; US PCR retains reported tests as background under paired binomial and fitted beta-binomial laws. Opening, transmission and reporting nuisance parameters are refitted at every coordinate.

The comparison matched the script, source and environment digests, all input hashes, exact observation/key bytes, bounds, delay masses, immunity, importation, reference scaling and native propagation dates. Scaling and response centring remain based on the same unshifted retained-location 2013–2016 weather calendar. Propagation day `d` now uses weather from `d − 7`; the design direction and RMS conversion are recomputed from those predictors. The signed weak direction is `(-0.572911673, 0.544831408, 0.612316056)` in temperature, Japan joint and US joint order, with daily RMS per coefficient unit `0.05905662` versus `0.05900625` at lag zero.

## Conditional results

All grid maxima occur at their own binomial-origin coordinate. For beta-binomial PCR these are grid maxima rather than unrestricted optima between points. The direct country coefficient at that coordinate rises from 0.17381 at lag zero to 0.20396 at lag seven.

| Diagnostic | Lag zero, binomial | Lag seven, binomial | Lag zero, beta-binomial | Lag seven, beta-binomial |
| --- | ---: | ---: | ---: | ---: |
| Best weak-axis grid log likelihood | −5,290.55 | −5,371.03 | −3,370.83 | −3,412.17 |
| Weak-axis loss at RMS −0.010 | 10.86 | 9.91 | 4.42 | 4.58 |
| Weak-axis loss at RMS +0.010 | 10.19 | 9.45 | 6.72 | 4.98 |
| Best direct-difference grid log likelihood | −5,290.55 | −5,371.03 | −3,371.12 | −3,412.31 |
| Loss at equal country joint-feature weights | 278.05 | 339.22* | 128.06 | 152.59 |

The weak-grid best score falls by 80.48 binomial and 41.34 beta-binomial log units at lag seven. The fitted beta-binomial concentration spans 77.66–86.80 across its lag-seven points. Overdispersion again flattens the profiles. Differences in these in-sample scores neither establish predictive adequacy nor identify a behavioural mechanism. Each lag has its own grid origin and weak direction, so the table compares their specified diagnostics rather than pointwise identical climate functions.

**Convergence limit (*).** Twenty-one of the 22 saved lag-seven fits meet the maximum absolute gradient target `1e-4`. Binomial direct equality has gradient `4.85e-4`, so its saved `converged` field remains false and the associated penalty is provisional. An additional 500 Newton trust-region iterations with the full ForwardDiff Hessian left the gradient at `4.37e-4` and changed the score by less than `1e-10`; this did not replace or relabel the saved fit. All other selected gradients are below `7.7e-6`. Opening-history fractions remain inside the wider search bounds; Region 1 spans 0.00765–0.01148 per day. The narrower-history lag-seven control was not run.

## Verification and reproduction

Setup and all 24 root Julia test sets passed, including dual-number versus finite-difference gradient checks. All 312 pinned profile-environment assertions passed, including Hessians, synthetic recovery and concurrent-versus-serial starts. These synthetic tests are separate from the empirical results above. Julia was 1.12.6 with eight fit threads; the existing manifest pins Optim 2.3.2, ForwardDiff 1.5.0 and SpecialFunctions 2.9.2.

The independent Python renewal/SciPy replay checked every one of the 18,260 saved lag-seven weekly predictions and all 830 native keys per fit. Maximum relative expected-report error was `2.21e-13`, weekly log-mass discrepancy `3.66e-11`, total score discrepancy `1.15e-10` and population balance discrepancy `2.42e-14`. Replaying the lag-zero reference also passed. Both key files have SHA-256 `df5ce8738b82b5ce1c2270a8f6a513287c761b247ef6ebd056ebaca8d8dc2526`; exposures remain 29,519 Hokkaido and 7,035 Okinawa site-weeks, and 53,365 Region 1 and 344,733 Region 5 PCR tests. NumPy was 2.3.5 and SciPy 1.16.3.

```sh
julia --startup-file=no --threads=8 --project=environments/pilot-profile \
  scripts/pilot_training_profile.jl "$PILOT_BUNDLE" "$REGIONAL_WEATHER" \
  results/pilot-training-profile-lag7 baseline 7 8 1000
python3 -B scripts/verify_pilot_training_profile.py \
  "$PILOT_BUNDLE" "$REGIONAL_WEATHER" results/pilot-training-profile-lag7
```

Use the existing pinned environment and a new output directory. On this host the writable package cache was `/tmp/rsv-pilot-profile-julia-depot`, supplied through `JULIA_DEPOT_PATH`; no dependency versions changed. The verified bundle was `data/processed/first-panel-department-20261209/` and the weather file was `data/processed/first-panel-weather-department-20261207/weather_daily.csv`.

| Saved artifact | SHA-256 |
| --- | --- |
| `run.toml` | `8c1f261245a3080dc6ebfacf15e89ef6e96a3ea6d48cc8a9c33591107330f2b1` |
| `profiles.csv` | `cd3834d62936ef1aa5f7cec79427d7cdb3e457ebf46b5e735db634902ea8d392` |
| `parameters.csv` | `a1ca31f32547f162fc00031fbf95f98f4e657a0185ba7c0cb0ca6bcd92fc615d` |
| `independent-check.json` | `aea6db400d0253b932c3fd5faec6b3a57937874b43b0acf609a19fc44194497e` |

The producing directory is `results/pilot-training-profile-lag7-20261211/`. The run record hashes every numerical member and the source/environment files and records a clean checkout. Comparison JSON and PNG/PDF plots, their plotting script and the supplementary Newton probe/log are in `results/pilot-training-lag-comparison-20261211/`; the figure marks the flagged equality point. Generated outputs remain outside Git. This report and the plan/method updates are a separate deliverable stacked on draft [#212](https://github.com/will-s-hart/rsv-seasonality/pull/212).

Torkel's next concrete fit is the 100-test screen with the same continuous propagation and exact likelihood keys; the unresolved equality gradient and narrower-history lag-seven control remain numerical follow-ups. Will can reconcile the per-location score members and compare reporting/background assumptions on those keys. The shared/separate and geographic-fold comparisons and joint observation, opening, transfer and scoring freeze remain open. No stage is marked complete.
