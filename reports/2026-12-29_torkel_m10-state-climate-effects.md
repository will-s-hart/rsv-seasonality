**Ready for review**

# Average state log climate effects by daily population

**In a synthetic two-state region, applying a quadratic climate response to the regional mean temperature understated the daily log effect by 0.15.** The size and direction of this difference depend on the weather and the response.

The [Julia calculation](../src/regional_climate.jl) uses each state's [daily weather](../data/m9/README.md#reading-the-bundle-for-fitting) and the region's parameters. It averages the resulting log effects using the states' population shares for that day. A Japanese prefecture contributes one weather series. Each training location has equal weight, as does each training day within a location. The calculation evaluates each state or prefecture once per day and subtracts a single training mean at each set of parameter values. Predictions for locations left out of fitting reuse the training scale and mean.

This implements the [working assumption](../notes/decisions.md#proposed) for estimating how transmission depends on climate ([part B, M10 item 2](https://github.com/will-s-hart/rsv-seasonality/issues/660)). The base is `main` at `43cda23`. The [country-code correction](https://github.com/will-s-hart/rsv-seasonality/tree/torkel/2026-12-29-m10-country-dispersion) addresses the review of [#692](https://github.com/will-s-hart/rsv-seasonality/pull/692) separately. This handoff covers the regional response and its derivatives. Integration with the unmerged optimiser remains untested.

## Synthetic checks

In the [example](../test/regional_climate.jl), the two states exchange population shares of 25% and 75% daily. On the first day, the weighted mean of the state log effects was 0.3414. The log effect at the weighted mean temperature was 0.1914. Both values precede centring.

A second check used a fixed neural response in the renewal model with two constructed reporting weeks each in a prefecture and a region. Automatic derivatives agreed with central differences for each location and for their combined log likelihood. The last column gives the largest absolute discrepancy across the network parameters for the combined likelihood.

| Synthetic weather inputs | Joint log likelihood | Largest absolute derivative difference |
| --- | ---: | ---: |
| Temperature and specific humidity | −26.538705 | 3.65 × 10⁻⁸ |
| Both plus log(1 + rainfall in mm) | −26.386922 | 1.78 × 10⁻⁸ |

```sh
julia --startup-file=no --project=. test/regional_climate.jl
```

All 43 checks passed on Julia 1.13.5. They include missing state inputs, changing population shares and the exclusion of later weather from the training mean. No real case data were used and no model was fitted in these checks.

The [timing test](../test/pilot_timing_scenario.jl) uses an equivalent date predicate for Julia 1.13.5. Its expected dates are unchanged. I ran the Julia documentation example on constructed inputs and checked each location's derivatives with ForwardDiff. The first full test run lacked a Git revision for the synthetic run records. With a local revision in the disposable copy, `make check` and `make test-profile` passed together. `make docs PYTHON='python3 -B'` and the Git whitespace checks also passed.

Run: 2026-12-29 17:27

## Publication record

Starting commit `43cda23aeec705d04f75c23fa9c68228e98d21fe`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-29-m10-state-climate-effects` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-29-m10-state-climate-effects?expand=1).

- Added `reports/2026-12-29_torkel_m10-state-climate-effects.md`
- Edited `src/RSVSeasonality.jl`
- Added `src/regional_climate.jl`
- Edited `test/pilot_timing_scenario.jl`
- Added `test/regional_climate.jl`
- Edited `test/runtests.jl`
