**Ready for review**

# Can a reporting delay look like a weather lag?

**Yes. In a synthetic northern Japan example, using weather from a week earlier gained 23.22 log units even though the weather response was immediate. Putting that week into reporting, where it belonged, gained 23.30.** Even with neither extra delay, the lagged linear model beat the baseline in northern Japan on all three draws.

[M4 #108](https://github.com/will-s-hart/rsv-seasonality/issues/108) · Lag and observation assumptions in the [freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411) · Base `main` at `f19291811ea8e969a2d0982239483c7aa280f430`. This sensitivity stops at 2017 and changes no fit pins or eligibility.

## What a gain over zero lag measures

The [two-day sensitivity](2026-12-19_will_temporal_reporting_delay.md) shifted reporting time at zero weather lag. I simulated a shared nonlinear response and refitted the shared linear model three ways. **Weather** uses temperature and specific humidity from seven days earlier. **Report** shifts the infection-to-report distribution seven days later. **Baseline** uses current weather and the original reporting distribution. Native weeks and exposures stay fixed.

The first table gives median gains over baseline in summed log predictive mass on 52 complete 2017 weeks per location, in **weather / report** order. Each row uses the same qualifying draws for all three fits.

| Extra delay used to generate observations | Draws | Northern Japan | Southern Japan | North-eastern US | Midwestern US |
| --- | ---: | ---: | ---: | ---: | ---: |
| None | 3/3 | +12.63 / +12.63 | +2.45 / +2.45 | −0.46 / −0.46 | −2.01 / −2.01 |
| Weather | 3/3 | +22.28 / +22.28 | +1.60 / +1.60 | +1.91 / +2.26 | −1.00 / −1.10 |
| Reporting | 2/3 | +17.10 / +17.17 | −0.36 / −0.35 | +2.80 / +2.71 | +1.31 / +1.30 |

The reporting shift beat the weather lag in eight of 12 comparisons when weather was delayed and five of eight when reporting was delayed. Both shifts agreed on whether they beat baseline in all 32 eligible comparisons. Their largest absolute difference was 0.346 log units, in the north-eastern US on weather draw 2. Locations share fitted slopes. Three synthetic histories cannot establish how often the pilot will identify a delay.

**Supplying the true nonlinear features did not resolve the timing.** On the first reporting-delay draw I fixed the four hidden units to their generating values and refitted the output weights. The correct reporting shift led the weather lag in training at all four locations. In 2017 the weather lag led by 0.041, 0.042, 0.055 and 0.096 log units in table order.

**When I fitted all network weights**, the weather lag again beat the correct reporting delay at all four locations on this draw. The two shifted fits recovered the curve about equally well. Their root mean square errors in daily log reproduction differed by less than 0.0002 at every location after centring fitted and true curves separately on 1,461 local training-weather dates.

| Shared network, reporting draw 1 | Northern Japan | Southern Japan | North-eastern US | Midwestern US |
| --- | ---: | ---: | ---: | ---: |
| Weather minus baseline | +6.577 | −4.994 | +3.338 | +0.939 |
| Report minus baseline | +6.453 | −5.177 | +3.305 | +0.882 |
| Weather minus report | +0.124 | +0.183 | +0.032 | +0.057 |

**Why the opening matters.** With constant population and births, starting the weather-lagged model a week later with the same state and prehistory aligns its weather inputs with those of the report-delayed model. Every renewal step then matches, giving identical expected reports on the original weeks. A [control](../test/pilot_lag_timing.jl) reproduced this equality on all 1,038 synthetic location-weeks. In the main fits both models open on the same native date, giving the weather-lagged model seven extra days before the shared weather sequence begins. Varying demography could also break the equivalence.

**Implication for Will and Torkel.** Keep the approved zero lag. Treat the seven-day comparison as a sensitivity to timing. A gain over baseline alone cannot locate a delay, especially when a linear fit approximates a curved response. Independent evidence on time from infection to diagnosis or sampling would help separate the explanations.

<details>
<summary>Design, checks and reproduction</summary>

The [Julia experiment](../scripts/pilot_lag_timing.jl) uses [constructed weather, population and births](../scripts/synthetic_two_country.jl), [synthetic exposures](../scripts/synthetic_linear_promotion.jl) and a shared four-unit tanh response. For draws 1–3, add the draw number to 2026122000 for weather and to 2026122200, 2026122300 or 2026122400 for counts in table order. Each draw shares weather across scenarios. The fitted timings share counts within each comparison. Japan uses NB2 with a site offset and generating shape 15. The US uses beta-binomial positives given tests with generating concentration 350.

All fits standardise on the four 2013–2016 weather histories and use 830 complete training weeks. Daily states propagate through crossings. Local intercepts, opening states and reporting scales are free, with one fitted dispersion per country. Each fit uses eight starts, seed 20261209 and up to 1,000 L-BFGS iterations before [refinement](../scripts/pilot_training_profile.jl).

**26 of 27 linear fits passed** the maximum absolute gradient limit of `1e-4`. The largest passing value was `8.75e-5`. The baseline fit on reporting draw 3 reached `1.69e-4`, excluding that triplet throughout. Before refinement, the gap between best and third-best objectives ranged from `2.73e-12` to 0.0044 log units. Selected objectives replayed within `1e-6` and population balance checks passed.

For the three fits with fixed hidden units the largest gradient was `5.26e-5` and the widest best-three spread was `7.47e-8`. For the fully trained shared network, gradients were `2.68e-6`, `4.66e-7` and `2.34e-7` for baseline, weather and reporting respectively. The corresponding spreads were 0.4861, 0.0917 and 0.5513. I ran each timing separately after the combined command timed out. Both neural sensitivities used L2 0.1 on free network weights. The gradient checks establish local convergence only. I checked that the country-mixed and separate networks reproduce the shared predictions with identical weights and zero deviations. I did not refit those two variants.

`make check` and `make test-profile` passed on Julia 1.13.5 with the manifest resolved for Julia 1.12.6. The 53 timing checks cover the shifted kernels, aligned openings, fixed hidden units and local-network gradients against finite differences. `make docs` and the whitespace check passed.

Use the [fitting environment](../environments/pilot-profile/README.md) from the branch root. Outside Git, export `RSV_SOURCE_COMMIT` as the base commit above. Use a fresh output directory and run the comparisons separately if time is limited.

```sh
out=results/pilot_lag_timing/dec20
for d in 1 2 3; do
  for t in baseline weather report; do
    julia --startup-file=no --threads=4 --project=environments/pilot-profile \
      scripts/pilot_lag_timing.jl "$out/$t-$d-linear" linear "$t" "$d" || exit 1
  done
done
julia --startup-file=no --threads=4 --project=environments/pilot-profile \
  scripts/pilot_lag_timing.jl "$out/report-1-fixed_hidden" fixed_hidden report 1
julia --startup-file=no --project=environments/pilot-profile - "$out"/* <<'JULIA'
include("scripts/synthetic_lag_summary.jl")
timing_summary(ARGS)
pairs = [r for dir in ARGS for r in timing_comparison(dir).comparisons
         if r.qualified && r.model == "linear"]
@show count(r -> sign(r.weather_gain) == sign(r.report_gain), pairs)
@show argmax(r -> abs(r.difference), pairs)
@show filter(r -> r.teacher == "report" && r.draw == 1, pairs)
JULIA
# Full network, one timing at a time on reporting draw 1
for timing in baseline weather report; do
julia --startup-file=no --threads=4 --project=environments/pilot-profile - "$timing" <<'JULIA'
include("scripts/pilot_lag_timing.jl")
BLAS.set_num_threads(1)
fit = timing_fit(timing_fixture("report", 1), IDS, "shared_neural", only(ARGS))
foreach(println, fit.rows)
@show fit.diagnostics["best_three_spread"]
JULIA
done
```

**Missing inputs and next action.** To run this M4 sensitivity on the pilot, Torkel needs the [pinned regional file](../data/analysis-inputs.toml) with daily °C and g/kg from seven days before the native December 2012 openings through 2017, flat daily demography and separate baseline training and tuning exports with weekly counts and site or PCR test denominators for Hokkaido, Okinawa and HHS Regions 1 and 5. These inputs were unavailable together, so the empirical path remains untested. Use `scripts/pilot_lag_timing.jl "$pilot" linear "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER"` with the same Julia options and a fresh directory.

</details>

Run: 2026-12-20 07:00

## Publication record

Starting commit `f19291811ea8e969a2d0982239483c7aa280f430`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-20-m4-weather-lag-reporting-delay` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-20-m4-weather-lag-reporting-delay?expand=1).

- Edited `notes/results.md`
- Added `reports/2026-12-20_torkel_codex.md`
- Edited `scripts/README.md`
- Added `scripts/pilot_lag_timing.jl`
- Added `scripts/synthetic_lag_summary.jl`
- Edited `scripts/synthetic_linear_promotion.jl`
- Added `test/pilot_lag_timing.jl`
- Edited `test/pilot_recovery_null_refit.jl`
