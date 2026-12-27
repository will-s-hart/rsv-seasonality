# Model and inference

## From daily infections to weekly observations

We compared two ways to represent seasonality in a deterministic renewal model for RSV. The harmonic reference gave each location its own repeating annual cycle. The weather model related daily transmission to temperature and specific humidity using the same two slopes in all locations. In both models, an outbreak depleted the susceptible population. Even an identical seasonal cycle in transmission could therefore produce different epidemics in successive years.

Within a location, let $S_t$ and $N_t$ be the susceptible and total populations at the start of day $t$, and $I_t$ the number of new infections during that day. We calculated infectious pressure $\Lambda_t$ from past infections weighted by the generation interval $g_a$, plus a constant importation term proportional to the opening population $N_1$. Writing $R_t$ for reproduction potential in a fully susceptible population gives

```math
\Lambda_t = \sum_{a=1}^{21} g_a I_{t-a} + 2 \times 10^{-6} N_1,
\qquad
I_t = S_t \left[1-\exp\left(-R_t\Lambda_t/N_t\right)\right].
```

We started on 31 December 2012 in Japan and 30 December 2012 in the US. At each location we fitted a constant infection rate for the preceding 40 days, capped at 0.02 per resident per day. This history and the recovery distribution determined how many people were still infected at the start. We fitted the susceptible share of the remainder and classified the rest as recovered.

The recovery delay governed movement into the recovered group. Each day a fraction $1-\exp(-1/300)$ of the recovered population returned to susceptibility. We allocated net exits or arrivals in proportion to the sizes of the susceptible and recovered groups, then added births to the susceptible group. [Daily update](../src/renewal.jl) · [Initial population and importation](../src/training_profile.jl) · [Opening state and fixed delays](../scripts/pilot_training_profile.jl)

We used fixed Erlang distributions for the following delays. For a continuous duration $x$ in days, the discrete lag was the first allowed lag plus $\lfloor x\rfloor$. We discarded mass beyond the last allowed lag and renormalised the remainder. The means below describe the continuous distributions before discretisation. We used a 7-day mean generation interval to approximate the published RSV household serial interval. The 10-day mean recovery delay and the 300-day immunity timescale were assumptions. [Vink et al. (2014)](https://doi.org/10.1093/aje/kwu209)

| Delay | Shape | Mean (days) | Allowed lags (days) |
| --- | ---: | ---: | ---: |
| Generation interval | 8 | 7 | 1–21 |
| Infection to recovery | 4 | 10 | 1–35 |
| Infection to report, Japan | 4 | 5.5 | 0–25 |
| Infection to report, US | 4 | 6.5 | 0–30 |

Let $d_\ell$ be the probability of a reporting delay of $\ell$ days in the relevant country. For each local surveillance week $w$, we summed the delayed infections and applied a fitted reporting scale $\rho$ specific to the location. The resulting quantity $A_w=\rho\sum_{t\in w}\sum_\ell d_\ell I_{t-\ell}$ entered the two observation models differently.

- In Japan, the expected case count $\mu_w$ was $A_w$ times the number of paediatric sentinel sites. The negative-binomial variance was $\mu_w+\mu_w^2/\phi$, with one fitted shape $\phi$ across retained prefectures.
- In the US, the reported PCR test count $n_w$ served both as the background in the positivity link $p_w=A_w/(A_w+n_w)$ and as the number of trials. The positive count followed a beta-binomial distribution with mixing shapes $\kappa p_w$ and $\kappa(1-p_w)$, with one fitted concentration $\kappa$ across retained regions.

The same infection history can yield different surveillance counts as exposure changes. Neither the reporting scale nor the underlying infection history directly measures ascertainment or population attack rates. [Observation rules](../notes/decisions.md#pilot-freeze) · [Weekly predictions](../scripts/pilot_blind_predictions.jl)

## Seasonal terms and estimation

We wrote $\log R_t=\alpha+f_t$ with a separate intercept $\alpha$ for each location. We constrained the baseline $\exp(\alpha)$ to 1.05–6. The daily $R_t$ could fall outside this range once the seasonal term entered. The harmonic reference used local sine and cosine coefficients at the annual and semiannual frequencies. We measured phase from 1 January 2013 with a period of 365.25 days. This gave 16 seasonal coefficients across the four locations.

The linear weather model used $f_t=\beta_T z_{T,t}+\beta_q z_{q,t}$ without additional harmonic terms. Here $z_{T,t}$ and $z_{q,t}$ are standardised temperature and specific humidity on the day of infection (zero lag). We calculated each variable’s mean and standard deviation over all 2013–2016 days, weighting retained locations equally. We kept this reference fixed for prediction. [Seasonal terms](../scripts/pilot_training_fit.jl) · [Weather scaling](../scripts/pilot_weather_directions.jl)

For each primary model we jointly estimated seasonal terms, local parameters and dispersions by maximising the sum of weekly log likelihoods across retained locations. The full panel contributed 830 complete [location-weeks](../notes/pilot/pilot-geographic-holdouts.md#proposed-folds-and-exact-support). We calculated gradients by forward-mode automatic differentiation in Julia and optimised with L-BFGS. The primary fits used eight seeded starts, increased to 24 for harmonics in the temporal analysis and when holding out Hokkaido or HHS Region 5.

If L-BFGS did not report convergence for a start, we tried BFGS from its endpoint and kept the new result if it matched or improved the objective. We then ranked the endpoints by training log likelihood and used the spread of the best three to assess agreement across starts. We required the selected fit to have a maximum absolute gradient of at most $10^{-4}$ in optimiser coordinates. If the best endpoint exceeded this limit, we tried a stricter BFGS refinement, followed by Newton trust-region refinement if the gradient still exceeded the limit. [Optimiser implementation](../scripts/pilot_training_profile.jl)

A small gradient could conceal two problems. First, the transformation enforcing a bound flattens near its limit. Near the lower bound we therefore also examined the derivative of the training log likelihood with respect to $\alpha$ itself. Second, several starts can reach the same local optimum. We checked whether the all-location harmonic fit achieved a higher likelihood on the retained locations than the corresponding geographic fit. We refitted harmonics from combinations of location-specific solutions at the original floor. At a lower floor of 0.5 we included these combinations, the best solution from the first refit and the configured starts. We report these refits as post hoc sensitivity analyses alongside the frozen comparison. [Fit settings](../configs/frozen/README.md) · [Fit diagnostics](../notes/pilot/pilot-manuscript-checks.md#why-these-checks)

### Use of the tuning year

The pre-freeze comparisons used 2017 scores to compare harmonics with linear weather and assess the seven-day weather lag and binomial PCR sensitivities. The freeze kept zero-lag linear weather and location-specific annual and semiannual harmonics as the primary pair, with the beta-binomial model for US PCR positives. Within each configured primary search, 2013–2016 training likelihood determined the selected endpoint. We used the 2017 scores to choose the shared neural setting and to test whether it qualified for promotion. [Comparator ladder](../notes/results.md#m2-comparator-ladder) · [Freeze and fit pins](../notes/decisions.md#pilot-freeze)

### Neural model selection

We also fitted a shared neural response to the same two standardised variables. Each of two or four hidden units applied the hyperbolic tangent to a weighted sum of both variables plus a bias. We centred the weighted sum of unit outputs over the pooled training weather. We fitted the network jointly with the local and dispersion parameters, subtracting 0.1 or 1 times the sum of squared network parameters from the training log likelihood. [Response function](../src/climate_response.jl)

For each setting we measured the gain in summed log predictive probability over the better of the harmonic and linear models on the same 52 weeks of 2017 at each location. We took the largest gain in each country, then the smaller of those two gains, so the same setting had to improve prediction somewhere in each country. The maximum across settings had to exceed both zero and the largest corresponding statistic across two sets of simulations generated by the harmonic model, with and without a shift in Japanese reporting. We required convergence of both simple fits and all four neural fits in the empirical comparison and in at least one complete simulation per null scenario. Only complete, converged simulations set the threshold.

The second criterion concerned recovery of a known neural response in simulations. We retained draws on which the leading setting and both simple models converged. We centred the fitted and generating log responses separately within each location over the training years. For each draw we calculated the root mean square error between those responses across days. At every location, the leading setting’s median error across draws had to fall below each simple model’s median. The four-unit network with penalty 0.1 passed the synthetic recovery check but missed the empirical prediction threshold, so it remained secondary. [Selection rule](../notes/decisions.md#neural-promotion-and-setting) · [Supplement C](supplement.md#supplement-c-neural-model-selection)

## Prediction and scoring

[Figure 1](figures/01-evaluation-design.svg) shows the two prediction designs. For temporal prediction, we fitted all four locations on 2013–2016 and used a single forecast origin at the end of training. We propagated the daily state through the 2017 tuning year and into 2018–2019 without updating it from later outcomes. Predictions used realised weather, demography and recorded surveillance exposure.

For geographic prediction, we held out each location in turn and refitted both models on 2013–2016 data from the remaining three. For blind prediction we used the target’s weather, demography and exposure without its outcomes. The other location in the same country supplied the intercept, opening susceptible fraction, prehistory rate, reporting scale and, for the reference, harmonic coefficients. The weather model applied the retained slopes and training scales to the target’s weather. Each model used the dispersion estimated for that surveillance stream in the retained fit.

For a separate calibrated prediction, we used complete target weeks in 2013–2016 to estimate a single reporting multiplier per model by maximum likelihood, bounding its logarithm between −4 and +4. This scaled expected reports in Japan or positivity odds in the US, with the infection trajectory and dispersion held fixed. For Japan, we required a root of the NB2 log-likelihood derivative strictly inside the log bounds and located it by bisection. For the US, the beta-binomial search included both log-bound endpoints and required the log-likelihood upper bound to be within $10^{-6}$ log units of the selected value. We could not score transfer between countries in either direction. The donor data alone provided no mapping from infections to the other country’s surveillance counts or estimate of its dispersion. [Transfer and calibration](../data/pilots/m5-blind/README.md#same-country-calibration) · [Frozen calibration rules](../notes/decisions.md#pilot-freeze-m4-proposal-15-december-2026) · [Cross-country eligibility](../notes/decisions.md#cross-country-observation-eligibility-m4-follow-up-17-december-2026)

Registration was internal to the project repository, where we fixed the evaluation protocol before the formal release of evaluation outcomes for scoring. We fixed the blind predictions before releasing the earlier target counts for calibration, then fixed the calibrated predictions before releasing evaluation counts to the scorer. Earlier source quality checks and scoring rehearsals also used evaluation outcomes. [Prior access to observations](data-and-observation.md) · [Release order](../notes/decisions.md#m5-production-on-wills-side-22-december-2026)

Within each location we compared the models on identical complete surveillance weeks, summing the natural log probabilities assigned to the observed counts. Predictive distributions treated fitted parameters as fixed. We kept the two surveillance scales separate. The primary difference $D$ was the linear weather total minus the harmonic total at each model’s own dispersion. Annual subtotals used the week midpoint. Across the qualifying harmonic-null and Japanese reporting-shift simulations, the largest local gain for linear weather rounded up to 6.14 log units per 52 weeks and came from the reporting-shift scenario. The pure harmonic null reached 4.91 log units. We scaled the descriptive benchmark to the number of scored weeks $n$, giving $B=6.14\,n/52$. The benchmark has no associated significance level. [Synthetic benchmark](https://github.com/will-s-hart/rsv-seasonality/pull/407)

A country met the registered criterion if both locations had $D>0$ and at least one had $D>B$ over the two evaluation years. We assigned “Shared climate response supported” if both countries met it, “Supported in one country only” if exactly one did and “Not supported” otherwise. Only the two-year temporal totals determined the class. This rule assesses predictive performance and leaves open whether the countries have equal responses. [Registered rule](../notes/decisions.md#freeze-addendum-20-december-2026)

### Secondary comparisons

Three registered secondary comparisons used the same temporal weeks. To assess how dispersion affected the ranking, we scored both predictions at each primary fit’s dispersion in turn, preserving the expected case counts or PCR positivity. To assess year-specific weather, we refitted and propagated the linear model on each location’s repeating 2013–2016 calendar-day mean weather, keeping the original scaling and averaging the adjacent dates for 29 February. Finally, we refitted the shared four-unit network with penalty 0.1 on actual weather, independently of the fit used in the tuning comparison. [Secondary fits](../data/pilots/m5-secondaries/README.md)

### Calendar baselines

The post hoc calendar comparisons fitted four baselines on complete native 2013–2016 weeks and scored them on matched complete 2017 weeks at each model’s own dispersion and at each of the two common dispersion settings from the frozen temporal pair. The one-time O1 comparison also scored predictions from these recipes on the registered 2018–2019 temporal weeks. [Calendar baseline specification](../notes/pilot/pilot-manuscript-checks.md#c2-calendar-baselines) · [O1 prediction records](../data/pilots/o1-temporal-baselines/README.md)

- **Calendar regression without renewal** fits a separate intercept and annual and semiannual sine–cosine pairs by location. The phase is the day of year of the week midpoint minus one-half, divided by the number of days in that year. Japan uses NB2 with a log link, the log sentinel-site offset and a shape shared across prefectures. The US uses beta-binomial positives conditional on the reported number of tests, with a logit link for positivity and a concentration shared across regions.
- **Renewal with shared harmonics** fits one set of annual and semiannual sine–cosine coefficients across the four locations, with separate baseline reproduction potentials.
- **Renewal with constant transmission** fits a separate constant reproduction potential for each location.
- **Renewal with location-specific annual harmonics** fits annual sine and cosine coefficients and a baseline reproduction potential separately for each location.

The three renewal baselines fit local opening states and reporting scales and use the same observation links and dispersion structure as the primary renewal models. They use the lower reproduction-number floor of 0.5, and the harmonic arms use the frozen daily phase convention. [Calendar regression implementation](../scripts/pilot_calendar_regression.jl) · [Calendar renewal implementation](../scripts/pilot_calendar_renewal.jl)
