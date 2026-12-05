# Synthetic two-country renewal check

30 November 2026. All inputs and outcomes on this page are synthetic. They test the renewal code, the observation link and the likelihood geometry. They provide no evidence about RSV, Japan or the US. [Renewal implementation](modelling-methodology.md#daily-renewal-implementation) · [Script](../scripts/synthetic_two_country.jl)

## Design

`scripts/synthetic_two_country.jl` simulates two Japan-like and two US-like locations from 1 December 2008. This gives four years of burn-in before 2013. Each location is observed on its source calendar: Japan Monday–Sunday diagnosis weeks from 31 December 2012, and US Sunday–Saturday MMWR weeks from 30 December 2012. Both calendars have 365 weeks to 2019 W52, matching the [weekly export](weekly-observations-2013-2019.md#week-boundaries-and-release-timing).

| Element | Synthetic choice |
| --- | --- |
| Weather | Daily temperature: annual cosine plus AR(1) anomalies (0.8 autocorrelation, 2 °C innovations). Specific humidity is seasonal relative humidity times saturation specific humidity, so it covaries with temperature as in real data. The four settings are a cold northern location and a hot, humid southern location (Japan-like), and two continental winter-cold locations (US-like). |
| Climate response | Placeholder for Torkel's network: a positive-definite quadratic distance from a low-transmission point (18 °C, 9 g/kg) in standardized temperature and humidity. This is the behaviour-informed comparator form. It is centered over all location-days in the 2013–2016 training years and multiplied by a climate scale (truth 1). |
| Dynamics | Hazard incidence link. Generation interval: Erlang, continuous mean 7.0 days, discrete mean 7.5 days, matching the RSV household serial interval ([Vink et al. 2014](https://doi.org/10.1093/aje/kwu209)). Recovery time: discrete mean about 10.5 days. Mean immunity of 300 days. Births 0.75–1.2% per year with a constant population. Location intercepts give reproduction potential 1.75–1.85 at the centered response. Constant importation of 2 × 10⁻⁶ N per day. |
| Japan observation | NB2 sentinel reports (shape 15), with ascertainment 4–6 × 10⁻³ reports per infection and an infection-to-diagnosis delay of mean 5.5 days. |
| US observation | Positive and negative PCR tests are independent Poisson counts. The positive mean is ascertainment (2 × 10⁻⁴ or 6 × 10⁻⁵ per infection) times delayed incidence. The negative mean is 1,500 or 2,500 tests per week with a ±40% winter-peaking seasonal cycle. Positives given the reported total are fitted with the [conditional positivity link](modelling-methodology.md#daily-renewal-implementation). |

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

## Limitations and next steps

- The weather, response surface, demography and observation settings are illustrative. The search is a diagnostic grid, golden-section and coordinate-ascent scheme, not the planned optimizer. Results for one weather draw do not quantify recovery of response *shape*. That needs Torkel's flexible response and repeated fits.
- Dispersion, the reporting delays, the generation interval and the other-testing model are fixed at their true values. Misspecifying them is the next scenario set (Will), together with testing epochs and ascertainment changes.
- The synthetic US data follow the conditional-Poisson model exactly. Whether NREVSS test volumes support that model is an empirical question for the department data.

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
