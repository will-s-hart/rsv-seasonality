**Ready for review**
Replaces #714

# Reject overflowing trials when fitting regional climate effects

**The simulated peaks were unusually high.** The sample reached 211 cases per sentinel and 73% PCR positivity. Even the unconstrained fit reached 152 cases per sentinel and 72% positivity. I use this example only to check numerical recovery.

**Both reported trials now return a finite penalty and its gradient.** The previous fitter stopped on day 116 for the intermediate-minimum formula and day 1 for the eight-unit decreasing network. I reproduced both failures in the objective and the gradient before making the change.

This revision of [#714](https://github.com/will-s-hart/rsv-seasonality/pull/714) brings the branch through `579c012` onto `main` at `80a6f78`. It advances [M10 items 1–3](https://github.com/will-s-hart/rsv-seasonality/issues/660), estimating how transmission depends on climate (part B). It retains the [location gradients](../scripts/location_gradient.jl), country-specific reporting laws, [regional fitting and prediction](../scripts/m10_fit.jl), restart procedure, preliminary plotting code and the [network proposal](../notes/decisions.md#proposed).

## Overflow regression on simulated weather

The [regression test](../test/m10_fit.jl) uses four synthetic locations through 30 April 2013. Both trials pass the raw coefficient limit of 10. Squaring coefficients and then centring the response can still make the exponent too large.

| Trial | Raw climate coordinates | Largest daily log effect | Largest absolute penalty derivative |
| --- | ---: | ---: | ---: |
| Minimum at intermediate conditions | 9 | 983.58 | 18 |
| Eight decreasing units | 9.99 | 715.63 | 19.98 |

The fitter checks each prepared daily log reproduction number including the baseline and any step. It reserves half the exponent range for products and derivatives. If a location fails, the whole trial takes the same penalty as out-of-range coefficients. The test compares the gradient with direct differentiation and a central difference, then reuses the same workspace at a valid point. No daily effect is clipped.

## Synthetic comparison

**The increasing network missed the later peaks.** In all four locations its largest fitted weekly count was in week 10 or 11, whereas the largest simulated counts occurred in weeks 59, 111, 110 and 112. Its climate effect was almost flat. The unconstrained and decreasing fits placed each maximum within one week of the simulated maximum.

| Network | Unpenalised log likelihood | Daily log effect error | Largest absolute objective derivative |
| --- | ---: | ---: | ---: |
| Unconstrained | −2311.45 | 0.03536 | 3.07 × 10⁻⁷ |
| Decreasing | −2314.83 | 0.00983 | 3.11 × 10⁻⁶ |
| Increasing | −3499.11 | 0.17389 | 9.13 × 10⁻⁶ |

All three selected fits met the gradient criterion after refinement. I used two seeded starts each, smoothing 1 and mean immunity fixed at 300 days. Before refinement the two penalised objectives differed by 190.42 for the unconstrained network, 2.18 for the decreasing network and 60.33 for the increasing network. Two starts cannot establish a global optimum.

The [620 weekly observations and fitted means](../data/pilots/m10-monotonic/weekly.csv) and [4,386 daily log effects per fit](../data/pilots/m10-monotonic/daily.csv) come from one simulation with decreasing transmission as temperature and humidity rise. Error is the root mean squared difference from the generating log effect over 2013–2015, weighting locations equally. The unconstrained fit gained 3.38 log units over the decreasing fit but recovered the effect less accurately. This example checks numerical recovery. Detection rates require the separate simulation study.

## Methods and prediction

The [Methods](../paper/main.tex) retain [#709](https://github.com/will-s-hart/rsv-seasonality/pull/709)'s separate smoothing, calibration and evaluation datasets, descriptive sampled outbreak counts and the Figure 3 comparison of two outbreaks becoming one with uncertainty. They specify unpenalised likelihoods on common weeks, recurring weather at both endpoints of each humidity contrast and the proposed network sizes and penalties.

The Methods fix daily importation pressure in fitting and prediction at two per million residents on the opening day. [#715](https://github.com/will-s-hart/rsv-seasonality/pull/715) supplies the geographic prediction change separately. The predictor on this base still uses daily population until that change lands. I tested the combined code with `2dea71a` in a disposable copy. All 160 geographic checks passed, including both weekly comparisons with changing population. To reproduce these checks with #715 present, run `julia --startup-file=no --project=. -e 'using RSVSeasonality, Test; include("test/geographic_validation.jl")'`.

## Reproduce

```sh
out=$(mktemp -d)
julia --startup-file=no --project=environments/pilot-profile --threads=4 test/m10_fit.jl
julia --startup-file=no --project=environments/pilot-profile --threads=2 \
  scripts/m10_synthetic.jl compare "$out/compare"
checksums="$PWD/data/pilots/m10-monotonic/SHA256SUMS"
(cd "$out/compare" && sha256sum -c "$checksums")
make check
make -j3 test-profile
make docs PYTHON='python3 -B'
(cd paper && latexmk -pdf -interaction=nonstopmode -halt-on-error -outdir=build main.tex)
```

The package and fitting suites passed on Julia 1.13.5. The documentation, checksum and Git whitespace checks passed too. The focused test also passed all 42 checks on the new CSV export. The regional gradient differed from central differences by at most 1.12 × 10⁻⁸ in the changing-share example. The comparison wrote a run record with matching series digests. I inspected the weekly trajectories and estimated climate effects for all four sites. I inspected both Methods pages (3–4) and all figure pages (6–13) in the rebuilt PDF. The existing 2.61-point title-page box warning remains.

This revision stops at the review corrections. The [earlier 57-location timing](https://github.com/will-s-hart/rsv-seasonality/blob/579c0121e4d3fad0c16a4072e4c794226b3b438f/reports/2026-12-30_torkel_m10-preliminary-fit.md) and [preliminary empirical figure in #716](https://github.com/will-s-hart/rsv-seasonality/pull/716) are separate results. All new fits used synthetic data. I used no 2018–2019 outcomes.

Run: 2026-12-30 12:00

## Publication record

Starting commit `80a6f78166518e8895942ea099e81a0898bb9bc9`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-30-m10-regional-trials` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-30-m10-regional-trials?expand=1).

- Edited `.gitattributes`
- Added `data/pilots/m10-monotonic/README.md`
- Added `data/pilots/m10-monotonic/SHA256SUMS`
- Added `data/pilots/m10-monotonic/daily.csv`
- Added `data/pilots/m10-monotonic/weekly.csv`
- Edited `notes/decisions.md`
- Edited `paper/main.tex`
- Added `reports/2026-12-30_torkel_m10-regional-trials.md`
- Edited `scripts/README.md`
- Added `scripts/location_gradient.jl`
- Added `scripts/m10_fit.jl`
- Added `scripts/m10_polish.jl`
- Added `scripts/m10_preliminary.jl`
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
