**Ready for review**
Replaces #756 for Figure 2 only

# Show uncertainty in humidity contrasts in Figure 2

**The mock monotonic estimate showed a fall in reproduction potential,
but its interval also included increases.** One of four usable mock
refits selected the increasing direction. Figure 2 now shows this
uncertainty for each humidity change supported by the weather data.

For each refit, the [exporter](../scripts/m13_figure_two.jl) evaluates
both humidity levels at the same temperature using that fit’s weather
scale and selected response. It calculates the percentage change before
taking percentiles across refits.

## Synthetic check with constructed estimates

At 25 °C, only HHS Region 1 had enough simulated days at both 10 and
11 g/kg of specific humidity. The table shows the change between those
levels.

| Network | Change in reproduction potential | 95% interval | Usable / planned |
| --- | ---: | ---: | ---: |
| Shared, four units | +3.56% | +2.41% to +4.73% | 5 / 6 |
| Monotonic | −1.16% | −1.43% to +1.30% | 4 / 6 |
| Local, HHS Region 1 | +3.58% | +2.44% to +4.16% | 4 / 6 |
| Shared, eight units | +3.29% | No refits planned | — |

No increment qualified at 15 °C. One draw was absent. The local fit failed in
one further draw and one monotonic direction failed in another. With so
few draws the empirical percentiles are the extremes. The mock curves
miss several simulated peaks. The coefficients, fit statuses and
likelihoods were constructed to test the display. These numbers give no
evidence about transmission, model performance or precision.

The [figure and caption](../paper/figure-two.md) use bars and shading
for intervals from [paired refits](../paper/figure-two-three-refits.md).
Grey curves show unsmoothed fits with similar likelihoods on the original
weeks. The [test](../test/m13_figure_two.jl) checks that narrowing one
interval from ±10% to ±8% moves its bar at fixed axis limits. It also
checks that a missing original estimate leaves the bar visible.

This separate revision from `main` at `93af9e1` addresses the Figure 2
point in [#756](https://github.com/will-s-hart/rsv-seasonality/pull/756).
It advances the uncertainty estimates for the climate effect
([part B, M13 item 1](https://github.com/will-s-hart/rsv-seasonality/issues/663)).
Figure 4 and geographic prediction are separate handoffs. The study fits
await Methods approval. I used simulated surveillance from the existing
four-location fixture with pilot-derived settings. I fitted no empirical
cases and used no 2018–2019 outcomes.

## Reproduce

```sh
out=$(mktemp -d)
julia --startup-file=no --project=environments/pilot-profile \
  test/m13_figure_two.jl "$out/example"
figure="$out/example/figure"
rsvg-convert -f pdf -o "$out/figure-two.pdf" "$figure/figure-two.svg"
grep ',25,10,11,' "$figure/humidity-contrasts.csv"
make check
make -j3 test-profile
make docs PYTHON='python3 -B'
```

The package and fitting suites passed on Julia 1.13.5 in a disposable
copy. After allowing a bar to stand alone, I reran the paired regional
refit tests with `make test-profile-m13_paired_regional_refits`. All 37
Figure 2 checks passed both there and separately. I inspected the 180 mm
mock figure in colour and greyscale. The documentation and Git whitespace
checks passed.

Run: 2027-01-01 13:00

## Publication record

Starting commit `93af9e1920b1d5e93b4be89e2a48baa0af7ecb71`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2027-01-01-m13-figure-two` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2027-01-01-m13-figure-two?expand=1).

- Added `paper/figure-two.md`
- Added `reports/2027-01-01_torkel_m13-figure-two.md`
- Added `scripts/m13_figure_two.jl`
- Added `scripts/m13_figure_two_inputs.jl`
- Added `scripts/m13_figure_two_svg.jl`
- Added `test/m13_figure_two.jl`
- Edited `test/m13_paired_regional_refits.jl`
