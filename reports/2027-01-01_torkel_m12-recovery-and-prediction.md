**Ready for review**

# Compare climate recovery, show uncertainty and predict omitted locations

**The models could be compared on climate effects even when a weekly
prediction series was missing.** In the [Figure 4 calculation](../paper/figure-four-errors.md),
both models use the same days. Locations have equal weight, as do days
within each location. The count comparison uses common seasonal years.
Each starts in the quietest week identified from that location’s
simulated reports. Failed and absent fits stay in the planned totals.

## Synthetic checks with constructed predictions

I added a constant to the known daily log effects for the network and
opposite offsets across countries for the linear formula. I set the
linear formula’s expected counts to zero. A gap in one of the four
locations left 15 complete seasons out of 16.

| Mock prediction | Root mean square error on 7,304 location-days | Mean absolute count error per common season |
| --- | ---: | ---: |
| Network | Below 10⁻¹² | 0 |
| Linear | 0.125 | 1 |
| Linear with interaction | Below 10⁻¹² | Weekly series unavailable |
| Quadratic | Fit marked unusable | Fit marked unusable |
| Quadratic with interaction | Below 10⁻¹² | 0 |

A blank prediction in a further season reduced the common denominator
to 14. Panel A uses separate mock coefficients, so its curves cannot
explain the errors in this table. Only the warm, humid example has
predictions. These checks test pairing and arithmetic. They give no
evidence about which model recovers climate effects better.

[Figure 2](../paper/figure-two.md) compares the shared, monotonic,
location-specific and larger networks over observed weather. The shaded
intervals use paired refits to resampled weeks. Grey lines show
unsmoothed fits with similar likelihoods on the original weeks.
The example uses mock estimates, including a gap in surveillance
and an unavailable humidity contrast.

The [Figure 5 command](../paper/figure-five-prediction.md) chooses
smoothing and refits using retained locations alone. With fixed mock
parameters, changing omitted reports changed the score and left both
predictions unchanged. The Japanese test had 260 paired weeks and the
two US calendars had 259 and 260. The separate Kyushu and Yamaguchi
test gave 32 location-years from copies of a synthetic calendar.
It contributes to none of the 14 validation groups.

## What happened in a short optimisation

One trial left too few susceptible and recovered people to account for
demographic exits on day 96. The [fitter](../scripts/pilot_training_fit.jl)
now rejects such trials in both the objective and its gradient. An
infeasible prediction remains missing. The [renewal calculation](../src/renewal.jl)
still raises an error by default.

With one start and one smoothing strength, the unconstrained model
failed to qualify during tuning and the monotonic model failed at
the final refit. All 260 target weeks remained visible and none had
a paired score. This deliberately short run tests failure handling.

## Scope and reproduction

This continues `torkel/2026-12-31-m12-figure-four` at `40719c6` with
`main` merged in. The axis spacing and caption changes requested on
[#741](https://github.com/will-s-hart/rsv-seasonality/pull/741) were
already present. The scripts advance the comparison with simple formulas
([part D, M12 item 4](https://github.com/will-s-hart/rsv-seasonality/issues/662))
and climate estimation and prediction
([parts B and E, M13 items 1–2](https://github.com/will-s-hart/rsv-seasonality/issues/663)).
The linked guides give the commands for study inputs.

```sh
out=$(mktemp -d)
julia --startup-file=no --project=environments/pilot-profile test/m12_figure_four_errors.jl "$out/four"
julia --startup-file=no --project=. test/m13_figure_two.jl "$out/two"
julia --startup-file=no --project=environments/pilot-profile test/m13_geographic_prediction.jl
rsvg-convert -f pdf -o "$out/four.pdf" "$out/four/figure/figure-four.svg"
rsvg-convert -f pdf -o "$out/two.pdf" "$out/two/figure-two.svg"
julia --startup-file=no --project=environments/pilot-profile --threads=2 - \
  "$out/four/evaluation-warm_humid_peak-1" "$out/short" <<'JL'
using TOML
include("scripts/m13_geographic_prediction.jl")
G = GeographicPrediction
G.BLAS.set_num_threads(1)
scores = G.run_omission(ARGS[1], :hokkaido, ARGS[2]; grid=(1,), starts=1, iterations=1)
r = TOML.parsefile(joinpath(ARGS[2], "run.toml"))
@show r["free"]["status"] r["monotonic"]["status"] length(only(scores).rows) only(scores).paired_weeks
JL
make check
make -j3 test-profile
make docs PYTHON='python3 -B'
```

On Julia 1.13.5, `make check`, `make -j3 test-profile` and the documentation
and Git whitespace checks passed in a disposable copy. The existing Julia
test targets ran all 21 Figure 4 recovery checks, 22 Figure 2 checks and
29 geographic prediction checks. The rejection gradient matched
whole-panel differentiation and a finite difference. I inspected the
two mock figures.

The study and main fits await Methods approval. Will’s side can run the
separate omission on staged simulated inputs after this code merges.
The synthetic inputs use the simulator’s existing pilot-derived settings.
I fitted no empirical cases and used no 2018–2019 outcomes.

Run: 2027-01-01 07:08

## Publication record

Starting commit `40719c691d5cf7a8faa50b29e68f4fbcd72fa9d5`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-31-m12-figure-four` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-31-m12-figure-four?expand=1).

- Added `paper/figure-five-prediction.md`
- Added `paper/figure-four-errors.md`
- Added `paper/figure-two.md`
- Added `reports/2027-01-01_torkel_m12-recovery-and-prediction.md`
- Edited `scripts/m10_smoothing.jl`
- Added `scripts/m12_figure_four_errors.jl`
- Added `scripts/m13_figure_two.jl`
- Added `scripts/m13_figure_two_inputs.jl`
- Added `scripts/m13_figure_two_svg.jl`
- Added `scripts/m13_geographic_prediction.jl`
- Edited `scripts/pilot_training_fit.jl`
- Edited `scripts/pilot_training_profile.jl`
- Edited `src/geographic_validation.jl`
- Edited `src/renewal.jl`
- Edited `src/training_profile.jl`
- Edited `test/geographic_validation.jl`
- Edited `test/m10_fit.jl`
- Added `test/m12_figure_four_errors.jl`
- Edited `test/m12_geographic_climate_sensitivity.jl`
- Edited `test/m12_simulation_batch.jl`
- Added `test/m13_figure_two.jl`
- Added `test/m13_geographic_prediction.jl`
- Edited `test/renewal.jl`
- Edited `test/runtests.jl`
