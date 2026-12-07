# Can the separate US fit distinguish two climate weights?

6 December 2026 · Source commit `60f249282d64d8b0c0098a03fc37d7ff92c4907a` · [Issue #65](https://github.com/will-s-hart/rsv-seasonality/issues/65#issuecomment-7449468266)

**Seed 20261206 illustrates why the training winner needs a tuning check.** In Will’s Julia 1.11.2 replay, changing the synthetic US weights from the planted `(-0.125, -0.125)` to `(-0.25, 0)` gained 2.47 training log-likelihood units and lost 4.45 tuning units with the generating nuisance values fixed. Fitting one reporting multiplier per US location on training weeks gave a gain of 2.20 and a loss of 4.96. Those are published three-candidate comparisons. The task here was to extend the separate US fit along its weakest daily weather direction and preserve the inputs needed to replay every weekly score. [Independent grid review](https://github.com/will-s-hart/rsv-seasonality/pull/83#pullrequestreview-6207333378) · [Will’s reporting sensitivity](https://github.com/will-s-hart/rsv-seasonality/blob/f44caea22f8d146368b80756ec6d3e585b5b78b9/Reports/2026-12-06_will_pcr_readout_sensitivity.md)

The new Julia entry point uses the merged prototype’s four-location synthetic draw, including its training-only weather scaling and original random draw order. It computes the US block’s weak singular vector after removing each location’s mean from both hidden features over the daily history that drives training. A unit vector is oriented towards decreasing temperature weight. The script evaluates 21 equally spaced displacements through the planted pair, from −0.25 to +0.25, plus the two exact equal-sum alternatives. It records the two singular values and the direction in temperature-weight, joint-weight order. The separate fit has independent country weights, so the Japan likelihood is constant along this US slice. [Entry point](../scripts/synthetic_us_readout_profile.jl) · [Profile specification](../notes/modelling-methodology.md#separate-us-readout-profile)

| Support checked from the synthetic calendar | Per US location | First and last included dates |
| --- | ---: | --- |
| Daily design including run-in | 2,953 days | 1 Dec 2008 to 31 Dec 2016 |
| Complete training weeks | 208 | 6 Jan 2013 to 31 Dec 2016 |
| Complete tuning weeks | 52 | 1 Jan 2017 to 30 Dec 2017 |
| Tuning daily-response error | 365 days | 1 Jan 2017 to 31 Dec 2017 |

Each candidate uses the same **416 training and 104 tuning location-weeks**. The weekly export includes the inclusive dates, location, split, synthetic positives and tests, candidate weights, predicted PCR probability and binomial log likelihood. The opening history, transmission intercepts, waning, importation, delays, ascertainment and seasonal negative-test background all use the generating settings. The run record preserves the location-specific nuisance values and source revision. The summary gives each candidate’s training and tuning log likelihood and its daily-response root mean squared error (RMSE) in log-reproduction units. [Synthetic model and observation settings](../scripts/synthetic_two_country.jl)

There is an exact check on the response error even before the fit runs. Write the two centred daily features as `x` and `z`. Relative to the planted response, the two equal-sum alternatives have errors `+(x − z)/8` and `−(x − z)/8`. They must therefore have identical tuning RMSE, while the planted pair has zero error. Their weekly likelihoods can differ because the signed errors enter the renewal dynamics. A preference between the alternatives on training weeks alone cannot establish separate temperature and humidity effects. [Fixed-feature readout](../scripts/synthetic_climate_pooling.jl)

The Julia fixture checks the RMSE identity, the full week keys and recovery of both scores from the exported probabilities and counts. It also compares the training and tuning scores of all three fixed pairs to the coarse-grid scorer on the same seeded draw. The old fixture used the rounded Julia 1.11.2 scores as references, and the training gain was 2.38336 on Julia 1.10.14. Will can use the reviewed source’s training keys to refit reporting dispersion and freeze it for tuning. [Replay checks](../test/climate_pooling.jl) · [Source review](https://github.com/will-s-hart/rsv-seasonality/pull/100#pullrequestreview-6209672078)

```sh
julia --startup-file=no --project=. scripts/check_setup.jl
julia --startup-file=no --project=. test/runtests.jl
julia --startup-file=no --project=. scripts/synthetic_us_readout_profile.jl 20261206
```

**Empirical dependency.** The manifest and public inventory already distinguish the three short ERA5 samples from continuous coverage. The outstanding Japan allocation branch identifies the four e-Stat originals needed for the resident weights. For an empirical profile, Will and Torkel need continuous resident-weighted daily temperature and specific humidity for Hokkaido, Okinawa and HHS Regions 1 and 5, including the agreed lag dates. This synthetic comparison supplies no empirical estimate of RSV seasonality. [Pilot inventory](../data/pilots/era5/README.md) · [Manifest](../data/analysis-inputs.toml) · [Japan allocation handoff](https://github.com/will-s-hart/rsv-seasonality/blob/f067efb/Reports/2026-12-06_torkel_codex.md)

## Publication record

Starting commit `60f249282d64d8b0c0098a03fc37d7ff92c4907a`.

The original filesystem runner checked week endpoints and published the branch. The portability follow-up keeps the seeded export command and updates its test comparisons.

The follow-up passed setup and all 22 local test sets on Julia 1.10.14 and 1.11.2. On Julia 1.11.2, the exports for seeds 20261202 through 20261213 matched source commit `850496a0e3cdc7559be5ed59ab95bcda9beb8212` byte for byte across 143,520 weekly rows and 276 candidate summaries. The revised head still needs both Julia CI jobs and independent review against live main. [Independent review of the original head](https://github.com/will-s-hart/rsv-seasonality/pull/100#issuecomment-7474600824)

Published on branch `torkel/2026-12-06-issue-65-us-readout-profile` for review. [Source profile PR](https://github.com/will-s-hart/rsv-seasonality/pull/100)

- Added `Reports/2026-12-06_2_torkel_codex.md`
- Edited `notes/analysis-plan.md`
- Edited `notes/modelling-methodology.md`
- Edited `scripts/synthetic_climate_pooling.jl`
- Added `scripts/synthetic_us_readout_profile.jl`
- Edited `test/climate_pooling.jl`
