**Ready for review**

# Use each climate bound once and keep unavailable comparisons in Figure 5

**The regional profiles now retain one likelihood derivative for each
raw coefficient near a bound.** In the synthetic check, the upper bound
was active for one output weight and the fit failed for the other.
Previously the profile recorded both outcomes twice and gave the
inward derivative two different labels.

This revision of [#771](https://github.com/will-s-hart/rsv-seasonality/pull/771)
continues `torkel/2027-01-02-m13-climate-bounds` at `d0b3652`, with
`main` merged in. It covers the checks on climate estimates for
[parts B and E, M13 item 1](https://github.com/will-s-hart/rsv-seasonality/issues/663).
It stops at the profile and figure inputs. The main fits await Methods approval.

## Synthetic checks with constructed endpoints

The [regional fitter](../scripts/m13_climate_bounds.jl) differentiates the
unpenalised surveillance log likelihood with respect to the raw weight,
before squaring any monotonic weights. It recalculates the climate
reference and retains the weekly multiplicities. The proposed Methods
in [#743](https://github.com/will-s-hart/rsv-seasonality/pull/743) were
absent from this snapshot. I kept the [existing tolerances](../scripts/pilot_training_fit.jl).
Within 0.1% of either end of the range from −10 to 10, a derivative of magnitude at most
0.0001 counts as stationary. Larger outward derivatives mark active
bounds. Larger inward derivatives disqualify the fit, as do undefined
derivatives and coefficients outside the range.

The [profiles](../scripts/m13_regional_profiles.jl) reuse those derivatives.
They remove the check for a fixed reporting coefficient or opening
susceptible fraction. When the latter is fixed, they also adjust the
derivative and feasible range for infections before the first week.

The [bound test](../test/m13_climate_bounds.jl) sets the temperature
and output weights of the second hidden unit in a four-unit network.
It uses 64 simulated location-weeks across four locations. Each derivative
is with respect to the temperature weight. The Figure 2 refit uses weekly
weights cycling through 1, 2 and 0. The profile and Figure 5 count each
week once.

| Temperature weight | Output weight | Weighted derivative | Original derivative | Profile check | Unconstrained weeks scored for Figure 5 |
| ---: | ---: | ---: | ---: | --- | ---: |
| +9.99 | −0.2 | +0.69757 | +0.70516 | Active upper bound | 64 |
| +9.99 | +0.2 | −0.13812 | −0.16331 | Failed, inward | 0 |
| −9.99 | +0.2 | −0.69757 | −0.70516 | Active lower bound | 64 |
| −9.99 | −0.2 | +0.13812 | +0.16331 | Failed, inward | 0 |
| +10.00 | 0 | 0 | 0 | Stationary | 64 |

The [Figure 5 adapter](../scripts/m13_figure_five_fits.jl) accepts a
missing fit on either side. I supplied a missing monotonic fit in all
five examples to represent an unresolved direction. This leaves the
paired gain unavailable. The three qualifying
unconstrained fits still supplied their curves. In a separate
[mock export](../test/m13_figure_five.jl) with both shared fits absent,
the shared gain and curve were blank. The rainfall and Japanese
baseline-change gains remained 45 and 30 log likelihood units.

These tests supply a passing optimiser gradient or constructed scores.
They give no evidence of convergence or of a climate effect. I used no
empirical cases or 2018–2019 outcomes.

## Reproduce

```sh
julia --startup-file=no --project=environments/pilot-profile test/m13_climate_bounds.jl
julia --startup-file=no --project=environments/pilot-profile test/m13_regional_profiles.jl
julia --startup-file=no --project=environments/pilot-profile test/m13_figure_five.jl
make check
OPENBLAS_NUM_THREADS=1 make -j3 -k test-profile
make docs PYTHON='python3 -B'
git diff --check
```

All 112 bound checks, 76 regional profile checks and 80 Figure 5 checks
passed on Julia 1.13.5. The first fitting suite run stopped when Julia
could not look up a date in the [geographic refit test](../test/m13_geographic_climate_refits.jl).
I used an equivalent equality predicate, keeping the expected dates
unchanged. The full fitting suite then passed. The package, documentation
and whitespace checks also passed in a disposable Git copy. Julia warned
that the fitting manifest was resolved with version 1.12.6. I left the
environment unchanged.

Run: 2027-01-02 12:01

## Publication record

Starting commit `d0b3652d5238071463eaca7d07ef55c27ea18f0c`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2027-01-02-m13-climate-bounds` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2027-01-02-m13-climate-bounds?expand=1).

- Edited `paper/figure-five-fit-and-climate.md`
- Edited `reports/2027-01-02_torkel_m13-climate-bounds.md`
- Edited `scripts/README.md`
- Edited `scripts/m13_climate_bounds.jl`
- Edited `scripts/m13_figure_five_fits.jl`
- Edited `scripts/m13_regional_profiles.jl`
- Edited `test/m13_climate_bounds.jl`
- Edited `test/m13_figure_five.jl`
- Edited `test/m13_geographic_climate_refits.jl`
- Edited `test/m13_regional_profiles.jl`
