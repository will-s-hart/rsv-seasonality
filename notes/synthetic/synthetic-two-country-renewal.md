# Synthetic two-country renewal check

30 November 2026. All inputs and outcomes on this page are synthetic. They test the renewal code, the observation link and the likelihood geometry. They provide no evidence about RSV, Japan or the US. [Renewal implementation](../modelling-methodology.md#daily-renewal-implementation) · [Script](../../scripts/synthetic_two_country.jl)

## Design

`scripts/synthetic_two_country.jl` simulates two Japan-like and two US-like locations from 1 December 2008. This gives four years of burn-in before 2013. Each location is observed on its source calendar: Japan Monday–Sunday diagnosis weeks from 31 December 2012, and US Sunday–Saturday MMWR weeks from 30 December 2012. Both calendars have 365 weeks to 2019 W52, matching the [weekly export](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/audits/weekly-observations-2013-2019.md#week-boundaries-and-release-timing).

| Element | Synthetic choice |
| --- | --- |
| Weather | Daily temperature: annual cosine plus AR(1) anomalies (0.8 autocorrelation, 2 °C innovations). Specific humidity is seasonal relative humidity times saturation specific humidity, so it covaries with temperature as in real data. The four settings are a cold northern location and a hot, humid southern location (Japan-like), and two continental winter-cold locations (US-like). |
| Climate response | Placeholder for Torkel's network: a positive-definite quadratic distance from a low-transmission point (18 °C, 9 g/kg) in standardized temperature and humidity. This is the behaviour-informed comparator form. It is centered over all location-days in the 2013–2016 training years and multiplied by a climate scale (truth 1). |
| Dynamics | Hazard incidence link. Generation interval: Erlang, continuous mean 7.0 days, discrete mean 7.5 days, matching the RSV household serial interval ([Vink et al. 2014](https://doi.org/10.1093/aje/kwu209)). Recovery time: discrete mean about 10.5 days. Mean immunity of 300 days. Births 0.75–1.2% per year with a constant population. Location intercepts give reproduction potential 1.75–1.85 at the centered response. Constant importation of 2 × 10⁻⁶ N per day. |
| Japan observation | NB2 sentinel reports (shape 15), with ascertainment 4–6 × 10⁻³ reports per infection and an infection-to-diagnosis delay of mean 5.5 days. |
| US observation | Positive and negative PCR tests are independent Poisson counts. The positive mean is ascertainment (2 × 10⁻⁴ or 6 × 10⁻⁵ per infection) times delayed incidence. The negative mean is 1,500 or 2,500 tests per week with a ±40% winter-peaking seasonal cycle. Positives given the reported total are fitted with the [conditional positivity link](../modelling-methodology.md#daily-renewal-implementation). |

Run with the default seed 20261130. Tables are written to `results/synthetic-two-country/seed-20261130/`, which Git ignores, together with `run.toml` recording the commit, Julia version, seed and timing.

## Results for seed 20261130

Run on 30 November 2026 at commit `1193168` with no tracked changes, on Julia 1.11.2. It took 3 minutes 10 seconds. `--quick` gives coarser searches and fewer replicates in about a minute.

**Seasonal timing.** The shared quadratic response and the common renewal dynamics produce winter epidemics in the cold Japan-like location (expected peaks in mid-February to mid-March) and both US-like locations (February). The hot, humid Japan-like location has expected peaks from 8 August to 30 September. June–September carries 40–94% of each season's expected reports, against at most 0.3% elsewhere. Seasonal contrasts across countries can therefore come from one shared response once each location's weather is passed through it. This illustrates the model's capacity and does not test the hypothesis.

**US conditional positivity.** Scaling the US ascertainment and the RSV-negative testing by the same factor (0.25 or 4) left the log-likelihood unchanged to the printed precision. Scaling the ascertainment alone reduced it by 7,479–17,877. Positivity therefore identifies only the ratio of RSV-positive to other testing. Any absolute ascertainment for the US stream must come from elsewhere.

The `waning_days` parameter is the exponential time constant used to convert immunity duration to a daily waning probability.

**Slice calibration.** Each slice varies one parameter with the others at the truth. Across 60 replicate datasets with the same weather, twice the log-likelihood drop at the truth averaged 1.19 for the climate scale and 1.27 for the waning duration. The χ²₁ mean is 1, with Monte Carlo SE 0.18. Both exceeded 3.84 in 5.0% of replicates. A separate check with 30 independent weather-and-data seeds gave a mean of 1.06 for the climate scale, with 6.7% above 3.84 and a maximum of 4.23. The default seed is a tail draw: its climate-scale slice peaks at 0.984 (interval 0.975–0.993), twice the drop at the truth is 11.1, and it is more extreme than every replicate. Its waning slice peaks at 301.2 days (300.3–302.1). The eight location-level slices contain the truth in seven cases; the US northeast intercept interval misses it by 2 × 10⁻⁵ in log reproduction potential. The likelihood is very sharp because the data are large weekly counts from a correctly specified model without process noise.

**Immunity misspecification.** For each assumed mean immunity duration, the shared climate scale was profiled by maximizing each location's intercept and log ascertainment. Dispersion and other-testing levels were held at the truth.

| Assumed immunity (days) | Climate scale (profile interval) | Change vs 300-day fit | Log-likelihood loss vs 300-day fit | Intercept shift | Log ascertainment shift |
| ---: | --- | ---: | ---: | --- | --- |
| 150 | 1.161 (1.145–1.177) | +18% | 131.1 | −0.28 to −0.22 | −0.24 to −0.15 |
| 200 | 1.074 (1.058–1.090) | +9% | 54.9 | −0.18 to −0.15 | −0.16 to −0.10 |
| 250 | 1.025 (1.009–1.041) | +4% | 18.8 | −0.09 to −0.07 | −0.08 to −0.04 |
| 300 (truth) | 0.983 (0.968–0.998) | — | 0 | −0.003 to 0.001 | −0.011 to 0.004 |
| 375 | 0.936 (0.921–0.951) | −5% | 30.3 | 0.10 to 0.12 | 0.07 to 0.10 |
| 450 | 0.914 (0.899–0.928) | −7% | 52.9 | 0.19 to 0.22 | 0.16 to 0.20 |
| 600 | 0.882 (0.869–0.894) | −10% | 117.7 | 0.34 to 0.39 | 0.30 to 0.37 |

Assuming shorter immunity than the truth inflates the fitted climate amplitude, and assuming longer immunity shrinks it, monotonically across the grid. Location intercepts and ascertainment absorb most of the misfit, and they shift by similar amounts in both countries. Every misspecified profile interval excludes the correctly specified estimate. In this idealized setting the likelihood penalizes immunity errors of −17% and +25% by 18.8 and 30.3 log-likelihood units, so the data would favour the right duration. With real model error, observation drift and process noise that penalty may be much smaller while the amplitude bias remains. Treat immunity duration as a sensitivity parameter with external information, and report climate-response features conditional on it.

## Target observation scale calibration

The four-location [transfer protocol](../modelling-methodology.md#climate-transfer-in-the-four-location-pilot) compares a prespecified target observation scale with one fitted multiplier per target location. To test this comparison in isolation, reuse the four fixture trajectories and source calendars above. For each of 12 weather and observation seeds, start the blind score with half the generating report mean for Japan and half the generating positive-to-background odds for US PCR. Use the true synthetic trajectory, NB2 shape and PCR background. In the constant scenario the generating scale stays fixed. In the evaluation-shift scenario the generating Japan mean and US odds drop to the blind values for every complete evaluation week. Within each location and seed, the scenarios share all calibration outcomes. The US scenarios also share all conditioning test totals. These results isolate observation-scale calibration with known dynamics.

The only fitted coefficient is the log of the multiplier. Fit it on the 207 Japan or 208 US complete 2013–2016 weeks, and evaluate blind and calibrated scores on the same 104 Japan or 103 US complete 2018–2019 weeks. With fitted mean \(m\), observed count \(y\) and fixed NB2 shape \(\phi\), the Japan score derivative is \((y-m)/(1+m/\phi)\). In US PCR, with fitted positivity \(p\) and reported total \(n\), multiplying the odds yields derivative \(y-np\). Both sums decrease with the log multiplier on this support. The script bisects the zero and evaluates the package's normalized log masses.

| Synthetic target | Fitted multiplier range across seeds | Constant scale, mean change per week | Evaluation scale change, mean change per week |
| --- | ---: | ---: | ---: |
| Japan north | 1.952–2.074 | +1.848 | −1.275 |
| Japan south | 1.930–2.123 | +2.509 | −1.650 |
| US northeast | 1.969–2.035 | +6.377 | −5.038 |
| US midwest | 1.974–2.030 | +6.424 | −5.170 |

Values are calibrated minus blind log score. Calibration recovered the planted training multiplier near 2 in both scenarios. Its evaluation score rose in all 48 constant cases and fell in all 48 scale-change cases. The change in evaluation outcomes left every fitted multiplier identical. These directional results depend on the planted scenarios. The synthetic PCR scores depend on the paired reported-test totals, and should be interpreted within stream. Empirical catchment, PCR background drift, observation variance and trajectory error remain open.

```sh
julia --startup-file=no --project=. scripts/synthetic_target_observation_calibration.jl
```

The ignored `results/synthetic-target-observation-calibration/` directory records seed and code metadata, 96 summary rows, and 29,856 replay rows with the matched weekly counts and unscaled model values.

## Limitations and next steps

- The weather, response surface, demography and observation settings are illustrative. The search is a diagnostic grid, golden-section and coordinate-ascent scheme, not the planned optimizer. Results for one weather draw do not quantify recovery of response *shape*. That needs Torkel's flexible response and repeated fits.
- The immunity check fixes dispersion, reporting delays, the generation interval and the other-testing model at their true values. The [reporting and generation-interval experiments](#reporting-epochs-and-generation-interval) check three additional departures.
- The synthetic US data follow the conditional-Poisson model exactly. Whether NREVSS test volumes support that model is an empirical question for the pinned NREVSS data.

## Reporting epochs and generation interval

The [follow-up script](../../scripts/synthetic_reporting_generation.jl) keeps the same four locations and refits them for each of five independent weather draws (seeds 20261130–20261134). It changes one assumption at a time:

- Japan reports per infection increase by 50% from the reporting week beginning 4 July 2016. The fits either include or omit the known multiplier.
- US expected PCR-negative tests increase by 50% from the reporting week beginning 3 July 2016. The positive-testing rate per infection stays fixed in the simulation. The fits either include or omit the known negative-testing multiplier.
- The fit uses a shorter or longer generation interval with continuous mean 5.5 or 8.5 days (discrete means about 6.0 and 9.0 days), versus a continuous mean of 7.0 days (discrete mean about 7.5 days) in the simulation. Recovery and reporting delays stay fixed.

The fits use the expected NB2 and conditional-binomial log scores, averaging over surveillance draws for each weather realization. For the US, expected test volume supplies the score weight in each week, and the fitted probability is conditional on the reported total. The script profiles the shared climate scale over each location's log reproduction intercept and baseline log ascertainment. All other model parameters are fixed. Score losses compare each fit with the true observation model for the **same** data-generating scenario. This uses all synthetic observation weeks and does not measure held-out performance or sampling uncertainty.

```sh
julia --startup-file=no --project=. scripts/synthetic_reporting_generation.jl
```

The ignored `results/synthetic-reporting-generation/` folder contains `fits.csv` with location-level estimates and losses and `run.toml` with the scenario settings, seeds, Julia version and Git commit. `--seed 20261130` replays one weather draw.

### Results across five synthetic weather draws

The clean run at `32c3ef644fd574b493bb0dcfaea3a041eafdb614` used Julia 1.11.2. The baseline and fits with the correct epoch adjustment recover the true climate scale of 1 to within 10⁻⁵ in all five draws.

| Fitted departure | Climate scale, min–max | Expected joint log-score loss, min–max |
| --- | ---: | ---: |
| Omit Japan ascertainment increase | 0.987–0.996 | 116.9–125.0 |
| Omit US negative-testing increase | 0.999–1.004 | 476.5–483.4 |
| Short generation interval (6.0 discrete days) | 0.821–0.834 | 26.5–95.0 |
| Long generation interval (9.0 discrete days) | 1.171–1.191 | 18.4–32.2 |

The omitted steps mainly shift the fitted constant reporting level in the affected stream. Japan's fitted baseline log ascertainment rises by 0.187–0.251, and the US fitted log ascertainment falls by 0.192–0.197. In the conditional US likelihood, increasing the negative-testing mean by 50% has the same effect on test-positive probability as dividing the positive-testing mean by 1.5. The source of an epoch change therefore needs evidence beyond conditional positivity. Shortening or lengthening the generation interval shifts the fitted climate amplitude by 17–19% in these fixtures, even after refitting the local intercepts and ascertainment.

The ranges summarize five weather draws. The epoch multipliers are known in the comparison fits, and the step timing, weather response, immunity and reporting delays are fixed by design. Will can next test generation-interval sensitivity under weather from the audited panel and examine how uncertain epoch timing and dependence in reported counts affect recovery.

### Match the kernel and score across the two experiments

The reporting-generation experiment and the [sampled sensitivity](https://github.com/will-s-hart/rsv-seasonality/pull/48) changed both the assumed generation kernels and the scoring targets. To compare these choices, replay the same two weather seeds with a common fit budget, one expected target and one sampled target per seed. Compare the original 7.499-day kernel with each experiment's short and long alternatives under both scores. All other model parameters and the observation background are fixed. Each trial re-estimates the four location intercepts and ascertainment scales before profiling the shared climate scale.

| Assumed discrete mean | Seed 20261130 expected | Seed 20261130 sampled | Seed 20261202 expected | Seed 20261202 sampled |
| ---: | ---: | ---: | ---: | ---: |
| 7.499 days | 1.000 | 1.009 | 1.000 | 0.999 |
| 6.000 days | 0.821 | 0.823 | 0.816 | 0.815 |
| 9.000 days | 1.171 | 1.181 | 1.189 | 1.189 |
| 5.500 days | 0.747 | 0.747 | 0.758 | 0.757 |
| 9.499 days | 1.233 | 1.243 | 1.252 | 1.252 |

The largest expected-to-sampled scale difference at a fixed kernel was 0.0103. Switching from the narrower to the wider kernel range changed the short or long expected fit by 0.059–0.074 across these two seeds. The two earlier results therefore describe different ranges of generation-interval misspecification. This comparison fixes the climate shape and uses one surveillance realization per seed. Will can use the common fixture and explicitly declared kernel ranges when extending the reporting and generation sensitivities to empirical weather. The joint reporting-epoch and generation-interval sensitivity remains open.

```sh
julia --startup-file=no --project=. scripts/compare_synthetic_generation_scores.jl
```

The script writes all 20 fits and their run record under `results/synthetic-generation-score-comparison/`. Score losses compare each fit with the fit using the generating kernel in the same seed and score type. The sampled target uses independent location streams with `seed + 100_000 * location_index`, as in the earlier sampled experiment.

## Fit the opening state on training weeks

The [fixed-state sensitivity](https://github.com/will-s-hart/rsv-seasonality/pull/62) showed that generic native-start states can distort the weekly signal even after crossing weeks are omitted. This continuation tests whether estimating a native-start state on complete 2013–2016 training weeks helps recover the shared climate scale. Six sampled weather and observation replicates use the four trajectories and observation links above. The climate response, location intercepts, waning, population, recovery and observation parameters otherwise use their generating settings.

Every comparison searches the same nine climate scales from 0.75 to 1.25 at increments of 0.0625, with truth 1.0. The reference starts at the generating 1 December 2008 state. The two fixed alternatives use the fixture's defaults at the native opening or 182 days earlier. The native fitted alternative searches 40 combinations at each tested scale and location. Its susceptible fractions span 0.2 to 0.9 in increments of 0.1 and its constant daily infection prehistory is one of `1e-6`, `1e-5`, `1e-4`, `1e-3` or `5e-3` infections per resident across the previous 40 days. Scores sum over 207 complete training weeks per Japan location and 208 per US region. The weekly trajectory continues through skipped weeks. The 2017 and 2018–2019 scores use the parameters selected on 2013–2016 alone.

| Start rule | Selected climate scales across six replicates | Mean 2018–2019 log-score differences per week versus reference, by synthetic location |
| --- | --- | --- |
| Long reference | 1.000 in all six | Reference |
| Native start with fixed state | 1.250 in all six, at the search boundary | Japan north −0.736, Japan south −0.471, US northeast −1.344, US midwest −0.820 |
| Native start with fitted state | 0.9375 in two, 1.000 in four | Japan north +0.002, Japan south −0.012, US northeast −0.003, US midwest −0.028 |
| 182 days of run-in with fixed state | 0.8125 to 1.0625 | Japan north −0.034, Japan south −0.077, US northeast −0.075, US midwest −0.128 |

In this fixture, fitting the native state recovered the planted scale more closely than using either generic state. Fitted susceptible fractions span 0.5 to 0.8, and fitted daily prehistory rates are 0.0001 or 0.001 per resident. Early in-sample scores still show discrepancies. Over the first 13 complete weeks, the mean score difference for the fitted native state ranges from −0.62 to −4.41 log units per week across locations. These experiments leave the transmission intercept and ascertainment at their known generating values. Will can repeat the profile with a joint intercept and observation sensitivity before accepting a short-start empirical interpretation. Will and Torkel can compare native and earlier starts once the continuous weather and initial-state assumptions are specified. [First extraction design](../data-sources.md#proposed-first-extraction-for-the-retrospective-panel)

```sh
julia --startup-file=no --project=. scripts/synthetic_opening_state_profile.jl
```

The ignored output records each training profile, the selected states, and matched weeks and scores under `results/synthetic-opening-state-profile/`. The replay compared parameter-dependent likelihood differences against the package likelihoods. A separate calculation checked all 34,848 weeks, 288 normalized score summaries and 216 training-profile rows.

## Refit local transmission, reporting and the native opening state

The [fixed-parameter opening replay](https://github.com/will-s-hart/rsv-seasonality/pull/76) used generating location intercepts and reporting scales. This continuation repeats its six weather and outcome draws and fits a local intercept and one reporting multiplier in every comparison. It contrasts the generating long run-in, the generic native start and a native start with fitted susceptibility and constant infection prehistory. All settings use the same complete 2013–2016 weeks, with 207 per Japan-like location and 208 per US-like location. The 2018–2019 predictions use the training fits and include 104 Japan-like or 103 US-like weeks per location. This is a synthetic recovery test.

The shared climate grid spans 0.625–2.0 with 0.0625 spacing and generating value 1.0. At each scale, the native fitted rule considers susceptible fractions 0.2–0.9 in increments of 0.1 and daily infections per resident of `1e-6`, `1e-5`, `1e-4`, `1e-3` or `5e-3` in the 40-day prehistory. The generic state uses 0.45 and `1e-5` at the native start. The long reference applies that same state on 1 December 2008, the generating start date. Each candidate uses a 25-point log-intercept grid spanning reproduction potential 1.2–2.7. For up to three leading states per location and scale, refine the best intercept locally. At every step, solve for the single reporting multiplier over 0.1–20. This multiplies expected sentinel counts in Japan and positive-to-background odds in US PCR. The US background and Japan NB2 shape stay at their generating settings.

| Start rule | Selected climate scales across the six repeats | Mean 2018–2019 log-score difference per week versus long reference |
| --- | --- | --- |
| Long reference | 1.000 in all six | Reference |
| Native fixed | 2.000 in all six, at the search ceiling | Japan north −3.922, Japan south −9.448, US northeast −4.091, US midwest −6.322 |
| Native fitted | 0.9375 in two, 1.000 in three, 1.0625 in one | Japan north −0.008, Japan south −0.120, US northeast −0.008, US midwest −0.050 |

Refitting intercepts and reporting still left the fixed native state at the climate-scale ceiling. This establishes a boundary estimate for the search, with the unrestricted optimum unknown. The native fitted variant recovered scales within one grid increment of the planted value, and its reporting multipliers spanned 0.923–1.194. The search over finite state grids and locally refined intercepts illustrates recovery under these generating settings. It leaves response shape, state identifiability under observation misspecification and empirical initialization unsettled. Will can repeat the comparison with alternative reporting links after Torkel specifies the weak climate directions and reports their training support. [Issue #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)

```sh
julia --startup-file=no --threads=4 --project=. scripts/synthetic_opening_nuisance_profile.jl
```

The ignored output under `results/synthetic-opening-nuisance-profile/` records the training grid, selected fits, weekly replay and run provenance. A positional seed replays just that draw. An independent calculation matched the 22,392 sampled weeks to the earlier fixture and reconstructed 144 exact score summaries and the maxima across 414 profile rows. Perturbing each feasible fitted reporting value by 0.1% in either direction reduced the training score. With 49 intercept points on the first seed, all three selected climate scales matched and the largest absolute change in summed training score was 0.00011.


## Fit one PCR concentration with the opening and reporting parameters

Use the two synthetic US locations and the three exactly equal-sum coefficient pairs from the [joint fixed-concentration grid](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-08_will_synthetic_opening_joint_grid.md). Compare the long generating history and the fitted native history. For each coefficient pair and opening rule, fit one concentration shared by both locations. At a fixed concentration, maximize the training likelihood separately in each location over its opening grid, log-intercept grid and reporting odds multiplier. Sum those two maxima to select the shared concentration. Apply each candidate's fitted concentration and local parameters to the identical tuning weeks.

The default comparison searches 21 log-spaced concentrations from 20 to 1,000,000, the earlier fixed value of 350 and the exact binomial limit. A pooled training gain of at most `1e-6` log units favors the exact limit. This rule protects the comparison against finite-precision likelihood differences near the limit. A selected finite endpoint or grid point gives the optimum on the tested mesh. The full weak-direction comparison and the empirical observation choice remain open. [Synthetic replay and numerical checks](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-08_will_synthetic_opening_free_concentration.md)

## Sampled reporting-step sensitivity

The sampled replay compares the known and omitted Japan reporting step and US negative-testing step from the expected-score fixture. It uses the same 50% increase, native week starts and generating response as that fixture. The baseline, Japan-step and US-step scenarios reuse the same random stream by location, and each known-versus-omitted pair uses identical observations. Fit the shared climate scale, location intercepts and reporting levels with the common profile search. Condition the US score on the sampled test total.

The table uses Julia 1.11.2. Julia 1.10.14 produced different draws.

| Seed | Omitted reporting step | Climate scale, known | Climate scale, omitted | Joint log-score loss |
| --- | --- | ---: | ---: | ---: |
| 20261130 | Japan | 1.0032 | 0.9884 | 107.92 |
| 20261130 | US | 1.0019 | 1.0064 | 474.83 |
| 20261202 | Japan | 0.9934 | 0.9815 | 128.06 |
| 20261202 | US | 1.0014 | 1.0036 | 507.79 |

The exported score omits constants that cancel within a sampled dataset. Compare losses within each known-versus-omitted pair. The results describe two synthetic draws with a fixed climate-response shape. The paired generation-interval comparison remains the common replay for kernel sensitivity. [Generation-interval results](#match-the-kernel-and-score-across-the-two-experiments)

```sh
julia --startup-file=no --project=. scripts/synthetic_observation_sensitivity.jl
```

The run writes ten fits, forty location rows and the code and Julia pins under `results/synthetic-observation-sensitivity/two-seeds/`.
