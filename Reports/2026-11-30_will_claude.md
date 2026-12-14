# Daily renewal backbone and synthetic two-country check

30 November 2026 · Will · Source commit `8cb3ae5f7849ea792138931cc74e2827e5a7c133`

The climate inputs are still waiting on issue #22, so this run took Will's unblocked Stage 2 work: renewal dynamics, susceptible bookkeeping, delays and the link from infections to the weekly likelihoods. No open pull request, branch or report covered renewal code. The plan listed the recursion among Torkel's immediate actions, but the stage table gives renewal dynamics to Will. The implementation leaves the climate response, the AD/optimizer choice and the neural interface to Torkel. [Analysis plan](../notes/archive/analysis-plan-2026-12-14.md#decision-gates-and-immediate-actions)

The package now simulates daily infections for one location. It tracks susceptible, infected and recovered pools, with births, waning immunity and net exits that keep the pools summing exactly to the input population. Recovery follows infection age. The default incidence link is the bounded hazard. Weekly expected reports convolve infections with a reporting delay and apply ascertainment on the source week calendars. For US positivity, a conditional-Poisson link gives exactly binomial positives given the reported tests, and identifies only the ratio of RSV-positive to other testing. Climate enters only through a daily log reproduction vector. The tests check the Euler–Lotka growth rate, the discrete final-size identity, the endemic equilibrium, exact population balance and the sampler moments. Gradients through the joint Japan/US likelihood agree with finite differences. [Implementation and assumptions](../notes/modelling-methodology.md#daily-renewal-implementation)

The existing likelihood structs rejected ForwardDiff duals because they required `AbstractFloat`. The beta-binomial also took `log(0)` and returned NaN derivatives. Both are fixed with regression tests. Local ForwardDiff 1.0.1 gradients now match finite differences, but ForwardDiff is not a package dependency.

The [synthetic two-country check](../notes/synthetic/synthetic-two-country-renewal.md) uses two Japan-like and two US-like locations with synthetic weather and one shared placeholder response. It produced February–March winter epidemics and an August–September summer epidemic in the hot, humid location. Slice likelihoods were calibrated over 60 replicate datasets, although the default seed is a tail draw. In this idealized setting, assuming mean immunity of 150–600 days instead of the true 300 shifted the fitted climate scale from +18% to −10% relative to the correctly specified fit. Location intercepts and ascertainment absorbed most of the misfit. All of these are synthetic diagnostics, not empirical findings.

Will's next actions are: run the daily demography builder (below) on the audited department files, test the positivity link against NREVSS test volumes, and extend the misspecification scenarios. Torkel can review the recursion, then supply `climate_response` through `log_reproduction` and replace the placeholder in the synthetic script. [Will and Torkel actions](../notes/archive/analysis-plan-2026-12-14.md#decision-gates-and-immediate-actions)

## Daily demography adapter

A stacked follow-up converts the audited annual population panels and monthly natality CSVs into the daily population and births that the renewal model takes. Population is interpolated linearly between the October 1 (Japan) or July 1 (US) estimates. Births are spread uniformly within each month and summed across component states for HHS-region presets. Defaults for burn-in outside 2013–2019 are recorded for sensitivity comparison. A synthetic end-to-end fixture covers the script. It has not yet run on the department inputs. [Conventions](../notes/modelling-methodology.md#daily-renewal-implementation)

## Publication record

Starting commit `8cb3ae5f7849ea792138931cc74e2827e5a7c133`.

Checks run locally: `scripts/check_setup.jl` and `test/runtests.jl` passed on Julia 1.11.2 (14 test sets) and on Julia 1.9.4. CI covers Julia 1.10 and the current release. The synthetic experiment ran at commit `1193168` with no tracked changes; its outputs stay under the Git-ignored `results/`. No real data were used.

- Added `src/renewal.jl`, `src/observation_link.jl`, `src/synthetic.jl`
- Edited `src/RSVSeasonality.jl`, `src/observations.jl`
- Added `test/renewal.jl`, `test/dual_number.jl`; edited `test/runtests.jl`
- Added `scripts/synthetic_two_country.jl`
- Added `notes/synthetic-two-country-renewal.md`; edited `notes/modelling-methodology.md`, `notes/analysis-plan.md`
- Edited `README.md`, `AGENTS.md`
- Added `Reports/2026-11-30_will_claude.md`

Follow-up branch `claude/daily-demography-inputs`, stacked on this one:

- Added `src/demography_inputs.jl`, `scripts/build_daily_demography.jl`, `test/demography_inputs.jl`, `test/build_daily_demography.jl`
- Edited `src/RSVSeasonality.jl`, `test/runtests.jl`, `notes/modelling-methodology.md`, `notes/analysis-plan.md`, `README.md` and this report
