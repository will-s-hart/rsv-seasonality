**Ready for review**
Replaces #770

# Keep Figure 2 uncertainty bands when original estimates are missing

**The shared and local intervals stayed visible when both original
estimates were missing.** In the [synthetic previews](../paper/figure-two.md),
the gap in US reporting splits each band. The constructed curves miss
several peaks in the simulated reports.

This replacement starts from `main` at `be01be4`. It keeps the
[geographic date lookup](../test/m13_geographic_climate_refits.jl)
from [#771](https://github.com/will-s-hart/rsv-seasonality/pull/771),
resolving the conflict identified in the
[review of #770](https://github.com/will-s-hart/rsv-seasonality/pull/770).
The [Figure 2 exporter](../scripts/m13_figure_two.jl), caption and tests
come from the reviewed revision `997f5ef`. The exporter requires the
original and paired fits to agree on smoothing, network and location
input penalties, and the estimation and prior for immunity. With 40
usable refits the empirical 95% interval spans ranks 1 to 39. With 80
it spans ranks 2 to 78.

## Synthetic check

At 25 °C, only HHS Region 1 supported the change from 10 to 11 g/kg
of specific humidity. The table gives percentage changes in reproduction
potential. Removing the shared and local point estimates left all three
intervals unchanged.

| Network | Original estimate | 95% interval | Usable refits out of six |
| --- | ---: | ---: | ---: |
| Shared | +2.52% | +1.91% to +3.14% | 5 |
| Local, HHS Region 1 | +2.02% | +1.53% to +2.51% | 4 |
| Monotonic | −1.59% | −2.43% to +0.93% | 4 |

One draw was absent. A local fit and one monotonic direction failed in
different draws. The [test](../test/m13_figure_two.jl) constructs the
coefficients, likelihoods and fit statuses. These intervals check the
display and give no evidence for the sign or precision of a climate
effect.

This advances [M13 item 1](https://github.com/will-s-hart/rsv-seasonality/issues/663),
uncertainty in how transmission depends on climate (part B). It stops
at the Figure 2 revision. Main fits await Methods approval. I used no
empirical cases or 2018–2019 outcomes.

## Reproduce

```sh
out=$(mktemp -d)
julia --startup-file=no --project=environments/pilot-profile \
  test/m13_figure_two.jl "$out/example"
for k in figure bands; do
  rsvg-convert -f pdf -o "$out/$k.pdf" "$out/example/$k/figure-two.svg"
  grep ',25,10,11,' "$out/example/$k/humidity-contrasts.csv"
done
make check
OPENBLAS_NUM_THREADS=1 make -j3 test-profile
make docs PYTHON='python3 -B'
```

I inspected both rendered previews. All 170 focused checks passed on
Julia 1.13.5 in a disposable copy. The package and fitting suites passed,
including 86 geographic refit checks and 479 paired regional refit checks.
Documentation and Git whitespace checks passed.

Run: 2027-01-02 17:00

## Publication record

Starting commit `be01be4ecbd0837b44673489f2eca4b835e32195`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2027-01-02-m13-figure-two-integration` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2027-01-02-m13-figure-two-integration?expand=1).

- Added `paper/figure-two.md`
- Added `reports/2027-01-02_torkel_m13-figure-two-integration.md`
- Added `scripts/m13_figure_two.jl`
- Added `scripts/m13_figure_two_inputs.jl`
- Added `scripts/m13_figure_two_svg.jl`
- Added `test/m13_figure_two.jl`
- Edited `test/m13_paired_regional_refits.jl`
