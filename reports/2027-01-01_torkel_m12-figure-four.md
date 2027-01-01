**Ready for review**

# Separate the axis labels and explain both errors in Figure 4

**At the 180 mm print width, the 2 at the end of each plot in panel A now sits about 5.7 mm from the next −2.** The [renderer](../scripts/m12_figure_four_svg.jl) narrows all five plots equally, keeping the lettering and the common scales.

The [standalone caption](../paper/figure-four.md#caption-for-the-mock-figure) now explains which observations enter each error. Panel B uses the same days for the true and estimated climate effects, weighting locations equally and days equally within each location. Panel C averages absolute differences in outbreak counts over common location-years. Each location’s seasonal years start in the quietest week identified from that dataset’s simulated reports.

## Synthetic example with mock errors

| Warm, humid peak, network versus linear formula with interaction | Datasets |
| --- | ---: |
| Planned | 20 |
| Paired climate errors | 19 |
| Paired outbreak count errors | 18 |

One formula fit failed and one further dataset lacked a count comparison. These invented values illustrate the denominators. They give no evidence about model performance.

This revision addresses both review points on [#741](https://github.com/will-s-hart/rsv-seasonality/pull/741) for the comparison of the network with simple formulas (part D, [M12 item 4](https://github.com/will-s-hart/rsv-seasonality/issues/662)). It continues `torkel/2026-12-31-m12-figure-four` with `main` merged in, starting at `4b47e3c`.

The next task is to calculate the errors from saved simulation fits and known effects. This revision changes only the presentation. It uses no empirical cases or 2018–2019 outcomes.

## Reproduce

```sh
out=$(mktemp -d)
julia --startup-file=no --project=. scripts/m12_figure_four.jl --mock "$out/mock"
rsvg-convert -f pdf -o "$out/figure-four.pdf" "$out/mock/figure-four.svg"
pdftotext -bbox "$out/figure-four.pdf" - | grep -E '>(−?2|0)<' | sed -n '1,15p'
grep 'warm_humid_peak,linear_interaction' "$out/mock/paired-errors.csv"
julia --startup-file=no --project=. test/m12_figure_four.jl
make check
make docs PYTHON='python3 -B'
```

I inspected the rendered PDF in colour and greyscale. The gap is the distance between neighbouring label boxes in the PDF. All 24 focused tests passed on Julia 1.13.5. Both make targets and the Git whitespace check passed in a disposable copy.

Run: 2027-01-01 07:00

## Publication record

Starting commit `4b47e3c3ccd45e81dbeaefe3fb9433a2b9af75a8`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-31-m12-figure-four` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-31-m12-figure-four?expand=1).

- Edited `paper/figure-four.md`
- Added `reports/2027-01-01_torkel_m12-figure-four.md`
- Edited `scripts/m12_figure_four_svg.jl`
