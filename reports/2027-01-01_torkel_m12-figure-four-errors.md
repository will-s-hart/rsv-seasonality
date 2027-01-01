**Ready for review**
Replaces #756 for Figure 4 only

# Compare outbreak counts on the same weeks in Figure 4

**A missing week in the second season created a false error of one
outbreak in the first.** In a two-season synthetic check, the generating
and fitted series were identical wherever both had values. Removing the
first week of the second season from the fit obscured the fall after a
late peak in the first season. The first season still had every week.

The [calculation](../scripts/m12_figure_four_errors.jl) now finds seasonal
starts from the original simulated reports. It then restricts the
generating and fitted expectations to the same available weeks before
smoothing and looking for peaks across season boundaries. Both series
lose the same information about the trough.

| Synthetic check | Generating count in first season | Fitted count in first season | Absolute error |
| --- | ---: | ---: | ---: |
| Both series complete | 1 | 1 | 0 |
| Gap in fit, detect peaks on each series separately | 1 | 0 | 1 |
| Same gap, detect peaks on common weeks | 0 | 0 | 0 |

With the gap, the second season has no count. The zero in the first
season means the available weeks did not establish a qualifying peak.
The check also passes with the gap in the generating series instead.

## From simulation fits to the figure

This handoff from `main` at `93af9e1` advances
[part D, M12 item 4](https://github.com/will-s-hart/rsv-seasonality/issues/662).
It addresses the Figure 4 point in [the review of #756](https://github.com/will-s-hart/rsv-seasonality/pull/756).
The Figure 2 humidity intervals and Figure 5 geographic prediction runner
remain separate revisions as requested.

The [example](../test/m12_figure_four_errors.jl) uses simulated reports
from four locations and constructed predictions. I shifted all network
log effects by the same constant. I shifted the linear formula in opposite
directions in Japan and the US and set its expected counts to zero.
The example uses separate illustrative coefficients for panel A.

| Constructed prediction | Root mean square error in centred log effect | Mean absolute error in outbreaks per season |
| --- | ---: | ---: |
| Network | Below 10⁻¹² | 0 |
| Linear | 0.125 | 1 |
| Linear with interaction | Below 10⁻¹² | Weekly predictions absent |
| Quadratic | Fit marked unusable | Fit marked unusable |
| Quadratic with interaction | Below 10⁻¹² | 0 |

The climate errors use 7,304 common location-days. One gap in the reports
leaves 15 of 16 location-years. A blank fitted week in another season
reduces this to 14 for all three models with weekly predictions, without
changing the climate comparison. Only one warm, humid example has
predictions. The other 319 planned datasets stay in the totals as absent.
These checks establish no advantage for either model. The simulation
study awaits Methods approval. No empirical fits or 2018–2019 outcomes
were used.

## Reproduce

The [Figure 4 guide](../paper/figure-four.md#calculate-errors-from-simulation-fits)
gives the command for study batches. Run the synthetic check from the
repository root.

```sh
out=$(mktemp -d)
julia --startup-file=no --project=environments/pilot-profile \
  test/m12_figure_four_errors.jl "$out/example"
rsvg-convert -f pdf -o "$out/example.pdf" "$out/example/result/figure/figure-four.svg"
make check
make -j3 test-profile
make docs PYTHON='python3 -B'
```

On Julia 1.13.5, `make check` and `make -j3 test-profile` passed in a
disposable copy. After adding the complete-series control and keeping
the altered predictions in a separate copy, I reran the example and
`make test-profile-m12_simulation_batch`. Both passed all 47 Figure 4
checks. The [batch tests](../test/m12_simulation_batch.jl) include these
checks without a Makefile change. Julia warned that the fitting
environment was resolved with Julia 1.12.6.

I inspected the mock figure, the seasonal counts and the coverage table.
The two example runs produced identical SVGs. The documentation and Git
whitespace checks passed.

Run: 2027-01-01 12:19

## Publication record

Starting commit `93af9e1920b1d5e93b4be89e2a48baa0af7ecb71`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2027-01-01-m12-figure-four-errors` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2027-01-01-m12-figure-four-errors?expand=1).

- Edited `paper/figure-four.md`
- Added `reports/2027-01-01_torkel_m12-figure-four-errors.md`
- Added `scripts/m12_figure_four_errors.jl`
- Added `test/m12_figure_four_errors.jl`
- Edited `test/m12_simulation_batch.jl`
