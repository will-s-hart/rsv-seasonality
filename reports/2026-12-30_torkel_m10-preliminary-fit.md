**Ready for review**
Replaces #692 and #699

# Fit the shared climate response at 57 simulated locations

**The shared network converged in 22 minutes 25 seconds on 14,820 simulated weeks.** The preliminary four-location figure still needs the prepared 2013–2017 inputs. Both examples below use synthetic weather, demography and surveillance.

This continues `torkel/2026-12-30-m10-regional-fitting` at `eaaf683`, based on `main` at `a77e371`. It advances [M10 items 3 and 4](https://github.com/will-s-hart/rsv-seasonality/issues/660) for part B, estimating how transmission varies with climate. The [preceding handoff](2026-12-30_torkel_m10-regional-fitting.md) describes the fixes for [#692](https://github.com/will-s-hart/rsv-seasonality/pull/692) and [#699](https://github.com/will-s-hart/rsv-seasonality/pull/699), including the rename regression, both package includes, the state weights and training reference, and the network specification in the Methods. The date predicate from main remains in place.

## Synthetic fit to 57 locations

A [single seeded start](../scripts/m10_synthetic.jl) fitted a shared four-unit network to 47 simulated prefectures and ten simulated regions, each with two weather series and changing population shares. The first attempt stopped with two directions of negative curvature, so the final Newton step could not proceed. For panels larger than four locations the [optimiser](../scripts/m10_polish.jl) now allows up to five BFGS restarts from the current solution when Newton refinement fails. It scales each direction by the reciprocal of the absolute curvature, with a floor of 0.001 on the denominator. Each restart must improve the penalised objective. The final derivative threshold remains 10⁻⁴ and the checks at parameter bounds still apply.

| Fit to the same draw | Seconds | Penalised negative log likelihood | Largest absolute derivative | Log effect error |
| --- | ---: | ---: | ---: | ---: |
| Before restarts, unresolved | 698.3 | 58,142.08 | 53.07 | 0.00305 |
| With restarts, converged | 1,344.7 | 58,140.32 | 2.51 × 10⁻⁵ | 0.00445 |

Both timings start from the original seed on four Julia threads and include fitting, compilation within the fit and diagnostics. They exclude data generation. To reproduce the first row, run the scale command below at `eaaf683`, before the restart change. The second fit had unpenalised log likelihood −58,139.50. It fitted weekly reports better while moving slightly further from the known effect. Error is the root mean squared difference in centred daily log effects, weighting each location equally. The weekly correlations were 0.972–0.997, although the largest fitted and sampled peaks often occurred in different years. One start on one simulated panel cannot predict the cost or success rate of the full study.

## Synthetic four-location check

The largest fitted and sampled peaks fell in different years in three of four locations. The fitted curves followed the repeated winter peaks, whose heights were similar from 2014 onwards. The estimated climate multipliers closely followed the known curves. The simulated peaks were unusually high, exceeding 150 cases per sentinel and 70% PCR positivity. This checks the calculation and the figure only.

The [figure command](../scripts/m10_preliminary.jl) fits a shared four-unit network from eight seeded starts. For this preliminary comparison I fixed mean immunity at 300 days, the smoothing multiplier at 1 and the coefficient penalty at 0.1. The selected fit to 1,040 weeks had log likelihood −3,834.54 and largest absolute objective derivative 5.60 × 10⁻⁹. Dates below are the midpoints of the highest weeks. The last column gives the range of weekly geometric means of the fitted daily climate multipliers.

| Simulated series | Highest sampled week | Highest fitted week | Multiplier |
| --- | --- | --- | --- |
| Cases per sentinel 1 | 26 Feb 2015 | 5 Mar 2015 | 0.72–1.20 |
| Cases per sentinel 2 | 6 Feb 2014 | 19 Feb 2015 | 0.77–1.27 |
| PCR positivity 3 | 12 Feb 2014 | 18 Feb 2015 | 0.82–1.32 |
| PCR positivity 4 | 12 Feb 2014 | 25 Feb 2015 | 0.79–1.33 |

The figure places reported and fitted rates beside the estimated multiplier before susceptible depletion. A multiplier of one is the geometric mean over training days with equal weight per location. The dashed line in the example gives the known multiplier. The figure omits weeks with no usable observation and shows no uncertainty intervals. An unresolved fit leaves diagnostics and no figure.

## Reproduce

```sh
out=$(mktemp -d)
julia --startup-file=no --project=environments/pilot-profile --threads=4 \
  scripts/m10_preliminary.jl --synthetic "$out/example"
julia --startup-file=no --project=environments/pilot-profile --threads=4 \
  scripts/m10_synthetic.jl scale "$out/scale"
make check
make -j3 test-profile
make docs PYTHON='python3 -B'
```

Both fits write `run.toml`. I inspected the four fitted series and weekly climate multipliers in `$out/example/preliminary.svg` and the totals, peak weeks and daily log effect ranges for all 57 simulated locations.

On Julia 1.13.5, `make check`, `make -j3 test-profile`, `make docs PYTHON='python3 -B'` and the Git whitespace check passed in a disposable copy. The initial package check needed a Git revision in that copy. I also corrected the new two-parameter test to let ForwardDiff choose the number of derivatives per pass. The [tests](../test/m10_fit.jl) cover restarting with negative curvature, selecting the four locations from a larger panel, handling missing weeks and converting counts to the correct units.

## Empirical figure still needed

The [prepared bundle from Will's side](https://github.com/will-s-hart/rsv-seasonality/pull/690) is absent here. Where it is available, please run the following command and show `$out/fit/preliminary.svg` to Will and Torkel. The [reader](../scripts/read_m9_bundle.jl) takes the full bundle. The [fit](../scripts/m10_preliminary.jl) selects only Hokkaido, Okinawa and HHS Regions 1 and 5 using the [pilot manifest](../data/analysis-inputs.toml). It requires daily temperature and specific humidity by prefecture and state, daily state population, local population and births, and weekly cases and sentinel counts or PCR positives and tests over 2013–2017, including the native opening days for propagation.

```sh
out=$(mktemp -d)
julia --startup-file=no --project=environments/pilot-profile --threads=4 \
  scripts/m10_preliminary.jl "$M9_BUNDLE" "$out/fit"
```

No empirical fits, 2018–2019 observations or simulation study replicates were used. The study and main fits await model approval.

Run: 2026-12-30 07:18

## Publication record

Starting commit `eaaf6830b2f7a074cb7da4af4c8f2ffcae631569`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-30-m10-regional-fitting` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-30-m10-regional-fitting?expand=1).

- Added `reports/2026-12-30_torkel_m10-preliminary-fit.md`
- Edited `scripts/README.md`
- Edited `scripts/m10_polish.jl`
- Added `scripts/m10_preliminary.jl`
- Edited `scripts/m10_synthetic.jl`
- Edited `test/m10_fit.jl`
