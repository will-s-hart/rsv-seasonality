# Figure 2. How the climate effect varies over observed weather

The [Julia renderer](../scripts/m13_figure_two.jl) uses the
[Figures 2 and 3 tables](figures-two-three.md#supply-summaries-from-the-main-analysis)
and weekly climate effects. Run from the repository root.

```sh
out=$(mktemp -d)
julia --startup-file=no --project=. test/m13_figure_two.jl "$out/mock"
rsvg-convert -f pdf -o "$out/figure-two.pdf" "$out/mock/figure-two.svg"
```

## Caption for the layout example

**Figure 2. Shared and location-specific climate effects and weekly
surveillance in Japan and the US (mock data).** All values are invented.
A and B compare the shared and monotonic networks over the joint weather
conditions represented in 2013–2017. Each cell covers 2 °C by 1 g/kg.
Darker shading means a larger transmission multiplier. White cells have
no weather observations. One denotes the geometric mean over training
weather, weighting locations equally and states by daily population
within US regions. The location-specific model uses its zero-input reference.

C–F show weekly geometric mean multipliers along the weather experienced
in Fukuoka and US Region 4 in 2015. In C and D, the solid line shows
the shared network, dashes the monotonic network and dots the larger
network. In E and F, the solid line shows the location-specific estimate
and dashes repeat the shared estimate. Shading spans the pointwise 2.5th
and 97.5th percentiles of paired refits to resampled blocks of weeks for
the solid curve. Thin grey lines show individual unsmoothed fits within
1.92 log-likelihood units of the best qualifying unsmoothed fit for that
model. These lines show how different estimates can fit almost equally well.

G and H compare weekly reports (points) with the shared model’s expected
surveillance (line) in those locations and years. Gaps show unavailable
weeks. I shows the shared estimate of the percentage change in transmission
for a 1 g/kg rise in specific humidity at each fixed temperature. Both
endpoints must recur in the same location in at least three years.
The example leaves 25 °C blank to illustrate insufficient coverage.

## Supply results

Use a fresh directory. Supply `locations.csv`, `weekly.csv` (reported and
fitted), `climate.csv` (Shared network and Monotonic network on identical
cells) and `humidity-contrasts.csv` (Shared network). Keep the study-wide
weather reference when plotting a subset. The [input functions](../scripts/m13_figure_two_inputs.jl)
provide these tables from the retained panel and selected fits.

- `FigureTwo.write_weather(dir, weather, surfaces)` takes the result of
  `FigureTwo.M12HumidityContrastSupport.location_weather(bundle_path)`
  restricted to the fitted locations. Give it a named tuple of `shared`
  and `monotonic` functions made with `FigureTwo.physical_surface(network,
  result.fit.weights, result.reference)`. Use only the selected direction
  after both directions qualify. The cell average applies the surface to
  state weather before weighting log effects. Increments use the
  [recurring weather rule](../scripts/m12_humidity_contrast_support.jl).
- `midpoints = FigureTwo.write_surveillance(dir, locations, panel, shared)`
  takes the fitted locations, the fitting panel and the shared result from
  `m10_fit`. It returns native week midpoints, including unobserved weeks.
- `FigureTwo.write_responses(dir, eligible_weeks, midpoints, estimates,
  candidates, draws)` writes `responses.csv` and `starts.csv`. Supply the
  full panel’s eligible (location, week start) keys and the requested
  (location, week midpoint) keys. Use the [fit record format](../scripts/m12_climate_fit_agreement.jl)
  with unpenalised weekly log likelihoods and
  `centred_log_effect = FigureTwo.fitted_days(result, panel)`.
  The estimates have fields `shared`, `monotonic`, `varying` and `larger`
  (eight units). Candidates lists unsmoothed starts separately for
  `shared` and `varying`. Each draw pairs the shared and varying refits
  to the same blocks. Pass `missing` for a failure. Both refits must qualify
  and cover all seven days. The table records the paired denominator
  by week. Fewer than two pairs leave the interval blank. Check the
  incomplete-score and higher-likelihood flags in `starts.csv` before
  interpreting the grey lines. Agreement alone cannot establish that the
  data determine the curve.

Pass the displayed prefecture, US region, calendar year and short source
label explicitly. Repeat for other locations or years using the same tables.
Replace the mock caption and give the actual denominators when reporting fits.

```sh
julia --startup-file=no --project=. scripts/m13_figure_two.jl \
  "$SUMMARY" "$out/figure-two.svg" "$PREFECTURE" "$REGION" "$YEAR" "$LABEL"
```
