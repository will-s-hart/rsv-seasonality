**Ready for review**

# Draft the pilot model and inference methods

[M8 #627, item 1](https://github.com/will-s-hart/rsv-seasonality/issues/627) · Base `main` at `9008fd0d43f65181d2d439c9942899925832f40b`.

The [complete section](#model-and-inference) follows daily infections through to the weekly surveillance scores. It explains the neural selection rule, why a small gradient can hide a poor fit, and which predictions determine the registered class. The draft stops at the [methods section](../manuscript/outline.md). It adds no held-out estimates.

**Placement and next action.** Publication rejected `manuscript/model-and-inference.md` as an unexpected public path. The section is included below for review. Please have a contributor with manuscript write access place it at that path before integration. In a checkout without that file, the following command extracts only the section, including its Figure 1 and Supplement C links.

```sh
(
  set -euC
  file=reports/2026-12-25_torkel_codex.md
  awk '/^# Model and inference$/ {copy=1} /^<!-- End of manuscript section -->$/ {exit} copy' "$file" > manuscript/model-and-inference.md
  git add manuscript/model-and-inference.md
  make docs PYTHON="python3 -B"
  git diff --cached --check
)
```

## Numbers and sources for integration

| Source | Quantities used in the text |
| --- | --- |
| [Daily model](../scripts/pilot_training_profile.jl) and [calendar](../scripts/pilot_weather_directions.jl) | Opening on 31 December 2012 in Japan and 30 December in the US. Prehistory 40 days, rate capped at 0.02. Importation adds 2 × 10⁻⁶ times the opening population. Waning probability 1 − exp(−1/300). |
| [Delay definitions](../scripts/pilot_training_profile.jl) and [discretisation](../src/renewal.jl) | Erlang shape, continuous mean and lag range in days for generation (8, 7, 1–21), recovery (4, 10, 1–35), Japan reporting (4, 5.5, 0–25) and US reporting (4, 6.5, 0–30). |
| [Estimation](../scripts/pilot_training_fit.jl), [frozen fits](../configs/frozen/README.md) and [harmonic sensitivity](../notes/pilot/pilot-manuscript-checks.md#c1-harmonic-reference) | Two zero-lag slopes or 16 local harmonic coefficients in annual and semiannual pairs, period 365.25 days from 1 January 2013. Baseline reproduction number 1.05–6, post hoc floor 0.5. Eight or 24 starts, best three objectives, gradient limit 10⁻⁴. |
| [Neural selection](../notes/synthetic/synthetic-linear-promotion.md) | Two or four units, penalties 0.1 or 1, four settings against two simple fits over 52 tuning weeks. Four units with 0.1 passed synthetic recovery and failed the empirical prediction criterion. |
| [Fold counts](../notes/pilot/pilot-geographic-holdouts.md#proposed-folds-and-exact-support) and [freeze](../notes/decisions.md#pilot-freeze) | Four locations, 830 training location-weeks in 2013–2016, tuning in 2017, evaluation in 2018–2019. Three locations retained per geographic fit. One log multiplier per target and model in [−4, +4]. |
| [Registered rule and three secondaries](../notes/decisions.md#freeze-addendum-20-december-2026) | Both locations positive and at least one above 6.14 × weeks / 52 in each country. Both common dispersions, seasonal profile with 29 February interpolated, separate four-unit fit with penalty 0.1. |

## Checks and limits

All ten [empirical training records](../data/pilots/m5-blind/fits/) matched their frozen configurations and passed the gradient check. Before final refinement the three best harmonic objectives spanned 19.65 log units in the temporal fit and 15.01 without Hokkaido. The spread was below 0.000002 in the other eight fits. In particular, close agreement across starts did not rule out the [better geographic solutions](../manuscript/results.md#harmonic-fit-diagnostics-and-2017-sensitivity-comparisons) without Okinawa or HHS Region 1. The comparison below uses the three best starts because the saved `start_objective_spread` covers all starts.

```sh
julia --startup-file=no --project=. - data/pilots/m5-blind/fits/*/*/run.toml <<'JL'
using TOML
@assert length(ARGS) == 10
for file in ARGS
    r = TOML.parsefile(file)
    fold, model = splitpath(file)[end-2:end-1]
    @assert r["run_configuration"] == TOML.parsefile("configs/frozen/$model-$fold.toml")
    @assert r["training_only"] && !r["synthetic"] && r["selected_fit"]["converged"]
    @assert r["selected_fit"]["gradient_maximum"] <= r["gradient_tolerance"] == 1e-4
    values = sort([s["objective"] for s in r["start_diagnostics"]])
    @assert length(values) == r["starts"]
    println(fold, " ", model, " ", length(values), " starts, best-three spread ", values[3]-values[1])
end
JL
```

Julia 1.13.5 reproduced these diagnostics from the saved fits. I checked the equations against the implementation and the prediction designs against [Figure 1](../manuscript/figures/01-evaluation-design.svg). Documentation and whitespace checks passed in a disposable Git copy both before and after extraction. No model was refitted or scored and no evaluation outcomes were read. The separate response-shape draft awaits [#636](https://github.com/will-s-hart/rsv-seasonality/pull/636) on `main`.

---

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

We used fixed Erlang distributions for the following delays. For a continuous duration $x$ in days, the discrete lag was the first allowed lag plus $\lfloor x\rfloor$. We discarded mass beyond the last allowed lag and renormalised the remainder. The means below describe the continuous distributions before discretisation.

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

For each primary model we jointly estimated seasonal terms, local parameters and dispersions by maximising the sum of weekly log likelihoods across retained locations. The full panel contributed 830 complete [location-weeks](../notes/pilot/pilot-geographic-holdouts.md#proposed-folds-and-exact-support). We calculated gradients by forward-mode automatic differentiation in Julia and optimised with L-BFGS. The primary fits used eight seeded starts, increased to 24 for harmonics in the temporal analysis and when holding out Hokkaido or HHS Region 5. We recorded the spread of the three highest training log likelihoods, selected the best solution and refined it with BFGS and then a Newton trust-region method if needed. We required a maximum absolute gradient of at most $10^{-4}$ in optimiser coordinates.

A small gradient could conceal two problems. First, the transformation enforcing a bound flattens near its limit. At the lower bound we therefore also examined the derivative of the training log likelihood with respect to $\alpha$ itself. Second, several starts can reach the same local optimum. We checked whether the all-location harmonic fit achieved a higher likelihood on the retained locations than the corresponding geographic fit. We refitted harmonics from combinations of location-specific solutions at the original floor. At a lower floor of 0.5 we included these combinations, the best solution from the first refit and the configured starts. These post hoc checks left the frozen fits unchanged. [Fit settings](../configs/frozen/README.md) · [Fit diagnostics](../notes/pilot/pilot-manuscript-checks.md#why-these-checks)

### Neural model selection

We also fitted a shared neural response to the same two standardised variables. Each of two or four hidden units applied the hyperbolic tangent to a weighted sum of both variables plus a bias. We centred the weighted sum of unit outputs over the pooled training weather. We fitted the network jointly with the local and dispersion parameters, subtracting 0.1 or 1 times the sum of squared network parameters from the training log likelihood. [Response function](../src/climate_response.jl)

For each setting we measured the gain in summed log predictive probability over the better of the harmonic and linear models on the same 52 weeks of 2017 at each location. We took the largest gain in each country, then the smaller of those two gains, so the same setting had to improve prediction somewhere in each country. The maximum across settings had to exceed both zero and the largest corresponding statistic across two sets of simulations generated by the harmonic model, with and without a shift in Japanese reporting. We required convergence of both simple fits and all four neural fits in the empirical comparison and in at least one complete simulation per null scenario. Only complete, converged simulations set the threshold.

The second criterion concerned recovery of a known neural response in simulations. We retained draws on which the leading setting and both simple models converged. We centred the fitted and generating log responses separately within each location over the training years. For each draw we calculated the root mean square error between those responses across days. At every location, the leading setting’s median error across draws had to fall below each simple model’s median. The four-unit network with penalty 0.1 passed the synthetic recovery check but missed the empirical prediction threshold, so it remained secondary. [Selection rule](../notes/decisions.md#neural-promotion-and-setting) · [Supplement C](../manuscript/supplement.md#supplement-c-neural-model-selection)

## Prediction and scoring

[Figure 1](../manuscript/figures/01-evaluation-design.svg) shows the two prediction designs. For temporal prediction, we fitted all four locations on 2013–2016 and propagated the daily state through the 2017 tuning year and into 2018–2019 without updating it from later outcomes. Predictions used realised weather, demography and recorded surveillance exposure.

For geographic prediction, we held out each location in turn and refitted both models on 2013–2016 data from the remaining three. For blind prediction we used the target’s weather, demography and exposure without its outcomes. The other location in the same country supplied the intercept, opening susceptible fraction, prehistory rate, reporting scale and, for the reference, harmonic coefficients. The weather model applied the retained slopes and training scales to the target’s weather. Each model used the dispersion estimated for that surveillance stream in the retained fit.

For a separate calibrated prediction, we used complete target weeks in 2013–2016 to estimate a single reporting multiplier per model by maximum likelihood, bounding its logarithm between −4 and +4. This scaled expected reports in Japan or positivity odds in the US, leaving the infection trajectory and dispersion fixed. We could not score transfer between countries in either direction. The donor data alone provided no mapping from infections to the other country’s surveillance counts or estimate of its dispersion. [Transfer and calibration](../data/pilots/m5-blind/README.md) · [Cross-country eligibility](../notes/decisions.md#cross-country-observation-eligibility-m4-follow-up-17-december-2026)

For the registered evaluation, we fixed the blind predictions before releasing the earlier target counts for calibration. We fixed the calibrated predictions before releasing evaluation counts to the scorer. [Release order](../notes/decisions.md#m5-production-on-wills-side-22-december-2026)

Within each location we compared the models on identical complete surveillance weeks, summing the natural log probabilities assigned to the observed counts. Predictive distributions treated fitted parameters as fixed. We kept the two surveillance scales separate. The primary difference $D$ was the linear weather total minus the harmonic total at each model’s own dispersion. Annual subtotals used the week midpoint. We scaled a descriptive benchmark of 6.14 log units per 52 weeks to the number of scored weeks $n$, giving $B=6.14\,n/52$. The benchmark rounded up the largest local gain for linear weather in a [simulation with harmonic seasonality](../notes/decisions.md#pilot-freeze-m4-proposal-15-december-2026) and has no associated significance level.

A country met the registered criterion if both locations had $D>0$ and at least one had $D>B$ over the two evaluation years. We assigned “Shared climate response supported” if both countries met it, “Supported in one country only” if exactly one did and “Not supported” otherwise. Only the two-year temporal totals determined the class. This rule assesses predictive performance and leaves open whether the countries have equal responses. [Registered rule](../notes/decisions.md#freeze-addendum-20-december-2026)

### Secondary comparisons

Three registered secondary comparisons used the same temporal weeks. To assess how dispersion affected the ranking, we scored both predictions at each primary fit’s dispersion in turn, preserving the expected case counts or PCR positivity. To assess year-specific weather, we refitted and propagated the linear model on each location’s repeating 2013–2016 calendar-day mean weather, keeping the original scaling and averaging the adjacent dates for 29 February. Finally, we refitted the shared four-unit network with penalty 0.1 on actual weather, independently of the fit used in the tuning comparison. [Secondary fits](../data/pilots/m5-secondaries/README.md)
<!-- End of manuscript section -->

Run: 2026-12-25 07:00

## Publication record

Starting commit `9008fd0d43f65181d2d439c9942899925832f40b`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-25-m8-model-inference` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-25-m8-model-inference?expand=1).

- Added `reports/2026-12-25_torkel_codex.md`
