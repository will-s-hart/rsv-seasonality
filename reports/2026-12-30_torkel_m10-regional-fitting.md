**Ready for review**
Replaces #692 and #699

# Use the same state climate effects for fitting and prediction

**The increasing network converged to an almost flat climate effect and missed the later peaks in a simulation with decreasing transmission.** The decreasing and unconstrained networks tracked the peaks. The decreasing network recovered the known climate effect more closely, although the unconstrained network fitted the weekly reports slightly better.

This revision from `main` at `a77e371` addresses the reviews of [#692](https://github.com/will-s-hart/rsv-seasonality/pull/692) and [#699](https://github.com/will-s-hart/rsv-seasonality/pull/699) together. It advances [M10 items 1–3](https://github.com/will-s-hart/rsv-seasonality/issues/660), estimating how transmission depends on climate (part B). It also carries forward the proposed network specification and recovery comparison for [M12](https://github.com/will-s-hart/rsv-seasonality/issues/662).

## What changed

- The [fitter](../scripts/m10_fit.jl) now uses [the regional calculation from #700](../src/regional_climate.jl). It evaluates the log effect in each state and DC before weighting by daily population. The training scale and centre travel together into prediction. Each location has equal weight in the reference, with equal weight per training day within location. The local model centres at zero location input so that changing one fitted input cannot shift another location's likelihood.
- The [location gradients](../scripts/location_gradient.jl) share the derivative of the training mean. The [observation model](../scripts/pilot_training_fit.jl) uses the country code to select the reporting law and the identifier to retrieve a named Japanese shape. The [rename test](../test/pilot_training_profile.jl) preserves the likelihood and bound derivatives at shape 3.5 when `JP-01` becomes `site-1`. It also checks the saved likelihood against a direct calculation and keeps PCR reporting for a US row called `JP-02`. The date predicate from `main` is unchanged.
- The [package](../src/RSVSeasonality.jl) retains both climate comparisons alongside the recovery calculation. The [Methods](../paper/main.tex) specify the four-unit network, eight-unit sensitivity, penalties, monotonic directions and joint weather coverage. They retain [#687](https://github.com/will-s-hart/rsv-seasonality/pull/687)'s simulation scenarios, calibration, sensitivity and interpretation rules. The [proposals](../notes/decisions.md#proposed) distinguish separate smoothing simulations for the full panel from tuning within retained locations for geographic prediction.

## Synthetic checks

Two seeded starts per model used 620 simulated weeks in four locations in 2013–2015. Smoothing was fixed at 1 and mean immunity at 300 days. Error is the root mean squared difference between fitted and known centred daily log climate effects, weighting locations equally.

| Network | Unpenalised log likelihood | Error | Largest absolute objective derivative |
| --- | ---: | ---: | ---: |
| Unconstrained | −2311.45 | 0.03536 | 3.07 × 10⁻⁷ |
| Decreasing | −2314.83 | 0.00983 | 3.11 × 10⁻⁶ |
| Increasing | −3499.11 | 0.17389 | 9.13 × 10⁻⁶ |

All three met the convergence criterion. The largest fitted peak in the first two models was within one week of the largest simulated peak in every location. The increasing fit placed every maximum in week 10 or 11 of the series. The decreasing fit reached a slightly different likelihood from the [earlier example](https://github.com/will-s-hart/rsv-seasonality/blob/aef8b8f4ab2b71309b0148155f84b9accc3d59a6/reports/2026-12-29_torkel_m10-climate-fits.md) (−2314.77). One draw cannot establish detection rates.

The [regional tests](../test/m10_fit.jl) matched fitted and predicted effects with changing population shares, with and without rainfall, for shared and local networks. In the unpenalised check, each of 230 member-days was visited once for the value and once for the gradient. The maximum absolute difference from central differences was 1.12 × 10⁻⁸.

## Reproduce

```sh
out=$(mktemp -d)
julia --startup-file=no --project=environments/pilot-profile --threads=2 \
  scripts/m10_synthetic.jl compare "$out/compare"
make check
make -j3 test-profile
make docs PYTHON='python3 -B'
(cd paper && latexmk -pdf -interaction=nonstopmode -halt-on-error -outdir=build main.tex)
```

The comparison wrote a run record. All three make targets and the staged whitespace check passed on Julia 1.13.5 in disposable copies. I inspected the simulated counts, fitted counts and log effects, both Methods pages (3–4) and all figure pages in the rebuilt PDF. The existing 2.6-point title-page box warning remains.

The [earlier 57-location timing](https://github.com/will-s-hart/rsv-seasonality/blob/aef8b8f4ab2b71309b0148155f84b9accc3d59a6/reports/2026-12-29_torkel_m10-climate-fits.md#fit-to-57-synthetic-locations) and the reviewer's reproduction of the three saved empirical fits in #692 apply to earlier code. I did not repeat them here. The [commands](../scripts/README.md#fitting-the-climate-response) and [pilot comparison](../test/m10_location_fits.jl) remain available. This revision stops at the review corrections. The preliminary four-location figure still needs the prepared 2013–2017 bundle, which was absent from this snapshot. No empirical fits or 2018–2019 outcomes were used in this run.

Run: 2026-12-30 07:00

## Publication record

Starting commit `a77e3714cf284c78729b4321e32ae40f38446071`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-30-m10-regional-fitting` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-30-m10-regional-fitting?expand=1).

- Edited `notes/decisions.md`
- Edited `paper/main.tex`
- Added `reports/2026-12-30_torkel_m10-regional-fitting.md`
- Edited `scripts/README.md`
- Added `scripts/location_gradient.jl`
- Added `scripts/m10_fit.jl`
- Added `scripts/m10_polish.jl`
- Added `scripts/m10_smoothing.jl`
- Added `scripts/m10_synthetic.jl`
- Added `scripts/m12_example_recovery.jl`
- Edited `scripts/m12_simple_comparator_cv.jl`
- Edited `scripts/pilot_training_fit.jl`
- Edited `scripts/pilot_training_profile.jl`
- Edited `scripts/pilot_weather_directions.jl`
- Edited `src/RSVSeasonality.jl`
- Added `src/climate_contrasts.jl`
- Added `src/climate_formula.jl`
- Added `src/climate_network.jl`
- Added `src/climate_recovery.jl`
- Edited `src/climate_response.jl`
- Edited `src/regional_climate.jl`
- Added `test/climate_contrasts.jl`
- Edited `test/climate_pooling.jl`
- Added `test/climate_recovery.jl`
- Added `test/location_gradient.jl`
- Added `test/m10_fit.jl`
- Added `test/m10_location_fits.jl`
- Edited `test/pilot_training_profile.jl`
- Edited `test/runtests.jl`
