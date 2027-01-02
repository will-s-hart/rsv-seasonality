**Ready for review**
Replaces #758

# Keep Figure 2 uncertainty bands when the original fit is unavailable

**All three bands remained visible for 260 simulated weeks in Hokkaido
after removing the original shared and local estimates.** In HHS Region 1
the bands stopped and restarted around a missing reporting week.

The [renderer](../scripts/m13_figure_two_svg.jl) now draws each band from
its lower and upper bounds alone. A missing bound or a skipped week breaks
the band. An isolated week gets a vertical interval. The legend identifies
the shared estimate in B and D and the local estimate in C.

## Synthetic check

The [four-location example](../test/m13_figure_two.jl) uses simulated
reports and weather with pilot-derived settings. The table counts weeks
drawn with both original estimates unavailable.

| Panel and quantity | Usable / planned refits | Hokkaido | HHS Region 1 |
| --- | ---: | ---: | ---: |
| B, shared climate multiplier | 5 / 6 | 260 | 259 |
| C, local climate multiplier | 4 / 6 | 260 | 259 |
| D, expected surveillance from the shared fit | 5 / 6 | 260 | 259 |

One draw was absent. One further local fit and one monotonic direction
failed in different draws. The [exporter](../scripts/m13_figure_two.jl)
also retains the humidity intervals in A. At 25 °C, the mock shared
interval for a rise from 10 to 11 g/kg was +1.91% to +3.14% with or
without the original estimate. Only HHS Region 1 supplied enough weather
for that comparison.

The constructed parameters miss several simulated peaks. The likelihoods
and fit statuses are artificial, and the intervals span the extremes of
very few draws. This checks the display only. I used no empirical cases
or 2018–2019 outcomes.

This replacement starts from `main` at `0bfea18`. The snapshot lacked
the files from [#758](https://github.com/will-s-hart/rsv-seasonality/pull/758),
so I rebuilt the [Figure 2 export and caption](../paper/figure-two.md)
using the [paired regional refits](../paper/figure-two-three-refits.md).
The [test entry point](../test/m13_paired_regional_refits.jl) keeps both
outbreak tests from #765 alongside the Figure 2 test. This addresses
the review of uncertainty in the climate effect
([part B, M13 item 1](https://github.com/will-s-hart/rsv-seasonality/issues/663)).
The revision stops at Figure 2. Main fits await Methods approval.

## Reproduce

```sh
out=$(mktemp -d)
julia --startup-file=no --project=environments/pilot-profile \
  test/m13_figure_two.jl "$out/example"
for k in figure bands; do
  rsvg-convert -f pdf -o "$out/$k.pdf" "$out/example/$k/figure-two.svg"
  grep '^free,25,10,11,' "$out/example/$k/humidity-contrasts.csv"
done
make check
OPENBLAS_NUM_THREADS=1 make -j3 test-profile
make docs PYTHON='python3 -B'
```

The package and fitting suites passed on Julia 1.13.5 in a disposable
copy, including all 144 Figure 2 checks. Documentation and Git whitespace
checks passed. I inspected both 180 mm figures in colour and greyscale.

Run: 2027-01-02 07:36

## Publication record

Starting commit `0bfea1805618b8da8707a143e11c9ec88e6fccbd`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2027-01-02-m13-figure-two-bands` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2027-01-02-m13-figure-two-bands?expand=1).

- Added `paper/figure-two.md`
- Added `reports/2027-01-02_torkel_m13-figure-two-bands.md`
- Added `scripts/m13_figure_two.jl`
- Added `scripts/m13_figure_two_inputs.jl`
- Added `scripts/m13_figure_two_svg.jl`
- Added `test/m13_figure_two.jl`
- Edited `test/m13_paired_regional_refits.jl`
