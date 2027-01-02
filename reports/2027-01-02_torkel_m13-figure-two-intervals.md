**Ready for review**

# Match Figure 2 refits and correct the uncertainty intervals

**Figure 2 now rejects refits made with a different penalty or treatment
of immunity.** In the [synthetic example](../test/m13_figure_two.jl),
changing the coefficient penalty from 0.1 to 0.001 stopped the export
before it wrote any tables or drew a band. Changing the location input
penalty, smoothing, whether immunity was estimated, or either parameter
of the immunity prior also stopped the export.

## Synthetic checks

The [exporter](../scripts/m13_figure_two.jl) now calculates the percentile
ranks using exact fractions. Rounding error previously moved the lower
bound up one place when the number of usable refits was a multiple of 40.
The test orders the usable values from smallest to largest and excludes
one additional failed draw from each calculation.

| Usable refits | Rank at 2.5% | Rank at 97.5% |
| ---: | ---: | ---: |
| 39 | 1 | 39 |
| 40 | 1 | 39 |
| 41 | 2 | 40 |
| 80 | 2 | 78 |
| 100 | 3 | 98 |

I inspected both [Figure 2 previews](../paper/figure-two.md). The
constructed curves miss several simulated surveillance peaks. Removing
the original shared and local estimates left the bars and bands visible.
For a rise in specific humidity from 10 to 11 g/kg at 25 °C, the shared
interval remained +1.91% to +3.14% across five usable refits. The mock
parameters and fit statuses test the display only. I used no empirical
cases or 2018–2019 outcomes.

This addresses both points in the [review of #770](https://github.com/will-s-hart/rsv-seasonality/pull/770)
on `torkel/2027-01-02-m13-figure-two-bands` with `main` merged in
(`f9b565a`). It covers uncertainty in the estimated climate effect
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
OPENBLAS_NUM_THREADS=1 make -k -j3 test-profile
make docs PYTHON='python3 -B'
```

All 170 focused checks and the package suite passed on Julia 1.13.5 in
a disposable copy. The fitting suite first stopped at a date lookup in
the [geographic refit test](../test/m13_geographic_climate_refits.jl).
I used an equivalent equality predicate to avoid a Julia error on the
date range. The expected values and geographic fitting code are unchanged.
The full fitting suite then passed, including all 86 geographic refit
checks. Documentation and Git whitespace checks passed.

Run: 2027-01-02 12:26

## Publication record

Starting commit `f9b565ace910a65d3b0644a55571cec2986ef3f3`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2027-01-02-m13-figure-two-bands` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2027-01-02-m13-figure-two-bands?expand=1).

- Edited `paper/figure-two.md`
- Added `reports/2027-01-02_torkel_m13-figure-two-intervals.md`
- Edited `scripts/m13_figure_two.jl`
- Edited `scripts/m13_figure_two_inputs.jl`
- Edited `test/m13_figure_two.jl`
- Edited `test/m13_geographic_climate_refits.jl`
