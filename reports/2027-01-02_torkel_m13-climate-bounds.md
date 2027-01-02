**Ready for review**

# Check the likelihood at the limits of the climate coefficients

**In the first synthetic example, the likelihood and penalised objective
favoured opposite changes to the same coefficient.** At a temperature
weight of +9.99 and an output weight of −0.2, increasing the temperature
weight improved the weighted log likelihood. The penalised objective
favoured decreasing it. The [regional fitter](../scripts/m10_fit.jl) now records
the active upper bound and keeps the objective gradient check separate.

The [new check](../scripts/m13_climate_bounds.jl) differentiates the
surveillance log likelihood with respect to raw coefficients, before
squaring any monotonic weights. It recalculates the climate reference
and keeps the weekly multiplicities. It also identifies the location
for a fitted local input or a change in the Japanese baseline.

## Synthetic check with constructed endpoints

I set the temperature weight and output weight of the second hidden unit
in a four-unit network. The table compares the same 64 simulated
location-weeks across four locations, first with weights cycling through
1, 2 and 0, then with each week counted once. The derivatives are with respect to
the temperature weight.

| Temperature weight | Output weight | Weighted derivative | Original derivative | Figure 2 refit | Weeks scored for Figure 5 |
| ---: | ---: | ---: | ---: | --- | ---: |
| +9.99 | −0.2 | +0.69757 | +0.70516 | Active upper bound | 64 |
| +9.99 | +0.2 | −0.13812 | −0.16331 | Unusable | 0 |
| −9.99 | +0.2 | −0.69757 | −0.70516 | Active lower bound | 64 |
| −9.99 | −0.2 | +0.13812 | +0.16331 | Unusable | 0 |
| +10.00 | 0 | 0 | 0 | Stationary | 64 |

The [test](../test/m13_climate_bounds.jl) supplies a passing optimiser
gradient to isolate the bound check. These are constructed values and
give no evidence of convergence or of a climate effect. Failed estimates
remain in the [refit record](../paper/figure-two-three-refits.md) and
supply neither a recovered endpoint nor [weekly scores](../scripts/m13_figure_five_fits.jl).
I used no empirical cases or 2018–2019 outcomes.

The snapshot lacked the proposed Methods revision in
[#743](https://github.com/will-s-hart/rsv-seasonality/pull/743).
I used the [existing bound rule](../scripts/pilot_training_fit.jl)
within 0.1% of either end of the range from −10 to 10. Derivatives of
magnitude at most 0.0001 count as stationary. Larger outward derivatives
mark active bounds. Larger inward derivatives fail the fit, as do
undefined derivatives and values outside the range.

This starts from `main` at `0bfea18` and covers fit qualification for
[parts B and E, M13 item 1](https://github.com/will-s-hart/rsv-seasonality/issues/663).
It stops at the figure inputs. The main fits await Methods approval.

## Reproduce

```sh
julia --startup-file=no --project=environments/pilot-profile test/m13_climate_bounds.jl
make check
OPENBLAS_NUM_THREADS=1 make -j3 test-profile
make docs PYTHON='python3 -B'
```

The [paired regional refit tests](../test/m13_paired_regional_refits.jl)
run the new checks as part of the existing fitting suite. The package and
fitting suites passed on Julia 1.13.5 in a disposable Git copy. All 89
focused checks passed, including central differences for
both monotonic directions and simultaneous checks on a shared weight,
a local input and a baseline change. Documentation and Git whitespace
checks passed. Julia warned that the fitting manifest was resolved
with version 1.12.6. I kept the project environment unchanged.

Run: 2027-01-02 08:16

## Publication record

Starting commit `0bfea1805618b8da8707a143e11c9ec88e6fccbd`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2027-01-02-m13-climate-bounds` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2027-01-02-m13-climate-bounds?expand=1).

- Added `reports/2027-01-02_torkel_m13-climate-bounds.md`
- Edited `scripts/README.md`
- Edited `scripts/m10_fit.jl`
- Added `scripts/m13_climate_bounds.jl`
- Added `test/m13_climate_bounds.jl`
- Edited `test/m13_paired_regional_refits.jl`
