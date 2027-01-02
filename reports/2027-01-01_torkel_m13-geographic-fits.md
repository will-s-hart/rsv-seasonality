**Ready for review**
Replaces #756 for geographic prediction only

# Predict omitted groups for Figure 5

**Adding ten cases to one simulated week in Hokkaido changed the score
but left both networks’ predictions unchanged.** The [runner](../scripts/m13_geographic_fits.jl)
selects smoothing and fits each network using only the retained locations.
It saves every complete week, including weeks when one prediction is
unavailable. The [collector](../scripts/m13_geographic_runs.jl) supplies
those distributions to the [summary from #748](../scripts/m13_geographic_prediction.jl)
and supplies the omitted reports separately for scoring. The summary and
its checks on the complete surveillance calendar are unchanged.

The [smoothing comparison](../scripts/m10_smoothing.jl) uses 2017 predictions
after fitting through 2016. It requires usable fits at all four strengths.
Both monotonic directions compete again in the 2013–2017 refit. The
[regional fitter](../scripts/m13_paired_regional_refits.jl) keeps each
start’s outcome, including numerical failures.

This revision from `main` at `1e71f4d` addresses the geographic conflict
in [#756](https://github.com/will-s-hart/rsv-seasonality/pull/756).
It advances cross-validation for [M13 item 1](https://github.com/will-s-hart/rsv-seasonality/issues/663),
parts B and E. Figure 4 merged in #757. Figure 2 has its own handoff.

## Synthetic checks with constructed fits

The [test](../test/m13_geographic_fits.jl) uses four simulated calendars
with pilot-derived settings and copies of them under the 57 planned
identifiers, with two mock state series per US region. Only two groups
supplied predictions to the summary. The coverage, gains, simulation
decision and separate outbreak counts from the saved runs matched the
corresponding calculations in memory byte for byte.

| Omitted location | Expected weeks | Observed weeks | Paired predictions on observed weeks |
| --- | ---: | ---: | ---: |
| Hokkaido | 260 | 260 | 260 |
| HHS Region 1 | 260 | 259 | 259 |
| HHS Region 2 | 260 | 260 | 260 |

The remaining 12 groups stayed in the output. Both country gains and the
simulation decision were unresolved. Making the decreasing fit fail at one
smoothing strength left all 260 monotonic predictions unavailable in
Hokkaido. The unconstrained predictions remained available.

The separate synthetic omission of Yamaguchi and all seven Kyushu
prefectures gave 32 location-years. The reports and both predictions had
one outbreak each year in the same example repeated under eight identifiers.
This omission contributes to none of the 14 groups. The simulated reports
set each location’s seasonal start. The outbreak calculation masks gaps
across the series before detecting peaks. A failed model leaves its own
counts blank.

The optimiser endpoints, likelihoods and convergence flags were constructed
to exercise selection and transfer. These examples give no evidence for
either climate response. I used no empirical cases or 2018–2019 outcomes.
The [commands for study inputs and the separate omission](../scripts/README.md#score-prediction-for-locations-left-out-of-fitting)
are ready for use. Will’s side can run the separate simulated omission
after merge. The study and main fits await Methods approval.

## Reproduce

```sh
out=$(mktemp -d)
julia --startup-file=no --project=environments/pilot-profile \
  test/m13_geographic_fits.jl "$out"
grep -E ',(JP-01|hhs1|hhs2),' "$out/predictions/summary/geographic-coverage.csv"
cat "$out/predictions/summary/geographic-pass.csv"
cut -d, -f4-6 "$out/predictions/kyushu_yamaguchi/outbreaks.csv" | sort | uniq -c
make check
OPENBLAS_NUM_THREADS=1 make -j3 test-profile
make docs PYTHON='python3 -B'
```

The package and fitting suites passed on Julia 1.13.5 in a disposable
copy, including 87 checks of the existing Figure 5 summary. After adding
the file comparison I reran the standalone test and its fitting target,
`make test-profile-m12_geographic_climate_sensitivity`. All 51 geographic
fit checks passed in both runs. Documentation and whitespace checks passed.

Run: 2027-01-01 17:21

## Publication record

Starting commit `1e71f4d5c89cddfb83679a91f9c39785bbe0b924`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2027-01-01-m13-geographic-fits` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2027-01-01-m13-geographic-fits?expand=1).

- Added `reports/2027-01-01_torkel_m13-geographic-fits.md`
- Edited `scripts/README.md`
- Edited `scripts/m10_smoothing.jl`
- Added `scripts/m13_geographic_fits.jl`
- Added `scripts/m13_geographic_runs.jl`
- Edited `scripts/m13_paired_regional_refits.jl`
- Edited `test/m12_geographic_climate_sensitivity.jl`
- Added `test/m13_geographic_fits.jl`
