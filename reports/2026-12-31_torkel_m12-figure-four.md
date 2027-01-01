**Ready for review**

# Compare the network and four formulas in Figure 4

**Figure 4 shows when the two errors favour different models.** In the mock example with a decreasing climate effect, the network has the smaller median paired error in the climate effect and the quadratic formula has the smaller one in outbreak counts. The fitted curves, errors and failures are invented. They give no evidence about which model performs better.

This advances [M12 item 4](https://github.com/will-s-hart/rsv-seasonality/issues/662), what the neural network adds (part D). The base is `main` at `4e1a549`. [#740](https://github.com/will-s-hart/rsv-seasonality/pull/740) takes over the revision of #722.

The [Julia command](../scripts/m12_figure_four.jl) draws the known warm, humid peak beside each estimate. For all eight generating scenarios it subtracts each formula's error from the network's error on the same dataset. The dot is the median difference. The interval shows the middle 95% of those differences across datasets. Negative values favour the network.

## Mock examples

| Scenario and formula | Planned datasets | Failed or absent fits, network / formula | Climate pairs | Count pairs |
| --- | ---: | ---: | ---: | ---: |
| Warm, humid peak, linear with interaction | 20 | 0 / 1 | 19 | 18 |
| Calendar seasonality, quadratic with interaction | 20 | 1 / 1 | 18 | 18 |

In the first row, a missing outbreak comparison leaves the climate comparison intact. In the second, different datasets lack the two fits. The [caption and input guide](../paper/figure-four.md) describe the proposed display measures. The renderer accepts prepared summaries and writes the paired errors to CSV. It stops before fitting or counting outbreaks. The study awaits approval of the Methods.

## Reproduce

```sh
out=$(mktemp -d)
julia --startup-file=no --project=. scripts/m12_figure_four.jl --mock "$out/mock"
rsvg-convert -f pdf -o "$out/figure-four.pdf" "$out/mock/figure-four.svg"
julia --startup-file=no --project=. test/m12_figure_four.jl
make check
make -j3 test-profile
make docs PYTHON='python3 -B'
```

I inspected the PDF in colour and greyscale. Reversing the input error rows reproduced both the SVG and summary CSV byte for byte. All 24 [figure tests](../test/m12_figure_four.jl) passed on Julia 1.13.5. The three make targets and whitespace check passed in disposable Git copies. The first fitting-suite attempt lacked a Git revision for run records and passed on rerunning with a local snapshot commit. The figure used no empirical cases or 2018–2019 outcomes.

Run: 2026-12-31 17:00

## Publication record

Starting commit `4e1a54914fbe86307c33608a6aac44695ee3db15`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-31-m12-figure-four` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-31-m12-figure-four?expand=1).

- Edited `paper/README.md`
- Added `paper/figure-four.md`
- Added `reports/2026-12-31_torkel_m12-figure-four.md`
- Added `scripts/m12_figure_four.jl`
- Added `scripts/m12_figure_four_svg.jl`
- Added `test/m12_figure_four.jl`
- Edited `test/runtests.jl`
