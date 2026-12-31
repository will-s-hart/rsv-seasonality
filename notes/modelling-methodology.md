# Modelling methodology

**The new paper's model, rivals and rule for support are in [decisions](decisions.md#the-paper-28-december-2026), which win where this document differs.** The sections on the four-location pilot are a record.

The scientific design, first drafted on 18 November 2026. Read it with the [literature review](literature-review.md), the [data sources](data-sources.md) and the [analysis plan](analysis-plan.md). Settled choices and the defaults for work before the freeze are in [decisions](decisions.md); where this document gives options, those choices take precedence. The equations and design choices here are proposals, not fitted results.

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

Use source-specific observation delays and compare timing and held-out scores on each stream's measured scale. Conditioning on the number of tests still leaves selection into testing. Weather and calendars can affect care-seeking or the tested mix even if transmission is unchanged. Assess sensitivity to independently documented reporting changes and plausible testing variation. A causal reading of the contrast would require credible assumptions about common causes of weather and transmission, climate support and the observation process. The aggregate observations leave infection attack rates, age-aligned burden, and the shares of the fitted climate response attributable to behaviour and biology unidentified. Independent age- and setting-matched contact or indoor-environment measurements can challenge the behavioural explanation. [Surveillance audit](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/audits/surveillance-audit-2013-2019.md) · [Weekly reporting QA](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/audits/weekly-reporting-qa-2013-2019.md) · [Observation interface](#aggregate-observation-interface)

### Weekly outbreak counts

Count outbreaks in weekly reported or expected cases per sentinel site in Japan and PCR test positivity in the US. Apply the same rule to the centred three-week mean of each series.

1. The mean must fall by at least 25% of a peak's height on each side before rising above that height. Look up to 26 weeks in each direction, stopping at the data boundary or a missing mean.
2. The peak must reach 25% of the highest available mean within 26 weeks on either side.
3. Keep peaks at least eight weeks apart, giving priority to greater heights and earlier weeks in a tie. Use the earliest qualifying week on a flat maximum.
4. Count peaks by their week midpoint in four location-specific seasonal years. A year with a missing native week has an unavailable count. A complete year can have zero peaks.

Use `outbreak_years` on the 2013–2017 reports to find the number of the native reporting week with the lowest average centred mean across the five years. Use weeks 1–52 as candidate starts, with week 53 contributing to smoothing only. Use the earliest week in a tie. The seasonal years begin on that reporting week in 2013–2016 and end the day before the next seasonal year starts. Label each by its starting year. Reuse the exact ranges for sensitivity checks and for reported, fitted and counterfactual series compared at a location. For each simulated dataset, determine the ranges from its simulated reports.

Classify a reported location as having recurrent multiple outbreaks if it has two or more peaks in at least three seasonal years. Classify it as having one outbreak if it has exactly one in at least three. The remaining locations are mixed. The manuscript's map shows the number of seasonal years with two or more outbreaks. Its comparison plots show the weekly observations alongside the detected peaks on the smoothed series.

Use `seasonal_outbreaks` to obtain counts and peak dates and heights. Pass native week starts and year boundaries as integer days from a common origin. Convert a peak midpoint with `origin + Day(peak.midpoint)`. For uncertainty in counts, timing or height, count peaks separately in each simulated or predicted series before aggregating draws. The height ratio requires two peaks and a positive first height. See the [export command](../scripts/README.md#export-reported-outbreaks-by-seasonal-year) and the [Figure 1 threshold comparisons](../paper/README.md#observed-outbreaks).

Run the synthetic examples with `julia --startup-file=no --project=. test/seasonal_outbreaks.jl`.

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

For US NREVSS, the fixed annual cross-assay contrast can exceed the hypothetical independent-row test-count SD ceiling. Its scale relative to the ceiling depends on how the reporting rows may covary. Will's next observation validation step is to establish what stable-contributor and assay-overlap summaries can constrain about reporting dependence and changes in testing eligibility. [Annual assay contrast uncertainty](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/audits/nrevss-annual-assay-uncertainty-2013-2019.md)

### Aggregate observation interface

The Julia package evaluates one weekly surveillance observation at a time. The constructors and likelihood parameters are exercised with synthetic fixtures.

- **Japan NESID.** `JapanObservation(cases, SentinelSites(network_sites, reporting))` stores the final table's reported paediatric case count and its paediatric sentinel network size in clinics and hospitals. Each site may account for multiple cases. The network size does not measure weekly RSV test volume, RSV reporting participation, or the catchment population. Track separately verified participation as `ReportingComplete` or `ReportingIncomplete`. Use `ReportingUnknown` with the published weekly network size alone. Preserve unavailable counts as `missing`. Any present case count, including zero, can be scored at the caller's expected reported count. [Weekly export and source definitions](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/audits/weekly-observations-2013-2019.md#columns).
- **US NREVSS.** `USObservation(method, positives, ReportedTests(method, tests); source_outlier)` uses the actual reported tests from the same method, `PCR` or `Antigen`. The three coverage states are `AbsentWeek` (missing response and denominator), `ZeroTestWeek` (source row with zero tests and zero detections), and `TestedWeek` (positive test denominator). The source outlier flag is independent metadata. Weekly lab participation is unavailable in the export. `observed_positivity` is the observed fraction for a tested week, including an observed zero, and returns `missing` otherwise. [Weekly export and source definitions](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/audits/weekly-observations-2013-2019.md#columns).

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

Assign each raw observation by its complete local week. Japan uses Monday–Sunday diagnosis weeks and the US uses Sunday–Saturday MMWR reporting weeks. Training runs from 1 January 2013 to 31 December 2016, tuning covers 2017 and the temporal holdout covers 2018–2019. Both endpoints of each period are inclusive. Score a row only if its first and last contributing dates fall in the same period. Keep a week that ends on a cutoff in that period. Leave a week that straddles the opening, a split or the end unassigned, with its counts, denominator and coverage flag intact. Retain the native source-week label and label-year assignment for a separate sensitivity analysis. [Cutoff diagnostic](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/audits/weekly-observations-2013-2019.md#check-candidate-calendar-cutoffs)

For a derived observation, require the full inclusive span from the earliest to the latest contributing observation date, including every week used in its numerator or denominator. A centred three-week value can therefore cross a split even when its labelled week lies wholly within training. Withhold the value from scoring if its contributor dates are unknown or cross a boundary.

Use the same assignments for separate, shared and partially pooled fits. Aggregate daily model output and align local weather using the source interval. Continue the daily trajectory across unscored weeks and provide the earlier weather and model history needed for lags and delays. Fit scaling and model parameters on training support, use tuning outcomes for model selection and reserve holdout outcomes for final evaluation. [Daily observation link](../src/observation_link.jl)

Use the pinned final-vintage Japan notifications and pinned historical US PCR export for the primary retrospective analysis. In a separate Japan sensitivity, pair archived counts with the sentinel-site denominators from the same release and compare vintages on matched native intervals. A historical as-of analysis remains pending. It requires a specified publication-lag rule, matched dated outcome releases in both countries, and predictors available at each cutoff. [Release provenance](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/audits/surveillance-audit-2013-2019.md#japan-release-provenance) · [Paired-vintage audit](https://github.com/will-s-hart/rsv-seasonality/pull/103) · [Issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

### Climate transfer in the four-location pilot

Use four single-location folds (Hokkaido, Okinawa, HHS Region 1 and HHS Region 5). Each retains a location from the target country. Run Japan-to-US and US-to-Japan transfer as two separate experiments. Fit on retained locations' complete 2013–2016 weeks, select on their 2017 weeks and evaluate the target on its complete 2018–2019 weeks. Keep crossing weeks in the daily recursion. Report scores by target and source so a US PCR log score and a Japan sentinel count log score each have an interpretable comparison. [Fold design](https://github.com/will-s-hart/rsv-seasonality/pull/67)

Specify denominator, coverage, missingness and source-flag screens before fitting. Within each comparison use common eligible native weeks and report the number and reasons for exclusions by location and period. Public source audits have already described some 2018–2019 observations. Protect comparative model evaluation from tuning by recording all model choices, screens and sensitivity specifications before using those outcomes for final scoring.

**Fit the weather reference inside each fold.** Use one resident-weighted daily temperature and specific-humidity pair per retained location and local date in 2013–2016. Give each location equal weight and each of its dates equal weight within location. Save the two weighted means and standard deviations and use the same reference to centre the climate response in all three fits. A constant input has no training contrast. Apply the frozen transforms to run-in, tuning and target weather. Include all earlier weather driving training predictions in the within-location design-rank check, while keeping the scaling dates fixed. [Two-feature design](#what-the-training-weather-can-identify-in-the-two-feature-ude)

**Check joint support before using target outcomes.** For each target day record its nearest retained training day's Euclidean distance in standardised temperature and humidity. For an interpretable reference, compute distances for retained training days with their entire calendar year excluded from the neighbour pool. Report median and upper-tail target distances and the fraction exceeding the retained reference's 95th percentile. Tabulate by target location, period and season, with run-in shown separately. For country-specific coefficients, repeat against the retained days of that country where available. Also show the paired weather points so gaps between seasonal trajectories are visible. Keep the planned evaluation weeks and report the exposure to extrapolation alongside scores. The percentile and daily design-rank checks describe the available weather contrasts. Use the weekly training likelihood to assess whether the observations distinguish those contrasts. [Identifiability diagnostic](#what-the-training-weather-can-identify-in-the-two-feature-ude)

**Freeze the target prediction rule.** A single-location fold can use a shared curve, a mixed curve with the target country's coefficient, or that country's separately fitted curve. In a country holdout the training likelihood contains no information about weights exclusive to the absent country. A shared curve transfers directly. For the mixed fit, a prespecified rule can transfer the fitted source coefficient or fix a target deviation to its prior mean under a specified hierarchical model. Name that assumption in the score. For separate fits, applying the source country's curve is a source-curve transfer benchmark. Neither experiment estimates an independent target climate curve.

For blind transfer, specify the target transmission intercept, opening state, observation link, dispersion where applicable and reporting scale using retained or external information independent of target outcomes. If a required blind input remains unknown, leave the blind observation score pending. The separately labelled calibrated score is eligible once its other required inputs are fixed. Fit only one prespecified observation-scale multiplier per target location on complete 2013–2016 target weeks. For a Japan count model this multiplies expected reports. For conditional US PCR positivity it multiplies the positive-to-background odds with the background shape fixed. Condition on the reported PCR test total when scoring. Keep the climate function, dynamics, initialisation and other likelihood parameters fixed in both comparisons and score the same eligible target weeks. [Aggregate observation interface](#aggregate-observation-interface) · [Issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34#issuecomment-7407251383)

Compare the joint response with calendar-only, simple single-variable and additive weather benchmarks on the same renewal and observation backbone. Compare contemporaneous weather with a prespecified short lag. Will and Torkel should calibrate quantitative criteria for advancing a more flexible response using repeated synthetic recovery on the verified pilot weather, including null scenarios, then record them before 2018–2019 model scoring. Evaluate score differences and uncertainty from refitting across countries and folds, and check whether the supported response contrasts persist under opening-state, observation and immunity sensitivities. Keep conclusions about country differences pending where profiles or score comparisons cannot distinguish them. [Climate comparators](#climate-response-and-comparators) · [Inference and recovery](#inference-identifiability-and-interpretation) · [Weather coverage](https://github.com/will-s-hart/rsv-seasonality/issues/22)

#### Proposed target transmission intercept and opening state

For the native-start pilot, fit a log transmission intercept and opening state for each retained location on its eligible complete 2013–2016 weeks. Fit them jointly with the candidate climate response and retained observation parameters. Express every intercept at the same fold-specific climate reference. The seven weather lag dates supply predictors for the first model day. The infection history needed at that day is a separate model input. [Training exports](pilot/pilot-geographic-holdouts.md#observation-files-for-fitting-and-tuning) · [Renewal state convention](../src/renewal.jl)

| Held target | Donors for its transmission intercept and opening state |
| --- | --- |
| Hokkaido | Okinawa |
| Okinawa | Hokkaido |
| HHS Region 1 | HHS Region 5 |
| HHS Region 5 | HHS Region 1 |
| Both US regions | Hokkaido and Okinawa, half weight each for each target |
| Both Japan prefectures | HHS Regions 1 and 5, half weight each for each target |

Use the two-parameter native opening from the synthetic rehearsal as the pilot candidate. Fit a susceptible fraction and one constant daily pre-opening infection rate per resident for each donor. Carry its log transmission intercept, susceptible fraction and per-resident infection history into the target calculation. Divide the donor's susceptible count and each daily history count by its day-one resident population. Average each quantity over the named donors with the table weights, matching history entries by lag before the native start. Thus the mean log intercept gives a geometric mean baseline reproduction potential. Multiply the resulting susceptible fraction and each history fraction by the target's day-one resident population. Initialise Japan on 31 December 2012 and the US on 30 December 2012, then advance each target on its own demography and weather through the crossing weeks. [Native starts and demographic inputs](#first-pilot-inputs) [Native-state profile](synthetic/synthetic-two-country-renewal.md#refit-local-transmission-reporting-and-the-native-opening-state)

Use a common history length covering the generation, recovery and observation delays in the comparison. Supply the history oldest first. The renewal model calculates the opening infected count from that history and the recovery survival probabilities, then assigns the population remainder to the recovered pool. With a common recovery distribution, the target's opening infected fraction is the same weighted average of donor infected fractions. This gives a direct check on lag order, population scaling and compartment balance. [Renewal implementation](../src/renewal.jl) · [Observation delay](../src/observation_link.jl)

Use this donor rule within each separate, shared and mixed fit. In a country holdout, the shared fit uses its shared curve. The mixed and separate source-curve benchmarks apply the retained country's fitted curve to target weather on the retained reference. Equal donor weights express an assumption about transferability. Record each donor's fitted values so the two single-donor predictions can show how much the country-transfer result depends on that assumption. Keep the dynamics identical for the blind and one-multiplier reporting comparisons. Both country directions still need a target-specific observation rule. Will and Torkel will review the proposal alongside the measured weather join before empirical scoring. [Pilot release](https://github.com/will-s-hart/rsv-seasonality/issues/108)

#### Observation inputs for blind transfer

| Stream | Published quantity available at a target week | Evidence needed to freeze a blind observation rule |
| --- | --- | --- |
| Japan final NESID | Designated paediatric sentinel network size. The recorded site count can enter a prespecified exposure rule. | An independently justified mapping from delayed infections to reported diagnoses and a count dispersion. That mapping needs a basis for RSV-specific reporting participation and catchment, or a transport assumption. Aggregate MHLW antigen billing supports timing checks at month and fiscal-year resolution. Weekly consultations, reporting fraction and tests for the target sentinel network remain unknown. |
| Historical US NREVSS PCR | Total reported PCR tests can serve as the conditioning denominator. | An independently justified detection-to-background odds scale, any time variation in background testing, and an observation variance rule. Estimating negative volume as total minus positive tests uses the target response. Weekly testing eligibility, repeat tests and fixed-contributor catchments remain unknown. |

For a single-location holdout, carrying parameters from the retained site in the same country is a transport assumption that can be specified before scoring. A country holdout transfers across distinct outcome streams. Both directions need independently specified observation assumptions before scoring. Use the published outcome-free denominators under the same rule in the blind and calibrated variants. A later change in reporting odds or case capture can invalidate a fixed calibration even with the correct incidence trajectory. [Japan and US source audit](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/audits/surveillance-audit-2013-2019.md) · [MHLW billing extract](../data/pilots/ndb-rsv-antigen/) · [Synthetic calibration check](synthetic/synthetic-two-country-renewal.md#target-observation-scale-calibration)

### Daily renewal implementation

`src/renewal.jl` and `src/observation_link.jl` implement the backbone above for one location. The code is checked on synthetic inputs only. It does not choose a climate response: every transmission modifier enters through a daily `log_reproduction` vector, e.g. `alpha_r .+ climate_response(theta, weather_r, context_r) .+ Z * gamma`. Torkel's response therefore plugs in without changing the dynamics or observation code.

| Component | Implemented choice |
| --- | --- |
| Delays | `DiscreteDelay(mass; first_lag)` holds whole-day masses. `discretize_delay(cdf, max_lag; first_lag)` maps a continuous delay `x` to lag `first_lag + floor(x)` and refuses truncation above `1e-3` by default. This adds about half a day to the mean: an Erlang generation interval with continuous mean 7.0 days gives a discrete mean of 7.5 days. |
| Generation and recovery | `RenewalModel(generation, recovery; incidence)`. Both delays start at lag ≥ 1. Recovery is the infection-to-immunity time. Every lag with generation-interval mass must have positive probability of not yet having recovered, so the generation interval stays separate from the infectious-period distribution. |
| Incidence link | `HazardIncidence()` (default) gives `S (1 - exp(-R Λ / N))`: it is smooth and cannot exceed `S`. `LinearIncidence()` gives `min(S, S R Λ / N)`. |
| Pools | Susceptible, infected and recovered pools are tracked at each day start. The infected pool is the sum of infection cohorts not yet recovered. Daily recoveries are `Σ h_a i_{t-a}`. A fraction `waning` (daily probability) of the recovered pool returns to susceptible. |
| Demography | `Demography(population, births)` takes resident population at day starts and daily births. Births enter the susceptible pool. The remaining change in population (deaths plus net emigration, negative for net immigration) is drawn from the susceptible and recovered pools in proportion to their size. The infected pool is exempt, so the pools sum exactly to the input population; tests check this to `1e-12`. Two approximations follow: infected people do not die or migrate during their short infection, and net migrants share the immunity profile of susceptible and recovered residents. When both pools are empty, net immigrants enter the susceptible pool. Maternal protection of newborns is not modelled. |
| Initial state | `InitialState(S_1, prehistory)` takes daily infections covering every positive-probability generation lag and every stored recovery lag. The initial infected pool follows from the prehistory and the recovery time. The recovered pool is the rest of the day-1 population. Prehistory, initial immunity and import pressure remain sensitivity parameters. |
| Count streams | `expected_weekly_reports(trajectory, delay, weeks; ascertainment)` computes `μ_w = Σ_{t∈w} ρ_t Σ_ℓ d_ℓ i_{t-ℓ}` over model-day ranges taken from the source week calendars. |
| Positivity streams | `conditional_test_positivity(A, B) = A / (A + B)`. If RSV-positive and RSV-negative tests are independent Poisson counts with means `A` and `B`, then the positives given the reported total are exactly binomial with this probability (checked in the tests). `A` is an ascertainment-scaled delayed incidence and `B` describes testing for other illness. Only the ratio `A/B` is identified: scaling both leaves the likelihood unchanged. `B` must therefore be specified, e.g. with a seasonal form for co-circulating viruses. This is a candidate link, not the settled US likelihood. Its independence and background assumptions should be checked against the NREVSS test volumes. |
| Summation | `total_loglikelihood(observations, models)` sums one stream's weekly log probabilities, skipping weeks without a response. |

**Daily demography inputs.** `interpolate_population` puts the annual panel estimates at their reference dates and interpolates linearly to model-day starts. The reference date is October 1 for the Japan prefectures and July 1 for US states and Puerto Rico. `spread_period_births` spreads monthly natality totals uniformly within each month, and `combine_demography` sums component geographies such as the states of an HHS region. `scripts/build_daily_demography.jl` applies these to the processed population and natality CSVs. It requires all 2013–2019 reference dates and months for every selected component in one country. The sidecar records input and output digests. Some defaults stand until Will and Torkel freeze the input window. Before the first or after the last audited estimate, population is held flat (`--burn-in linear` extends the nearest segment instead). Months outside 2013–2019 reuse the same calendar month of the nearest audited year. A month cut by the model start or end keeps the full month's daily rate. Population extrapolation also affects the days before the first 2013 reference date and after the last 2019 reference date. Compare the extrapolation and birth allocation conventions in sensitivity runs. The `hhs2-states` preset covers New Jersey and New York only, because Puerto Rico and US Virgin Islands monthly births are not among the verified inputs. Region 2 coverage remains part of the joint geography decision.

All routines are generic in the element type and fill preallocated arrays. Tests check gradients through the whole simulate → weekly mean → joint Japan/US likelihood chain. They use a minimal dual number (`test/dual_number.jl`) and compare against central finite differences, agreeing to `1e-5` relative. A local cross-check with ForwardDiff 1.0.1 agreed with finite differences to `3e-9`. ForwardDiff is not a package dependency. A reverse-mode AD that forbids array mutation (e.g. Zygote) would need a custom rule. Choosing the AD and optimizer combination remains Torkel's task.

`sample_poisson`, `sample_reports` (NB2) and `sample_positives` (binomial or beta-binomial) draw synthetic responses with exact dependency-free samplers. [Synthetic two-country check](synthetic/synthetic-two-country-renewal.md).

### First pilot inputs

Use Hokkaido, Okinawa, and HHS Regions 1 and 5 for the first integration pilot. Carry the final JIHS notifications and historical NREVSS PCR counts and denominators from the [staged observations](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/audits/weekly-observations-2013-2019.md#stage-the-retrospective-observation-panel). Defer HHS Region 2 because its PCR aggregate cannot identify the four jurisdictions’ shares and the territorial demography is incomplete. The territorial replay verifies 24 US Virgin Islands maternal-residence months. The other five years have 26 births to US Virgin Islands residents that occurred in Puerto Rico and no independent annual residence controls. A full-region sensitivity needs those controls and defined coverage for the partial counts. Keep the primary complete-local-interval assignment and the source-label sensitivity. Retain the source dates and day indices for weeks that cross a cutoff. [US scope agreement](https://github.com/will-s-hart/rsv-seasonality/issues/50#issuecomment-7373237792) · [Territorial review](https://github.com/will-s-hart/rsv-seasonality/issues/50#issuecomment-7386040286)

Start each daily table on the first day of its native surveillance calendar. The observation windows run from 31 December 2012 through 29 December 2019 for Japan and from 30 December 2012 through 28 December 2019 for the US. The opening crossing weeks retain their source labels and have an empty primary split. Use the committed demography subset with flat population outside its annual anchors. An independent replay verified the selected counts against the older archived files, including all 1,008 US monthly counts. [Demography replay](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-03_will_department_demography.md)

From the repository root, with the [pinned surveillance files](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/audits/surveillance-audit-2013-2019.md#reproduce-the-tabulations) and Julia on `PATH`, run:

```sh
python3 -B python/stage_first_panel.py data/raw/surveillance-audit \
    --output data/processed/first-panel
```

The bundle contains `weekly.csv`, daily CSVs and sidecars under `demography/`, and `manifest.json` with the local date windows and SHA-256 digests. `first_model_day` and `last_model_day` are inclusive, one-based indices into the matching location's daily rows. The terminal population row is one day after the last observation day and has no birth value. Weather can be joined by `location_id` and local date after the footprints and clock strata have been implemented.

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

### Synthetic comparison of shared and country-specific neural weights

The [daily climate response](../src/climate_response.jl) maps standardised temperature and specific humidity through a tanh hidden layer to daily log reproduction. Each fit centres the response on the same fixed set of training location-days, including when the weights change. The renewal intercept supplies the level.

The [synthetic pooling experiment](../scripts/synthetic_climate_pooling.jl) isolates the last layer first. It fixes two hidden features, `tanh(T)` and `tanh((T + q)/2)`, where both inputs use the pooled 2013–2016 daily means and population standard deviations. It fits the output weights on a five-value grid for each feature. Two locations per country contribute their native weekly likelihoods. The shared fit uses one pair of weights, the mixed fit shares the temperature weight and estimates the joint weight per country, and the separate fit estimates both weights per country. The mixed fit estimates its country weights freely. A shrinkage penalty would be a further modelling choice. Across the three fits the synthetic observation and renewal parameters stay at their generating values.

When standardised humidity equals temperature throughout the reference and simulated histories, the two centred features coincide. Each country's daily trajectory then depends only on the sum of its weights. In the mixed fit a common increment to the temperature weight can be offset by the same decrement to each country's joint weight. Even exact weekly observations cannot distinguish that direction. With partially overlapping weather, inspect the country likelihood grids alongside the error in the fitted daily response on the sampled weather.

Run `julia --startup-file=no --project=. scripts/synthetic_climate_pooling.jl` (optional integer seed, default 20261202). The synthetic truth is mixed. Fits use complete local weeks in 2013–2016 and are scored separately by country on complete local weeks in 2017. The output includes each country's training likelihood grid, fitted coefficients, tuning log likelihood, number of tuning location-weeks and root mean squared error against the true daily log response on 2017 weather. The seed directory under `results/synthetic-climate-pooling/` also contains the run record. Single-seed scores measure conditional recovery in this fixture. Repeated seeds and refitted nuisance parameters are needed to assess uncertainty.

#### Separate US readout profile

For each synthetic seed, form the two-column US block on every simulated day from 1 December 2008 to the final complete training Saturday. Use the original four-location training scale and remove each US location's feature means for the singular value decomposition. Orient the unit right singular vector for the smallest singular value towards decreasing temperature weight. Starting at the planted US pair `(-0.125, -0.125)`, score displacements from −0.25 to +0.25 in steps of 0.025. Also score the exact pairs `(-0.25, 0)` and `(0, -0.25)`. These preserve the coefficient sum and can lie off the singular-vector line.

This is a conditional likelihood slice. Keep the perpendicular coefficient, long opening history, transmission intercepts, renewal parameters, reporting scales, negative-test background and binomial family at their generating settings. Use all 416 complete US training location-weeks and carry the trajectory forward to the 104 complete tuning location-weeks. Measure tuning response error on all 730 synthetic US location-days in 2017 against the planted daily contribution to log reproduction. Tuning scores and errors have no role in choosing the direction or fitting coefficients.

Run `julia --startup-file=no --project=. scripts/synthetic_us_readout_profile.jl 20261206`. The seed directory under `results/synthetic-us-readout-profile/` records the direction and opening and nuisance values, each candidate's scores and daily-response RMSE, and each synthetic location-week's dates, counts and candidate probability. Use the probabilities with the same test totals for a reporting-family replay. Fit any reporting scale or dispersion on training weeks only and freeze it for tuning. [Julia entry point](../scripts/synthetic_us_readout_profile.jl) · [Issue #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)

### What the training weather can identify in the two-feature UDE

The [synthetic pooling experiment](https://github.com/will-s-hart/rsv-seasonality/blob/b5eee04/scripts/synthetic_climate_pooling.jl) fixes two hidden features, $x=\tanh(T)$ and $z=\tanh((T+q)/2)$, on training-standardised temperature and specific humidity. With free location intercepts, subtract each location's mean feature vector from its daily rows. This removes any constant that its intercept can absorb, including the common feature-centring offset. Let $J$ and $U$ indicate the two countries. Stack the following columns across the daily histories driving the training predictions, including run-in days when weather enters the dynamics.

| Output weights | Columns after removing location means |
| --- | --- |
| Both shared | $x, z$ |
| Shared temperature-feature weight, country-specific joint-feature weights | $x, Jz, Uz$ |
| Both separate by country | $Jx, Jz, Ux, Uz$ |

A null vector gives a change in weights that the location intercepts can absorb on every included day. With fixed initial states and other parameters this preserves the daily reproduction trajectory and every weekly observation likelihood. Full column rank distinguishes the weights at the level of daily climate responses. Weekly aggregation, unknown initial states and reporting parameters can still obscure those distinctions. [Renewal and observation links](#daily-renewal-implementation)

**Worked example.** Suppose all within-location feature contrasts are multiples of the directions below. A direction has arbitrary scale. For example, the Japan and US contrasts in the second row could be $(1/4,1/4)$ and $(1/4,1/2)$ from a common zero-feature day. The entries give the number of distinguishable weight combinations out of the number fitted.

| Japan directions | US directions | Shared | Mixed | Separate |
| --- | --- | ---: | ---: | ---: |
| (1, 1) | (1, 1) | 1/2 | 2/3 | 2/4 |
| (1, 1) | (1, 2) | 2/2 | 2/3 | 2/4 |
| (1, 1) and (1, 0) | (1, 2) | 2/2 | 3/3 | 3/4 |

In the second row the two shared equations have determinant one. For synthetic response contrasts of 2 and 3 per unit direction, the unique shared solution is $(a,b)=(1,1)$. The mixed equations are $a+b_J=2$ and $a+2b_U=3$. Both $(a,b_J,b_U)=(1,1,1)$ and $(0,2,1.5)$ fit exactly. Equality of the country weights is therefore untestable from these directions even with exact daily responses. Adding the independent Japan contrast in the last row identifies $a$ and hence both mixed country weights. The separate US fit still has just one equation for two weights. These are algebraic fits to constructed feature contrasts.

The first row shows why the estimand matters. There the two countries observe the same feature direction. Subtracting their slopes cancels $a$ and gives $b_J-b_U$, even though the three individual mixed weights cannot all be recovered. In the second row, subtraction gives $b_J-2b_U$. The changed weather direction improves identification under full sharing while removing the direct estimate of the country-weight difference.

For the first empirical fit, form the three matrices on the same training histories after fixing scaling and spatial aggregation. Inspect their singular values and the weight combinations associated with small values. Profile weak directions on common weekly training support, refitting location intercepts and agreed observation parameters on those weeks. Repeat under prespecified opening-state, observation and immunity settings. Compare function-scale contrasts and their uncertainty on weather observed in both countries. This shows whether the observations can resolve a country contrast allowed by the model. [Issue #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)

### Comparing the nested fixed-feature readouts

At the all-location lag-zero baseline, the mixed readout reduces to the shared readout when the US and Japanese joint-feature weights coincide. The separate readout reduces to the mixed readout when the two temperature-feature weights coincide, with a free joint-feature weight in each country. For the second comparison, profile the US-minus-Japan temperature weight through zero and refit the common temperature component, both joint-feature weights and the same local and reporting parameters at each coordinate. Start the equality fit from the corresponding mixed fit. With identical bounds, features, opening rule and observation terms, this parameter mapping must reproduce its weekly predictions and log likelihood before optimisation. [Training profile](https://github.com/will-s-hart/rsv-seasonality/pull/212)

For each contrast vector `c`, use the within-location centred daily design `X = U S V′` on the propagated training dates. In a full-rank design with `N` rows, a signed daily RMS step `r` corresponds to a coefficient difference `r √N ‖S⁻¹ V′c‖₂` when the other climate weights can adjust. This scales the grid around equality. The weekly likelihood determines its shape after refitting. [Julia grid command](../scripts/pilot_pooling_contrast_grid.jl) · [Training evidence and replay instructions](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-10_2_torkel_codex.md)

## Julia implementation and joint inference

Use a single differentiable daily renewal implementation with interchangeable climate-response functions. Will leads renewal dynamics and the observation model; Torkel leads the neural component, automatic differentiation, and optimization. Both share responsibility for the behavioural assumptions and multi-country interpretation.

Proposed tools: CSV/DataFrames for tables, NCDatasets for climate, Lux/ComponentArrays for explicit neural parameters, and an optimization/automatic-differentiation combination tested on the renewal recursion. These are candidates, not dependencies installed in the skeleton; [Lux documentation](https://lux.csail.mit.edu/stable/) describes explicit parameter/state handling. Pin a tested environment when implementing it. Check gradients against finite differences on a short trajectory. The [daily renewal implementation](#daily-renewal-implementation) is dependency-free and already passes forward-mode dual-number gradient checks.

## Inference, identifiability, and interpretation

Begin with a joint penalized likelihood/MAP fit over the entire incidence trajectory, observation parameters, and climate response. A two-stage estimated-Rt/weather regression is a diagnostic benchmark with propagated uncertainty, not the final estimator. Use multiple starts; inspect ridges in baseline, ascertainment, and initial immunity. First fit deterministic expected incidence with observation noise; add a latent process model only if needed and computationally supportable.

Before empirical interpretation, simulate the actual locations' weather under null, monotone, U-shaped, and interacting climate mechanisms, including wrong immunity, changing testing, rainfall effects, and contact shifts. Measure recovery of function values and supported curve features, rather than individual neural weights. For flexible models, use block/parametric bootstrap refitting and independent initialization; an optimization ensemble alone is not a confidence interval. Use posterior sampling for manageable parametric benchmarks if feasible.

Fit the initial two-country panel jointly and evaluate held-out contiguous years and regions in both countries. Also test leave-country-out transfer in both directions, with separate blind and one-multiplier calibration scores under the [pilot transfer protocol](#climate-transfer-in-the-four-location-pilot). Freeze the shared curve before final evaluation. Use predictive log scores, interval coverage, timing, and epidemic size where scale is identifiable. Reserve COVID-era and later surveillance/prevention epochs for separate perturbation tests. Additional countries can strengthen climate overlap and test adaptation once this joint design works.

Report climate-support maps and uncertainty on the sampled trajectories. Elevated low/high ends of a U-shaped one-dimensional curve are not evidence of two interior local maxima. Two annual transmission peaks along a country's climate trajectory are also different from two incidence peaks: depletion and mixing can suppress or shift outbreaks. Assess extrema only within supported climate ranges; use counterfactual climate/mixing swaps with explicit extrapolation flags and label these as model-based scenarios. If different climate surfaces fit equally well, report the non-identifiability rather than selecting an attractive double peak.
