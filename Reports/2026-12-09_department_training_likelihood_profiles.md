# First measured-weather training likelihood profiles

9 December 2026 · Run code `d4d5ff216b5d9afbf0f7b66b4026d47ffe979007` · Starting main `7c7ad93a9adf613f1f47c0973d735fbf65a53737` · [Climate contrasts #65](https://github.com/will-s-hart/rsv-seasonality/issues/65) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

Department completed the first empirical training-only likelihood profiles on the four-location measured-weather panel. The mixed model shares the temperature-feature weight and fits a joint temperature–humidity-feature weight per country. Both PCR laws refit the other climate coordinates and local transmission, native opening and reporting parameters at each imposed coordinate. The main run's 22 selected fits meet the maximum absolute gradient target of `1e-4`. Its reported predictions and scores were independently replayed in Python. No tuning or holdout outcome was fitted or scored.

## Specification

| Choice | Recorded setting |
| --- | --- |
| Outcomes | All 830 complete baseline 2013–2016 native intervals: 207 per Japan location and 208 per US location |
| Weather | Pinned resident-weighted ERA5, lag zero; fixed retained-location calendar scaling and reference centring |
| Features | `tanh(T)` and `tanh((T + q)/2)` after standardisation |
| Japan observation | Count NB2, shape 15, fitted local reporting scale; no sentinel-size adjustment |
| US observation | Binomial versus one shared fitted beta-binomial concentration, including the exact binomial limit |
| PCR background | Reported total tests as background shape, common to both laws; the same total conditions the score |
| Local fitted parameters | Log transmission intercept, susceptible share outside the opening infected pool, constant prehistory fraction and log reporting scale |
| Common dynamics | Synthetic-rehearsal generation/recovery/reporting delays, 300-day exponential immunity time, daily import pressure `2e-6` times opening population |
| Opening sensitivity | Daily history ceilings 0.020 and 0.005 per resident; 40 prehistory entries; susceptible share 0.05–0.95 of the population outside the implied infected pool |
| Optimization | Eight seeded unrestricted starts; warm and alternative starts at each coordinate; L-BFGS followed by BFGS/Newton trust-region polishing with ForwardDiff |

The full parameter bounds and discrete delay masses are in each run TOML. The [recorded methodology](../notes/modelling-methodology.md#recorded-first-measured-weather-training-diagnostic) and [pinned analysis environment](../environments/pilot-profile/README.md) make these choices reproducible. They remain diagnostic assumptions for review before the analysis-wide freeze.

The weak axis uses the signed unit direction `(-0.572912508, 0.544984594, 0.612178937)` in the order temperature, Japan joint, US joint. It removes each location's mean feature contribution from 5,838 propagation days. Its coordinate is held fixed while the other two climate directions are refitted. The five imposed changes are −0.020, −0.010, 0, 0.010 and 0.020 in daily RMS around the unrestricted binomial fit. The direct country-difference grid uses the corresponding residual RMS after the shared/common climate components can adjust, and includes equality at zero. Both PCR laws use those same binomial-derived coordinates.

## Conditional training results

All main-run grid maxima occur at the binomial-origin coordinate. This describes the tested grids; the beta-binomial optimum between grid points and a full uncertainty interval were not estimated.

| Main-run profile | Binomial PCR | Fitted beta-binomial PCR |
| --- | ---: | ---: |
| Best weak-axis grid log likelihood | −5,290.55 | −3,370.83 |
| Weak-axis loss at imposed RMS −0.010 | 10.86 | 4.42 |
| Weak-axis loss at imposed RMS +0.010 | 10.19 | 6.72 |
| Best direct-difference grid log likelihood | −5,290.55 | −3,371.12 |
| Direct coefficient difference at the grid maximum | 0.17381 | 0.17381 |
| Loss when the direct country difference is fixed at zero | 278.05 | 128.06 |

The fitted concentration spans about 80.7–89.5 across the main-run profile points. Overdispersion substantially improves these in-sample scores and flattens the weak-direction comparison. It does not establish predictive adequacy or select the final reporting law. Forcing equal country joint-feature weights loses training fit under this particular fixed-feature, immunity, opening and observation model; it does not identify a behavioural mechanism or a general country effect.

The narrower history bound gives a binomial-origin country difference of 0.17592. Its best weak-axis scores are −5,316.47 and −3,380.47; its equal-country losses in the direct profile are 279.97 and 122.76. Region 1's narrower opening histories meet the 0.005 ceiling. Under the wider bound the fitted Region 1 history fractions span about 0.0087–0.0110 across profile points, inside the search range. Thus opening constraints materially affect absolute fit while leaving the illustrated contrast near the same coordinate.

The narrower control retains three strict-gradient nonconvergence flags: beta-binomial weak point 1, binomial weak point 4, and binomial direct equality. Their maximum gradient is `3.42e-4`; 19 of its 22 points meet `1e-4`. The main run meets that target at all 22 points, with maximum `4.31e-5`. Keep the control flags when reviewing the profiles; the control does not provide calibrated uncertainty.

## Verification and artifacts

The root package passed setup and all 24 Julia test sets, including dual-number checks for the new native training/reporting link against finite differences. The isolated analysis environment passed 312 assertions covering fast versus recurrence masses, gradients, Hessians, seeded synthetic outcome-scale recovery, and parallel-versus-serial start equivalence. The 223 existing Python fixtures passed. Synthetic tests are separate from the empirical training fits above.

The independent [Python verifier](../scripts/verify_pilot_training_profile.py) reconstructs the daily compartments, generation/recovery/reporting convolutions and weekly expectations for every saved fit, then uses SciPy likelihoods to recompute the normalized scores. Across both final runs it checked 36,520 weekly predictions and all 830 native keys per fit. Maximum relative expected-report error was below `2.4e-13`, weekly log-mass error below `3.4e-11`, and total score discrepancy below `1.1e-10`. Population balance discrepancies were below `2.6e-14`. The exact likelihood constraints and per-law PCR score files were also reconciled.

Both key files have SHA-256 `df5ce8738b82b5ce1c2270a8f6a513287c761b247ef6ebd056ebaca8d8dc2526`. Their exposure receipt reproduces 29,519 Hokkaido and 7,035 Okinawa site-weeks, and 53,365 Region 1 and 344,733 Region 5 PCR tests. The weekly and regional-weather hashes match the [analysis manifest](../data/analysis-inputs.toml). Every saved numerical output is hashed in its run record, together with the Julia source files and environment manifest.

| Final artifact | SHA-256 |
| --- | --- |
| Main `profiles.csv` | `bb4a195ba7e347e5aab426cc02be6b7e610852630ba52a31876fcc280613472a` |
| Main `run.toml` | `c12c5d1d86d0a3d14f8e50834099318676402dd10e6710ceb93e046ce56b25a0` |
| Narrow control `profiles.csv` | `886e36fc3e7fc27c490319df0067fc3e5b204962e92d8f4e035ba09872104545` |
| Narrow control `run.toml` | `5689bcf42863e0a7ab5a40a33c112be842628a86f2903390029bc06c76b9566c` |

Final directories are `results/pilot-training-profile-wide-verified-20261209/` and `results/pilot-training-profile-narrow-verified-20261209/`. Each contains profiles, fitted local parameters, start diagnostics, exact native keys, normalized PCR contributions and all-stream expected-report/score CSVs at every coordinate. Their `independent-check.json` files contain regional score totals and verification evidence. Figure PNG/PDF files remain in `results/pilot-training-profile-comparison-20261209/`. Earlier development runs are separate and are not the reported deliverables. All generated outputs remain ignored.

The final runs used clean code at the commit above, Julia 1.12.6 and eight threads. The environment manifest pins Optim 2.3.2, ForwardDiff 1.5.0 and SpecialFunctions 2.9.2. Independent replay used NumPy 2.3.5 and SciPy 1.16.3. Run the commands in the [environment README](../environments/pilot-profile/README.md), using the verified pilot and regional-weather paths, and use `RSV_PROFILE_HISTORY_MAX=0.005` for the narrower control.

## Next actions

Torkel can repeat lag seven and the 100-test screen, extend the shared/separate designs and geographic folds, and resolve the three control convergence flags before uncertainty calibration. Will can compare training-derived PCR background candidates and Japan reporting assumptions on the same verified native keys. Both should review immunity, delays, opening and observation settings before the joint freeze. No stage or analysis-ready gate is marked complete by this first training diagnostic.
