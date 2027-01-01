# Figure 2. Climate effects and fitted surveillance

The [Figure 2 command](../scripts/m13_figure_two.jl) compares the four-unit
shared network with a monotonic network, a network with a fitted input for
each location and a shared network with eight units. Choose one prefecture
and one US region to display. All retained locations contribute to the
shared estimates and weather coverage.

## Draw the mock figure

From a checkout with the fitting environment installed, run

```sh
out=$(mktemp -d)
julia --startup-file=no --project=environments/pilot-profile \
  test/m13_figure_two.jl "$out/example"
rsvg-convert -f pdf -o "$out/figure-two.pdf" "$out/example/figure/figure-two.svg"
```

The [test](../test/m13_figure_two.jl) uses the four-location
[simulation fixture](../test/m12_panel_fixture.jl), fixed example
coefficients, invented likelihoods and constructed refit records. No
optimisation takes place. The plot tests the calculations and layout.
The intervals give no evidence about the precision of a fitted response.

## Supply study fits after Methods approval

Use the original 2013–2017 bundle and the [paired regional refits](figure-two-three-refits.md).
The command reads their `run.toml` and individual draw files. It checks the
input files against the refit record before decoding the coefficients.

Save the original estimates separately. The following Julia code illustrates
the inputs at the point where the fitting analysis has saved its results.
Here `main` has the format of `R.refit_draw` with unit weights on every
eligible week. `larger` is one `R.refit_candidate` record for the eight-unit
free network. The last two arguments are vectors of individual
`R.refit_candidate` records, one per attempted unsmoothed start for each
main network. Use the same unweighted panel in each case. Include failures.
The single best solution across starts cannot supply the grey curves.

```julia
using TOML
include("scripts/m13_figure_two.jl")
R = FigureTwo.R
run = TOML.parsefile(joinpath(refits, "run.toml"))
original = FigureTwo.original_record(run, main, larger, shared_starts, local_starts)
R.write_refit_record("originals.toml", original)
```

For example, the following displays Fukuoka and HHS Region 4.

```sh
julia --startup-file=no --project=environments/pilot-profile \
  scripts/m13_figure_two.jl "$M9_BUNDLE" originals.toml "$REFITS" JP-40 hhs4 "$OUTPUT"
```

The command writes `figure-two.svg`, a run record and five tables.

- `climate.csv` contains multipliers in occupied 2 °C by 1 g/kg cells.
  The coordinates give the lower edges. We average log effects over member
  days in each cell using the training weights. Each location has equal
  total weight and each day within it has equal weight. States and DC
  contribute their daily population shares.
- `weekly.csv` gives the midpoints of eligible native weeks, surveillance
  in cases per sentinel site or the proportion of PCR tests positive,
  fitted means and the geometric mean of the daily climate multipliers.
  The lower and upper limits describe uncertainty in the estimated mean,
  excluding new observation noise. Missing weeks break lines and bands.
- `unsmoothed.csv` gives each qualifying start within 1.92 units of the
  best unpenalised surveillance log likelihood for its model on the
  original weeks. Each start has its own line. Agreement among the
  solutions found does not establish that the response is uniquely determined.
- `humidity-location-support.csv` records how often each location experienced
  both humidity levels in the same years, following the
  [fixed-temperature rule](../scripts/m12_humidity_contrast_support.jl).
- `humidity-contrasts.csv` gives the percentage change, bounds and counts
  of usable and planned refits. A shared estimate needs at least one
  qualifying location. A local estimate needs coverage in that location.
  All qualifying local increments are exported. The plot displays the
  selected pair. For each fit we evaluate the log effect at both endpoints
  on its training scale and compute `100 * expm1(higher - lower)` before
  taking percentiles. The same fit supplies both endpoints.

For each model separately, use the 2.5th and 97.5th percentiles of the
finite estimates from qualifying refits, using the inverse empirical
distribution. The monotonic direction is selected anew within each draw.
A partial draw contributes each available model. Missing files and failed
fits stay in the planned count. With fewer than two usable values, leave
both bounds blank. The eight-unit comparison has no scheduled block refits.

## Caption for the mock figure

**Climate effects and weekly surveillance in four simulated locations in
Japan and the US, 2013–2017.** All estimates are illustrative. **A** shows
how weather changes reproduction potential before susceptible depletion.
A multiplier of one corresponds to the geometric mean over the training
weather, using a zero location input for the local network. Blank cells
contain no observed weather. **B** and **C** show weekly multipliers for
the shared and local networks in one prefecture and one US region.
Grey curves show unsmoothed estimates with similar likelihoods on the
original weeks. The dashed curve in B shows the larger network. **D**
compares weekly reports (points) with model expectations (lines).
**E** shows changes for adjacent humidity levels at fixed temperatures.
Each endpoint must occur for at least seven population-weighted days in
each of at least three common years in the same location. Symbols are
offset around each increment’s midpoint. Shading in B–D and bars in E
show pointwise 95% intervals from mock refits representing resampling of
13-week blocks within groups of neighbouring locations. A bar without a
symbol in E means that only the resampled estimates were available. The
eight-unit network has no interval. The counts give usable and planned
refits.
