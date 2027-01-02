**Ready for review**

# Keep geographic predictions when surveillance covers only one period

**Both networks predicted all 260 simulated weeks in Hokkaido when HHS
Region 1 lacked reports in either 2013–2016 or 2017.** Before this
revision, either gap left Hokkaido with no paired predictions.

The [geographic fitter](../scripts/m13_geographic_fits.jl) now trains each
candidate on retained locations with eligible weeks through 2016. Only
those locations have fitted local parameters for predicting 2017. The
[scorer](../scripts/m10_smoothing.jl) uses their common set of eligible
2017 weeks across all smoothing strengths. The final fit uses every
eligible retained location, including those first observed in 2017.
The [run record](../scripts/README.md#score-prediction-for-locations-left-out-of-fitting)
lists the training locations and their numbers of eligible tuning weeks.

## Synthetic check with constructed fits

The [four-location example](../test/m13_geographic_fits.jl) leaves out
Hokkaido. The other locations are Okinawa and HHS Regions 1 and 5.
Masking reports leaves the dates and exposure denominators in place.

| Reports masked | Locations eligible through 2016 | Weeks for tuning | Locations refitted through 2017 | Paired weeks in Hokkaido |
| --- | ---: | ---: | ---: | ---: |
| None | 3 | 156 | 3 | 260 |
| Region 1 through 2016 | 2 | 104 | 3 | 260 |
| Region 1 in 2017 | 3 | 104 | 3 | 260 |
| Okinawa through 2016 and both US regions in 2017 | 2 | 0 | No refit | 0 |

In the last example, no location had reports in both periods. The fitter
skipped optimisation and left smoothing unresolved. In a separate check,
the decreasing fit failed at one smoothing strength. This left all 260
monotonic predictions unavailable. The unconstrained network still
predicted every week.

The [weekly score test](../test/m10_fit.jl) removed all 2017 observations
from the middle location in a three-location example. Every weekly score
at the other two locations stayed identical. The first test run showed
that my change also allowed incomplete scores in the separate
[simulation study](../test/m12_simulation_batch.jl). I restricted the
change to geographic prediction. The simulation study still requires
tuning scores from every retained location.

The simulation uses pilot-derived settings. The test supplies constructed
optimiser endpoints and convergence flags. These checks concern coverage
and scoring only. They give no evidence for either climate response.
I used no empirical cases or 2018–2019 outcomes.

This addresses the [review of #759](https://github.com/will-s-hart/rsv-seasonality/pull/759)
on `torkel/2027-01-01-m13-geographic-fits` after merging `main`
(starting commit `f989481`). It advances geographic cross-validation for
[M13 item 1](https://github.com/will-s-hart/rsv-seasonality/issues/663),
parts B and E. This revision stops at the coverage correction. The study
and main fits await Methods approval.

## Reproduce

```sh
out=$(mktemp -d)
julia --startup-file=no --project=environments/pilot-profile \
  test/m13_geographic_fits.jl "$out"
make check
OPENBLAS_NUM_THREADS=1 make -j3 test-profile
make docs PYTHON='python3 -B'
```

The package and fitting suites passed on Julia 1.13.5 in a disposable
copy, including 74 geographic fit checks, 14 smoothing checks and six
checks on publishing simulation scores. Documentation and Git whitespace
checks passed.

Run: 2027-01-02 07:00

## Publication record

Starting commit `f989481839d48e926375bba64edcb4ef93399973`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2027-01-01-m13-geographic-fits` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2027-01-01-m13-geographic-fits?expand=1).

- Added `reports/2027-01-02_torkel_m13-geographic-coverage.md`
- Edited `scripts/README.md`
- Edited `scripts/m10_smoothing.jl`
- Edited `scripts/m13_geographic_fits.jl`
- Edited `test/m10_fit.jl`
- Edited `test/m13_geographic_fits.jl`
