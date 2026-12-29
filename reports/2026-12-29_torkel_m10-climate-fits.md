**Ready for review**

# Fit a shared climate response to 57 simulated locations

**The shared network converged on 14,820 simulated weeks in 17 minutes 49 seconds.** In a separate four-location example the free network fitted the reports slightly better, while the decreasing network recovered the known climate effect more closely. These examples check the fitting code. They cannot establish how often the models detect a particular shape.

This continues `torkel/2026-12-29-m10-location-gradients` from `ef3b2ba` against `main`. It advances [M10 items 2 and 3](https://github.com/will-s-hart/rsv-seasonality/issues/660), for estimating how transmission depends on climate (B), comparing formulas (D) and allowing for rainfall and changes in the baseline (E).

## Four synthetic locations

Two starts per network used the same 620 simulated weeks in 2013–2015. All four synthetic locations had decreasing transmission with increasing temperature and specific humidity. The mean immunity duration was fixed at 300 days. The table shows the unpenalised log likelihood and the root mean squared error in the centred daily log climate effect, weighting each location equally.

| Network | Log likelihood | Error | Largest absolute objective derivative |
| --- | ---: | ---: | ---: |
| Free | −2311.45 | 0.0354 | 5.90 × 10⁻⁶ |
| Decreasing | −2314.77 | 0.0102 | 1.12 × 10⁻⁵ |
| Increasing | −3499.11 | 0.1739 | 5.86 × 10⁻⁶ |

The free and decreasing networks tracked all three seasonal peaks. The increasing network estimated an almost flat effect and substantially underestimated later peaks. Of the two monotonic fits the decreasing direction had the higher penalised likelihood. The free network gained 3.32 unpenalised log units over it, or 0.0054 per week. That gain alone cannot establish a non-monotonic effect.

## Fit to 57 synthetic locations

A first fit to 14,820 simulated weeks from 2013–2017 missed the convergence criterion after 1,195 seconds. Its maximum absolute derivative was 0.0101. The [final optimiser step](../scripts/m10_polish.jl) estimates curvature by central differences of the location gradients. It perturbs a local coordinate in all locations together and takes the shared cross derivatives from the shared columns. A step must reduce the maximum absolute derivative and preserve the penalised likelihood to numerical precision.

With that step, the shared four-unit network reached a maximum absolute derivative of **3.71 × 10⁻⁵**, below 10⁻⁴. Its unpenalised log likelihood was −58,136.73 and its log effect error was 0.00687. Weekly fitted and simulated counts tracked each other closely (correlations 0.971–0.997). The highest fitted and simulated peaks often fell in different years.

The 1,069 seconds cover one seeded start, including compilation during the call, optimisation and diagnostics, on Julia 1.13.5 with four threads. Simulation and writing output are excluded. Each of 47 synthetic prefectures had one weather series and each of ten synthetic regions had two. The time does not cover the full US state membership, multiple starts, choosing smoothing, cross-validation or uncertainty.

## Fitting choices

The [fitter](../scripts/m10_fit.jl) applies the response separately to each state or district, then averages log effects by daily population. It gives each retained location equal weight and each reference day equal weight within location. It propagates opening days and excludes them from the training mean. Missing member inputs stop the calculation. A test with changing shares and 230 member-days found a maximum absolute difference of 1.12 × 10⁻⁸ between the likelihood gradient and central differences. The unpenalised calculation visited each member-day once for the value and once for the gradient.

I propose four hidden units with two kinds of activation and a repeat at eight units. The [proposal](../notes/decisions.md#proposed) sets out both comparisons. It specifies a common penalty on steep responses, an optional penalised input per location, and a rule for choosing smoothing within retained locations. The table fixes smoothing at 1. Other options include unrestricted rainfall, linear and quadratic formulas with or without an interaction, a minimum at mean weather, and one baseline change per Japanese prefecture. [Usage and examples](../scripts/README.md#fitting-the-climate-response).

## Climate contrasts and recovery

For [M12 items 1 and 4](https://github.com/will-s-hart/rsv-seasonality/issues/662), the [draft Methods](../paper/main.tex) now give the network size, penalties and proposed [joint weather coverage rule](../src/climate_contrasts.jl). In a constructed example the calculation recovered a 20% rise at each extreme. With the same marginal extremes but too few days of joint exposure, it left detection unresolved. The three points compare cold and dry, intermediate, and hot and humid conditions. They cannot locate a unique minimum on the surface.

On the same four-location draw, [the recovery example](../scripts/m12_example_recovery.jl) compared the known and estimated centred log effects over all training days. It counted outbreaks in expected cases per sentinel and expected PCR positivity. Only 2014 had the 16 weeks of context needed on each side. The other years have missing counts. All five models reproduced one outbreak in each of the four eligible location-years.

| Model | Daily log effect error | Mean absolute error in outbreaks per year |
| --- | ---: | ---: |
| Free network | 0.03536 | 0 |
| Linear | 0.00473 | 0 |
| Linear with interaction | 0.00642 | 0 |
| Quadratic | 0.00676 | 0 |
| Quadratic with interaction | 0.00678 | 0 |

The generating log effect was linear. The linear formula recovered it most closely despite having the lowest training likelihood of these five models. Its first optimisation stopped with maximum absolute derivative 1.68 × 10⁻⁴. Applying the same final step used for the larger panel reduced that to 3.70 × 10⁻¹⁰. All five fits met the original criterion. This draw does not test recovery of a second outbreak.

## Reproduce

```sh
out=$(mktemp -d)
julia --startup-file=no --project=. test/climate_contrasts.jl
julia --startup-file=no --project=. test/climate_recovery.jl
julia --startup-file=no --project=environments/pilot-profile --threads=4 test/m10_fit.jl
julia --startup-file=no --project=environments/pilot-profile --threads=2 scripts/m10_synthetic.jl compare "$out/compare"
julia --startup-file=no --project=environments/pilot-profile --threads=4 scripts/m10_synthetic.jl scale "$out/scale"
julia --startup-file=no --project=environments/pilot-profile --threads=2 scripts/m12_example_recovery.jl "$out/example"
```

The original run on Julia 1.13.5 produced the synthetic results above and passed `make check`, `make -j3 test-profile` and `make docs PYTHON='python3 -B'` in a disposable Git copy. For the handoff, the [training profile suite](../test/pilot_training_profile.jl) now includes the M10 tests in a separate Julia module. This keeps the four-thread check in the existing test target without changing the build rules. The model code and fit settings are unchanged.

On the retry, `make docs PYTHON='python3 -B'` passed. The M10 tests passed inside `make test-profile-pilot_training_profile` and reproduced the gradient difference above. The first disposable copy had no Git commit, so existing run-record tests in `make check` and the training profile suite failed when they requested the current revision. I repeated the training profile target with a local commit. Its final status was still pending at handoff. The full package suite and timed fit were not repeated.

Tests cover the local and monotonic derivatives, rainfall, the dates of Japan's change, the training reference in the smoothing comparison and missing joint weather or outbreak coverage. The location-specific and rainfall variants have numerical tests only. The example fits use fixed smoothing and immunity duration. Fitting the eight-unit sensitivity and selecting smoothing across all geographic folds remain for the main analysis.

The original [paper build](../paper/README.md#build-the-pdf) succeeded. The Methods occupy pages 3 and 4. The original run checked both pages and all the figure pages. The title page has a 2.6-point box warning. The [Methods integration branch](https://github.com/will-s-hart/rsv-seasonality/pull/687) is also editing this section. Please reconcile the proposed support rule with [the simulation weather work](https://github.com/will-s-hart/rsv-seasonality/pull/691) before approval 2.

## Inputs still needed

The [earlier comparison](2026-12-29_torkel_m10-location-gradients.md) still needs the original 2013–2016 export to reproduce the empirical pilot fits. For the preliminary figure (M10 item 4), the [prepared bundle](../data/m9/README.md) is needed for Hokkaido, Okinawa and HHS Regions 1 and 5 in 2013–2017. It supplies weekly cases and sentinel counts or PCR positives and tests, daily population and births, and daily temperature, specific humidity and state population shares. Neither delivery was present. The model description still awaits approval 2. The full simulation study and the main fits wait for that approval. No new empirical fit or figure was produced and no 2018–2019 outcomes were used.

Run: 2026-12-29 12:28

## Publication record

Starting commit `ef3b2ba837d00144c348f853d08569a6091fd9c8`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-29-m10-location-gradients` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-29-m10-location-gradients?expand=1).

- Edited `notes/decisions.md`
- Edited `paper/main.tex`
- Added `reports/2026-12-29_torkel_m10-climate-fits.md`
- Edited `scripts/README.md`
- Edited `scripts/location_gradient.jl`
- Added `scripts/m10_fit.jl`
- Added `scripts/m10_polish.jl`
- Added `scripts/m10_smoothing.jl`
- Added `scripts/m10_synthetic.jl`
- Added `scripts/m12_example_recovery.jl`
- Edited `scripts/pilot_training_fit.jl`
- Edited `scripts/pilot_training_profile.jl`
- Edited `src/RSVSeasonality.jl`
- Added `src/climate_contrasts.jl`
- Added `src/climate_formula.jl`
- Added `src/climate_network.jl`
- Added `src/climate_recovery.jl`
- Added `src/member_climate.jl`
- Added `test/climate_contrasts.jl`
- Added `test/climate_recovery.jl`
- Added `test/m10_fit.jl`
- Edited `test/pilot_training_profile.jl`
- Edited `test/runtests.jl`
