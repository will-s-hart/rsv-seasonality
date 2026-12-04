# Tentative modelling methodology

Working proposal, 18 November 2026. Read alongside the [literature review](literature-review.md), [data audit](data-sources.md), and [analysis plan](analysis-plan.md). Equations and design choices below are proposals, not fitted results.

## Central hypothesis and estimand

The central hypothesis is that **climate-dependent behaviour amplifies transmission**: cold and hot/humid conditions can change indoor time, crowding, ventilation, heating, and air-conditioning use. These responses may depend on the combination of temperature and humidity and on local adaptation and infrastructure. They are a hypothesized explanation for contrasting epidemic timing, not an established universal behavioural rule.

Estimate the **combined climate-associated multiplier** in daily reproduction potential within a joint Japan–US renewal model. For two pairs of temperature and specific humidity `x` and `x_ref`, report `exp(fθ(x; c) − fθ(x_ref; c))` at the same local context `c` with other terms in the reproduction-potential equation fixed. Define support and the reference pair using training weather. Use a common reference pair where both countries support the comparison. This contrast describes a fitted daily multiplier in a fully susceptible population. A simulated change in epidemic timing or size also depends on the starting infection history and the subsequent evolution of susceptibility and infectious pressure. [Renewal equation](#daily-renewal-backbone-weekly-observation)

### Proposed causal structure

The arrows represent hypothesized dependencies within a location-day. Infection history precedes the focal day, and observations may follow it after a delay. The dashed arrow marks a possible weather association with observation that competes with a transmission interpretation.

```mermaid
flowchart TD
    context[Location and structural context] --> weather[Outdoor temperature and humidity]
    context --> behaviour[Weather-responsive behaviour and indoor conditions]
    context --> potential[Daily reproduction potential]
    context --> observation[Care-seeking, testing and reporting]
    season[Calendar date and season] --> weather
    season --> schedule[Scheduled contacts and other dated changes]
    season --> observation
    schedule --> potential
    weather --> behaviour
    weather --> biology[Biological pathways]
    behaviour --> potential
    biology --> potential
    weather -.-> observation
    history[Earlier infections] --> pressure[Infectious pressure]
    history --> susceptibility[Current susceptibility]
    imports[Imported infectious pressure] --> pressure
    demography[Births, population turnover and waning] --> susceptibility
    pressure --> incidence[New infections]
    susceptibility --> incidence
    potential --> incidence
    incidence --> observation
    other[Other respiratory illness] --> observation
    observation --> weekly[Delayed weekly surveillance outcomes]
```

Keep weather-responsive indoor time, contacts and building operation within the primary weather response. Adjusting for them would remove part of the target pathway. Scheduled school and childcare calendars can explain shared seasonal variation, while weather-triggered changes in attendance can belong to the behavioural pathway. Use independently dated schedules or interventions for candidate covariates and compare with the calendar-only reference. The seasonal contrast and the contrast from within-location weather anomalies address different sources of variation. An anomaly check still depends on the observation and susceptibility assumptions. [Behavioural evidence](literature-review.md#primary-evidence-for-the-behavioural-pathway) · [Climate comparators](#climate-response-and-comparators) · [Causal framework](https://doi.org/10.1038/s41559-024-02594-3)

### How surveillance enters the comparison

| Stream | Observation process | What the audited fields support |
| --- | --- | --- |
| Japan NESID | Infections lead to paediatric consultations, testing or diagnosis, and notifications. Attendance and reporting can vary with calendars and catchment. | Weekly prefecture reports and paediatric network size support modelling reported counts on diagnosis weeks. Weekly participation and catchment remain unknown. The annual age tables describe the age mix of notifications. A site-coverage adjustment needs independent evidence at the relevant scale. |
| US NREVSS | Symptoms, other respiratory illness, testing eligibility and participating laboratories shape which tests enter the counts. People can contribute multiple samples. | Within-assay positives and tests support modelling PCR positivity among reported tests. Weekly contributor, patient-age and catchment information remain unavailable. Use antigen as a separate sensitivity and make paired comparisons on common tested weeks. The empirical likelihood choice and the background-testing assumptions for the candidate conditional-Poisson link remain open. |

Use source-specific observation delays and compare timing and held-out scores on each stream's measured scale. Conditioning on the number of tests still leaves selection into testing. Weather and calendars can affect care-seeking or the tested mix even if transmission is unchanged. Assess sensitivity to independently documented reporting changes and plausible testing variation. A causal reading of the contrast would require credible assumptions about common causes of weather and transmission, climate support and the observation process. The aggregate observations leave infection attack rates, age-aligned burden, and the shares of the fitted climate response attributable to behaviour and biology unidentified. Independent age- and setting-matched contact or indoor-environment measurements can challenge the behavioural explanation. [Surveillance audit](surveillance-audit-2013-2019.md) · [Weekly reporting QA](weekly-reporting-qa-2013-2019.md) · [Observation interface](#aggregate-observation-interface)

## Daily renewal backbone; weekly observation

For location r and day t, use a normalized generation-interval mass function g and daily infection incidence i:

```math
\Lambda_{r,t}=\sum_{a=1}^{A}g_a i_{r,t-a}+\eta_{r,t},
\qquad \sum_a g_a=1,
```

```math
\mathcal R_{r,t}=\exp\{\alpha_r+f_\theta(T_{r,t},q_{r,t};c_r)+
                         \gamma^\top z_{r,t}+u_{r,t}\},
\qquad E[i_{r,t}]\approx(S_{r,t}/N_r)\mathcal R_{r,t}\Lambda_{r,t}.
```

Here eta is imported infectious pressure in incidence-equivalent units; c describes limited local context; z contains non-climatic calendar/intervention covariates; u is a strongly regularized residual, added only in sensitivity analyses. Climate-mediated contacts belong inside f, not in a covariate adjustment that removes them. R calligraphic is reproduction potential in a fully susceptible population; the effective reproduction number also includes susceptibility. A bounded daily hazard, `S * (1 - exp(-R * Lambda / N))`, is an alternative if the linear approximation would exhaust susceptible individuals.

Track susceptibility within the renewal model using births, recoveries, waning immunity, and population turnover, maintaining nonnegative states and mass balance. Derive infectious prevalence/recoveries consistently from infection-age distributions; do not identify the generation interval with the surveillance interval. Treat prehistory, import pressure, initial immunity, generation interval, and immunity duration as sensitivity parameters with external information. Allow reinfection; extend to first/repeat infection or child/adult strata only if data and recovery experiments justify the additional parameters.

For a count observation stream o in epidemiological week w:

```math
Y_{r,w,o}\sim\operatorname{NegBin}(\mu_{r,w,o},\phi_o),\qquad
\mu_{r,w,o}=\sum_{t\in w}\rho_{r,t,o}\sum_{\ell\ge0}d_{o,\ell}i_{r,t-\ell}.
```

Use the NB2 convention `Var(Y) = mu + mu^2 / phi`. Observation-specific delays d and ascertainment/severity rho separate infections from sentinel consultations, laboratory detections, and admissions. Reporting-site counts can supply coverage offsets where available; constrain remaining ascertainment changes to documented epochs. Sentinel counts do not directly identify population attack rates. If only rounded cases-per-sentinel rates are available, use a suitable rate likelihood and explicit measurement uncertainty, rather than treating the rates as counts.

Positivity needs positive and tested counts with a binomial/beta-binomial observation model and assumptions about selection into testing, including non-RSV illness where relevant. Denominators help quantify testing but do not identify infection attack rates. Use source-specific observation models, including age composition where possible: paediatric sentinel consultations and all-age laboratory detections are not interchangeable. Choose a second country with usable observations before joint empirical fitting; unresolved access should trigger a different comparator, not a single-country primary analysis.

For US NREVSS, the fixed annual cross-assay contrast can exceed the hypothetical independent-row test-count SD ceiling. Its scale relative to the ceiling depends on how the reporting rows may covary. Will's next observation validation step is to establish what stable-contributor and assay-overlap summaries can constrain about reporting dependence and changes in testing eligibility. [Annual assay contrast uncertainty](nrevss-annual-assay-uncertainty-2013-2019.md)

### Aggregate observation interface

The Julia package evaluates one weekly surveillance observation at a time. The constructors and likelihood parameters are exercised with synthetic fixtures.

- **Japan NESID.** `JapanObservation(cases, SentinelSites(network_sites, reporting))` stores the final table's reported paediatric case count and its paediatric sentinel network size in clinics and hospitals. Each site may account for multiple cases. The network size does not measure weekly RSV test volume, RSV reporting participation, or the catchment population. Track separately verified participation as `ReportingComplete` or `ReportingIncomplete`. Use `ReportingUnknown` with the published weekly network size alone. Preserve unavailable counts as `missing`. Any present case count, including zero, can be scored at the caller's expected reported count. [Weekly export and source definitions](weekly-observations-2013-2019.md#columns).
- **US NREVSS.** `USObservation(method, positives, ReportedTests(method, tests); source_outlier)` uses the actual reported tests from the same method, `PCR` or `Antigen`. The three coverage states are `AbsentWeek` (missing response and denominator), `ZeroTestWeek` (source row with zero tests and zero detections), and `TestedWeek` (positive test denominator). The source outlier flag is independent metadata. Weekly lab participation is unavailable in the export. `observed_positivity` is the observed fraction for a tested week, including an observed zero, and returns `missing` otherwise. [Weekly export and source definitions](weekly-observations-2013-2019.md#columns).

`observation_loglikelihood` returns a natural log probability or `missing` for an absent Japan response or a US week without reported tests. Parameter choices are explicit:

| Likelihood | Parameters and limits |
| --- | --- |
| `NB2(mu, phi)` | `mu` is the finite, nonnegative expected number of **reported cases** for the observation week. The dimensionless shape `phi` is finite and strictly positive. The variance is `mu + mu^2 / phi`. Zero mean puts all mass on zero. The Poisson distribution is the limit as `phi` increases without bound. |
| `BinomialPositivity(p)` | `p` is the probability of a positive result among the reported tests of the given method, in the closed interval [0, 1]. With `n` tests, the mean is `n*p` and the variance is `n*p*(1-p)`. |
| `BetaBinomialPositivity(p, concentration)` | The beta mixing shapes are `p*concentration` and `(1-p)*concentration` for interior `p`. The dimensionless concentration is finite and strictly positive. The mean is `n*p` and the variance is `n*p*(1-p)*(1 + (n-1)/(1+concentration))`. The binomial is the limit as concentration increases without bound. |

Both positivity likelihoods use point masses at `p=0` and `p=1`. A probability strictly between those endpoints must remain interior at the evaluation precision. The log probability of an impossible outcome is `-Inf`. Log-mass evaluation uses sums of log factors, with work proportional to the reported count for NB2, the smaller of positive and negative counts for binomial, and the test count for beta-binomial.

The Japan count likelihood optionally accepts `coverage_adjustment=(obs, mu) -> adjusted_mu`. A caller can use a concrete coverage scenario to supply a finite, nonnegative expected reported count in the same units. The hook receives the stored network size and reporting status, changes the expected count only, and runs only for an observed response. With no hook, the supplied mean is used directly for the reported count. A scientific rule for adjusting the mean from site or reporting information, treatment of unknown or incomplete reporting, and screening of US coverage or source flags remain analysis decisions. The responses describe surveillance activity. Population incidence and attack rates require external information.

Likelihood parameters accept any `Real` type, including forward-mode dual numbers. Until 30 November 2026 they required `AbstractFloat`, which rejected ForwardDiff duals. The beta-binomial also evaluated `log(0)` at the first term, which gives a NaN derivative. Both are fixed and covered by regression tests.

### Retrospective surveillance cutoffs

Assign each raw observation by its complete local week. Japan uses Monday–Sunday diagnosis weeks and the US uses Sunday–Saturday MMWR reporting weeks. Training runs from 1 January 2013 to 31 December 2016, tuning covers 2017 and the temporal holdout covers 2018–2019. Both endpoints of each period are inclusive. Score a row only if its first and last contributing dates fall in the same period. Keep a week that ends on a cutoff in that period. Leave a week that straddles the opening, a split or the end unassigned, with its counts, denominator and coverage flag intact. Retain the native source-week label and label-year assignment for a separate sensitivity analysis. [Cutoff diagnostic](weekly-observations-2013-2019.md#check-candidate-calendar-cutoffs)

For a derived observation, require the full inclusive span from the earliest to the latest contributing observation date, including every week used in its numerator or denominator. A centred three-week value can therefore cross a split even when its labelled week lies wholly within training. Withhold the value from scoring if its contributor dates are unknown or cross a boundary.

Use the same assignments for separate, shared and partially pooled fits. Aggregate daily model output and align local weather using the source interval. Continue the daily trajectory across unscored weeks and provide the earlier weather and model history needed for lags and delays. Fit scaling and model parameters on training support, use tuning outcomes for model selection and reserve holdout outcomes for final evaluation. A reconstruction of what was known on a particular day also requires a dated release matched to the data version available then. [Daily observation link](../src/observation_link.jl) · [Release provenance](surveillance-audit-2013-2019.md#japan-release-provenance)

### Daily renewal implementation

`src/renewal.jl` and `src/observation_link.jl` implement the backbone above for one location. The code is checked on synthetic inputs only. It does not choose a climate response: every transmission modifier enters through a daily `log_reproduction` vector, e.g. `alpha_r .+ climate_response(theta, weather_r, context_r) .+ Z * gamma`. Torkel's response therefore plugs in without changing the dynamics or observation code.

| Component | Implemented choice |
| --- | --- |
| Delays | `DiscreteDelay(mass; first_lag)` holds whole-day masses. `discretize_delay(cdf, max_lag; first_lag)` maps a continuous delay `x` to lag `first_lag + floor(x)` and refuses truncation above `1e-3` by default. This adds about half a day to the mean: an Erlang generation interval with continuous mean 7.0 days gives a discrete mean of 7.5 days. |
| Generation and recovery | `RenewalModel(generation, recovery; incidence)`. Both delays start at lag ≥ 1. Recovery is the infection-to-immunity time. Every lag with generation-interval mass must have positive probability of not yet having recovered, so the generation interval stays separate from the infectious-period distribution. |
| Incidence link | `HazardIncidence()` (default) gives `S (1 - exp(-R Λ / N))`: it is smooth and cannot exceed `S`. `LinearIncidence()` gives `min(S, S R Λ / N)`. |
| Pools | Susceptible, infected and recovered pools are tracked at each day start. The infected pool is the sum of infection cohorts not yet recovered. Daily recoveries are `Σ h_a i_{t-a}`. A fraction `waning` (daily probability) of the recovered pool returns to susceptible. |
| Demography | `Demography(population, births)` takes resident population at day starts and daily births. Births enter the susceptible pool. The remaining change in population (deaths plus net emigration, negative for net immigration) is drawn from the susceptible and recovered pools in proportion to their size. The infected pool is exempt, so the pools sum exactly to the input population; tests check this to `1e-12`. Two approximations follow: infected people do not die or migrate during their short infection, and net migrants share the immunity profile of susceptible and recovered residents. When both pools are empty, net immigrants enter the susceptible pool. Maternal protection of newborns is not modelled. |
| Initial state | `InitialState(S_1, prehistory)` takes daily infections over at least the longest generation and recovery lag. The initial infected pool follows from the prehistory and the recovery time. The recovered pool is the rest of the day-1 population. Prehistory, initial immunity and import pressure remain sensitivity parameters. |
| Count streams | `expected_weekly_reports(trajectory, delay, weeks; ascertainment)` computes `μ_w = Σ_{t∈w} ρ_t Σ_ℓ d_ℓ i_{t-ℓ}` over model-day ranges taken from the source week calendars. |
| Positivity streams | `conditional_test_positivity(A, B) = A / (A + B)`. If RSV-positive and RSV-negative tests are independent Poisson counts with means `A` and `B`, then the positives given the reported total are exactly binomial with this probability (checked in the tests). `A` is an ascertainment-scaled delayed incidence and `B` describes testing for other illness. Only the ratio `A/B` is identified: scaling both leaves the likelihood unchanged. `B` must therefore be specified, e.g. with a seasonal form for co-circulating viruses. This is a candidate link, not the settled US likelihood. Its independence and background assumptions should be checked against the NREVSS test volumes. |
| Summation | `total_loglikelihood(observations, models)` sums one stream's weekly log probabilities, skipping weeks without a response. |

**Daily demography inputs.** `interpolate_population` puts the annual panel estimates at their reference dates and interpolates linearly to model-day starts. The reference date is October 1 for the Japan prefectures and July 1 for US states and Puerto Rico. `spread_period_births` spreads monthly natality totals uniformly within each month, and `combine_demography` sums component geographies such as the states of an HHS region. `scripts/build_daily_demography.jl` applies these to the processed population and natality CSVs. It requires all 2013–2019 reference dates and months for every selected component in one country. The sidecar records input and output digests. Some defaults stand until Will and Torkel freeze the input window. Before the first or after the last audited estimate, population is held flat (`--burn-in linear` extends the nearest segment instead). Months outside 2013–2019 reuse the same calendar month of the nearest audited year. A month cut by the model start or end keeps the full month's daily rate. Population extrapolation also affects the days before the first 2013 reference date and after the last 2019 reference date. Compare the extrapolation and birth allocation conventions in sensitivity runs. The `hhs2-states` preset covers New Jersey and New York only, because Puerto Rico and US Virgin Islands monthly births are not among the verified inputs. Region 2 coverage remains part of the joint geography decision.

All routines are generic in the element type and fill preallocated arrays. Tests check gradients through the whole simulate → weekly mean → joint Japan/US likelihood chain. They use a minimal dual number (`test/dual_number.jl`) and compare against central finite differences, agreeing to `1e-5` relative. A local cross-check with ForwardDiff 1.0.1 agreed with finite differences to `3e-9`. ForwardDiff is not a package dependency. A reverse-mode AD that forbids array mutation (e.g. Zygote) would need a custom rule. Choosing the AD and optimizer combination remains Torkel's task.

`sample_poisson`, `sample_reports` (NB2) and `sample_positives` (binomial or beta-binomial) draw synthetic responses with exact dependency-free samplers. [Synthetic two-country check](synthetic-two-country-renewal.md).

## Climate response and comparators

Fit the same observation and susceptibility backbone with a staged response family:

| Model | Role |
| --- | --- |
| Constant and annual/semiannual harmonic forcing | Non-climate predictive reference; semiannual forcing does not demonstrate a climatic mechanism |
| Linear and quadratic temperature or specific humidity, fitted separately | Simple climate benchmarks |
| Penalized additive smooths, then a low-rank temperature–humidity interaction | Interpretable flexible benchmark |
| Small smooth neural network f(T,q), e.g. 2 inputs → 8 tanh units → 1 output | Main joint climate response, including behavioural pathways; tune complexity using blocked multi-country training folds |

**Represent joint behavioural responses from the outset.** The main network should permit temperature–humidity interactions, tilted response contours, and different cold and hot/humid branches. As a constrained hypothesis comparator, learn a region of lower estimated climate-associated transmission and a response to distance from it. A positive-semidefinite quadratic distance with an off-diagonal term permits correlated temperature–humidity responses. A monotone distance response imposes a trough and equal amplification at equal distance; compare these assumptions with the unrestricted network's potentially asymmetric surface. The fitted region has no identified behavioural meaning without measured mediators. Compare absolute weather with deviations from local seasonal climate, and allow only strongly pooled country shifts in response thresholds/context.

Center f over a fixed training reference distribution to separate it from the global intercept; standardize inputs using training data only. Location intercepts and adaptation shifts can still confound response levels across disconnected climate supports; centering does not replace overlap and within-location contrasts. Retain positivity of transmission through the exponential link. Penalize weights and roughness on the supported domain; let the main network estimate its shape freely, using the constrained comparator to test the trough hypothesis. Compare temperature alone, humidity alone, and their joint surface because collinearity can make partial effects unidentifiable. Relative humidity is a sensitivity alternative to specific humidity, not a third independent humidity input.

Include precipitation as a rival/additional behavioural or biological driver of the humid branch ([Baker et al.](https://doi.org/10.1038/s41467-019-13562-y)). Derive humidity before spatial/temporal averaging. Evaluate climate responses daily before summing observations into weeks. For large US regions, compare population-weighted local response values with the response to regional mean weather; these differ under nonlinearity and imply different mixing approximations. Compare contemporaneous weather with a short prespecified lag kernel; keep infection-to-observation delays separate from climate lags. Use within-location weather anomalies to check associations driven only by shared annual phase.

Allow location intercepts first; compare the shared response with prespecified, shrinkage-regularized island/region and country deviations. Within-Japan heterogeneity, including Hokkaido and Ryukyu, already motivates this check. Avoid a separate unconstrained network per location. Flexible calendar forcing, annual ascertainment, latent immunity, and a free time-varying residual can each absorb the same signal: introduce them separately and report which features cease to be identifiable.

## Julia implementation and joint inference

Use a single differentiable daily renewal implementation with interchangeable climate-response functions. Will leads renewal dynamics and the observation model; Torkel leads the neural component, automatic differentiation, and optimization. Both share responsibility for the behavioural assumptions and multi-country interpretation.

Proposed tools: CSV/DataFrames for tables, NCDatasets for climate, Lux/ComponentArrays for explicit neural parameters, and an optimization/automatic-differentiation combination tested on the renewal recursion. These are candidates, not dependencies installed in the skeleton; [Lux documentation](https://lux.csail.mit.edu/stable/) describes explicit parameter/state handling. Pin a tested environment when implementing it. Check gradients against finite differences on a short trajectory. The [daily renewal implementation](#daily-renewal-implementation) is dependency-free and already passes forward-mode dual-number gradient checks.

## Inference, identifiability, and interpretation

Begin with a joint penalized likelihood/MAP fit over the entire incidence trajectory, observation parameters, and climate response. A two-stage estimated-Rt/weather regression is a diagnostic benchmark with propagated uncertainty, not the final estimator. Use multiple starts; inspect ridges in baseline, ascertainment, and initial immunity. First fit deterministic expected incidence with observation noise; add a latent process model only if needed and computationally supportable.

Before empirical interpretation, simulate the actual locations' weather under null, monotone, U-shaped, and interacting climate mechanisms, including wrong immunity, changing testing, rainfall effects, and contact shifts. Measure recovery of function values and supported curve features, rather than individual neural weights. For flexible models, use block/parametric bootstrap refitting and independent initialization; an optimization ensemble alone is not a confidence interval. Use posterior sampling for manageable parametric benchmarks if feasible.

Fit the initial two-country panel jointly and evaluate held-out contiguous years and regions in both countries. Also test leave-country-out transfer in both directions. Separate transfer with no target epidemic calibration from transfer allowing a target intercept/observation calibration; neither may tune the shared curve on held-out outcomes. Use predictive log scores, interval coverage, timing, and epidemic size where scale is identifiable. Reserve COVID-era and later surveillance/prevention epochs for separate perturbation tests. Additional countries can strengthen climate overlap and test adaptation once this joint design works.

Report climate-support maps and uncertainty on the sampled trajectories. Elevated low/high ends of a U-shaped one-dimensional curve are not evidence of two interior local maxima. Two annual transmission peaks along a country's climate trajectory are also different from two incidence peaks: depletion and mixing can suppress or shift outbreaks. Assess extrema only within supported climate ranges; use counterfactual climate/mixing swaps with explicit extrapolation flags and label these as model-based scenarios. If different climate surfaces fit equally well, report the non-identifiability rather than selecting an attractive double peak.
