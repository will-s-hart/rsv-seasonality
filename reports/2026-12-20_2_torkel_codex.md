**Ready for review**

# How Japan’s reporting delay changes the fitted Japan–US weather contrast

**Ignoring a week of extra reporting delay in Japan raised the country-mixed network’s training advantage over the shared network from 2.05 to 4.79 penalised log units.** The change in weight penalties accounted for 91% of that increase. The true weather response was identical in all four synthetic locations.

[M4 #108](https://github.com/will-s-hart/rsv-seasonality/issues/108) · Model, lag and observation choices in the [freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411). This extends the [all-location timing comparison](2026-12-20_torkel_codex.md) on `torkel/2026-12-20-m4-weather-lag-reporting-delay` from `12e4af5af18c6474847cc834b01e8fc46e4cb29d`, based on `main` at `f192918`. The analysis ends at 2017 and changes no pins or eligibility.

## What changed when only Japan’s timing was wrong?

The [experiment](../scripts/synthetic_country_timing.jl) held counts and exposure fixed across fits. **Baseline** overlooked the extra week. **Report** put it into Japanese reporting, as simulated. **Weather** used seven-day-old Japanese weather instead. Within each draw the US inputs stayed fixed.

Before subtracting penalties, the mixed model gained 3.10 training log units over shared at baseline and 2.86 with correct reporting. The mixed model’s smaller penalty added 1.68 at baseline. With correct reporting, its larger penalty cost 0.81. I evaluated both measures at the same fitted weights.

The table shows the root mean square (RMS) Japan–US difference in the fitted contribution to daily log reproduction. The true difference was zero. I evaluated each fitted curve on the same 4,779 training weather points. I subtracted the US mean curve from Japan’s and centred the difference over these points.

| Neural response, draw 1 | Baseline | Report | Weather |
| --- | ---: | ---: | ---: |
| Shared by construction | 0 | 0 | 0 |
| Country-mixed | 0.05960 | 0.05981 | 0.05981 |
| Separate by location | 0.12572 | 0.10488 | 0.10488 |

**The mixed model estimated a similar-sized difference with a different shape.** The mixed model’s baseline and report contrasts correlated at 0.554. Their RMS difference was 0.05638, almost as large as either contrast. Weather and report differed by just 0.0000028. At matching radii of 0.05 and 0.20 the baseline–report correlations were 0.597 and 0.549. For the separate networks the baseline–report correlation was 0.988.

**The shared fit carried timing error across countries.** Correcting Japanese reporting cut the shared curve’s error from 0.0448 to 0.0153 in the north-eastern US and from 0.0484 to 0.0164 in the Midwest. Yet the 2017 scores fell by 0.17 and 0.70 log units there. Errors are root mean square differences between fitted and generating curves, each centred on the location’s own 1,461 training-weather days.

## Would tuning have exposed the error?

Each cell gives the country-mixed gain over shared in summed weekly log predictive mass, **one simulated 2017 / expectation over fresh counts**. The expectation holds weather, exposures and the training fits fixed. Positive values favour mixed.

| Draw 1 | Northern Japan | Southern Japan | North-eastern US | Midwestern US |
| --- | ---: | ---: | ---: | ---: |
| Baseline | −2.25 / +0.39 | +1.02 / +1.33 | +0.05 / −0.07 | +0.13 / −0.75 |
| Report | −0.19 / −0.07 | −0.02 / +0.0003 | −0.12 / −0.15 | +0.87 / −1.06 |
| Weather | −0.20 / −0.03 | +0.01 / +0.01 | −0.09 / −0.15 | +0.87 / −1.07 |

In the Midwest, mixed won all three comparisons on the observed synthetic weeks and lost all three in expectation. With correct reporting the separate networks lost to shared at all four locations on the simulated weeks. In expectation they won only in southern Japan (+0.27).

**A second draw remains diagnostic.** I repeated the two mixed fits on fresh weather and counts. The corrected fit missed the gradient threshold, so I excluded the pair. One extra Newton step reduced the gradient from `8.85e-4` to `1.55e-7` and changed every tuning total by less than `2.5e-6`. After that step the two contrasts differed by 0.05118 RMS on 5,128 points (correlation 0.751).

**Implication for Will and Torkel.** Keep the approved zero lag and secondary status of country deviations. A gain from relaxing pooling can reflect a reporting assumption. Even with the correct timing, flexible networks can estimate differences where none exist. These examples give no empirical ranking or frequency of false contrasts.

**Next action.** To complement [Will’s panel comparison](https://github.com/will-s-hart/rsv-seasonality/pull/529), Torkel can compare the Japan-only shifts in the shared and mixed networks. That needs the [pinned weather](../data/analysis-inputs.toml), flat daily demography and isolated baseline training and tuning exports. Use Hokkaido, Okinawa and HHS Regions 1 and 5, daily °C and g/kg from seven days before the native December 2012 openings through 2017, and complete 2013–2017 weekly counts with site or PCR test denominators. These inputs were unavailable together. The expected losses require synthetic truth. Distinguishing the explanations would also need independent information on time to diagnosis or sampling.

<details>
<summary>Design, checks and reproduction</summary>

[Constructed weather and demography](../scripts/synthetic_two_country.jl), [synthetic exposures](../scripts/synthetic_linear_promotion.jl) and a four-unit tanh response generated the panel. Add the draw number to 2026122000 for weather and 2026122500 for counts. The 830 complete training weeks in 2013–2016 supplied 414 Japanese NB2 counts with site offsets and 416 US beta-binomial PCR counts given tests. The generating shape was 15 and concentration 350. Each fit estimated one dispersion per represented country, local intercepts, opening states and reporting scales. The daily state advanced through crossings. Each location supplied 52 complete 2017 weeks.

All networks used four units, a common training-weather reference and L2 0.1. Mixed fitted opposite readout deviations with penalty 0.4 on their common deviation vector. The separate fits used disjoint networks in country pairs to preserve common dispersion. The US pair needed only one fit. For the contrast, each pooled training point needed a neighbour within 0.10 Euclidean distance in standardised temperature and specific humidity in every location. The four contributions were 1,231, 1,195, 1,194 and 1,159 points.

Expected loss is the weekly generating log mass minus the fitted log mass averaged under the generating distribution, summed within location. I used every possible PCR count and Japanese counts from zero through the ceiling of 120 plus 12 times the true mean, checking total probability and mean. Subtract mixed loss from shared loss for the expected gains. Subtract each mixed training objective from its shared counterpart for the penalised gain.

All ten fits on draw 1 passed the maximum absolute gradient limit of `1e-4` (largest `4.49e-5`). The gap between the best and third-best objectives before refinement ranged from 0.000058 to 0.8854. On draw 2 the baseline gradient was `1.15e-7` and the two spreads were 0.525 and 0.561. Each fit used eight starts, seed 20261209 and up to 1,000 L-BFGS iterations before [refinement](../scripts/pilot_training_profile.jl). Convergence is local. All selected training objectives and tuning scores replayed within `1e-6`, and population balance passed.

Julia 1.13.5 with the Julia 1.12.6 manifest passed `make check` and `make test-profile` in a disposable Git copy. The [100 timing checks](../test/pilot_lag_timing.jl) include 47 new tests covering the country shift, overlap, expected scores and recovery at the generating parameters. `make docs` and the whitespace checks passed.

Use the [pinned environment](../environments/pilot-profile/README.md) and a fresh output directory. Outside Git, set `RSV_SOURCE_COMMIT` to the starting commit above. The US local fit is reused. The calls with only a draw number summarise completed fits.

```sh
set -e
out=results/synthetic_country_timing/dec20
country_timing() {
  julia --startup-file=no --threads=4 --project=environments/pilot-profile \
    scripts/synthetic_country_timing.jl "$out" "$@"
}
for timing in baseline japan_report japan_weather; do
  country_timing 1 shared_neural "$timing" all
  country_timing 1 country_mixed_neural "$timing" all
  country_timing 1 local_neural "$timing" jp
done
country_timing 1 local_neural baseline us
country_timing 1
country_timing 2 country_mixed_neural baseline all
country_timing 2 country_mixed_neural japan_report all
julia --startup-file=no --project=environments/pilot-profile - "$out" <<'JULIA'
include("scripts/synthetic_country_timing.jl")
for radius in (0.05, 0.20)
    country_summary(only(ARGS), 1; radius, models=("country_mixed_neural",))
end
for timing in COUNTRY_TIMINGS
    gains = map(COUNTRY_MODELS[1:2]) do model
        dir = country_directory(only(ARGS), 1, model, timing, "all")
        obj = only(TOML.parsefile(joinpath(dir, "run.toml"))["fit_diagnostics"])["objective"]
        ll = sum(parse(Float64, split(r, ',')[5]) for r in readlines(joinpath(dir, "scores.csv"))[2:end])
        [-obj, ll, -obj-ll]
    end
    println(timing, " penalised, likelihood, penalty contribution ", gains[2] - gains[1])
end
country_summary(only(ARGS), 2; timings=("baseline", "japan_report"), models=("country_mixed_neural",))
JULIA
```

</details>

<details>
<summary>Reproduce the diagnostic Newton step on draw 2</summary>

The training objective rose by `3.64e-12`. The step changed the centred contrast by at most `2.54e-7` at any matched point. It leaves the saved fit and its original flag intact.

```sh
julia --startup-file=no --project=environments/pilot-profile - "$out" <<'JULIA'
include("scripts/synthetic_country_timing.jl")
BLAS.set_num_threads(1)
model, timing = "country_mixed_neural", "japan_report"
data = timing_fixture(timing, 2)
loadfit(t) = TOML.parsefile(joinpath(country_directory(only(ARGS), 2, model, t, "all"), "run.toml"))
record = loadfit(timing)
diag = only(record["fit_diagnostics"])
z = diag["optimum"]
train = timing_model(timing_panel(recovery_training_row.(data.panel), data.weather, data.ref, timing),
                     model, data.ref.standardised)
decode(x) = (; weights=x[1:20], locals=[decode_local(x[4i+17:4i+20]) for i in 1:4],
              shape=exp(bounded(x[37], log.(JAPAN_SHAPE_BOUNDS)...)),
              concentration=exp(bounded(x[38], log.(KAPPA_BOUNDS)...)))
loss(x) = training_objective(train, decode(x), true; l2_penalty=0.1, deviation_l2_penalty=0.4)
@assert abs(loss(z) - diag["objective"]) < 1e-6
g = ForwardDiff.gradient(loss, z)
H = ForwardDiff.hessian(loss, z)
z1 = z - H \ g
@show maximum(abs, g) minimum(eigvals(Symmetric(H))) loss(z1)-loss(z) maximum(abs, ForwardDiff.gradient(loss,z1))
blocks = [r.standardised_weather[:, findall(in(Geo.REFERENCE), r.days)] for r in data.panel]
points = common_weather(blocks, 0.1).points
analyse(t, r) = country_replay(data, model, t, IDS, r, points)
contrast(rows) = country_contrast(Dict(r.id => r.curve for r in rows))
before = analyse(timing, record)
base = analyse("baseline", loadfit("baseline"))
diag["optimum"] = z1
after = analyse(timing, record)
@show maximum(abs, getproperty.(before,:score) - getproperty.(after,:score))
@show maximum(abs, contrast(before)-contrast(after))
@show sqrt(mean(abs2, contrast(base)-contrast(after))) cor(contrast(base),contrast(after))
JULIA
```

</details>

Run: 2026-12-20 12:00

## Publication record

Starting commit `12e4af5af18c6474847cc834b01e8fc46e4cb29d`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-20-m4-weather-lag-reporting-delay` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-20-m4-weather-lag-reporting-delay?expand=1).

- Edited `notes/results.md`
- Added `reports/2026-12-20_2_torkel_codex.md`
- Edited `scripts/README.md`
- Edited `scripts/pilot_lag_timing.jl`
- Added `scripts/synthetic_country_timing.jl`
- Edited `test/pilot_lag_timing.jl`
