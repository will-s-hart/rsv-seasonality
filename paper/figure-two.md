# Figure 2. Climate effects and fitted RSV outbreaks

The [exporter](../scripts/m13_figure_two.jl) draws the estimated effect of
weather alongside the weekly surveillance that the model aims to explain.
The [outbreak tables](figure-two-outbreak-counts.md) compare counts on
seasons defined from the reports. The [earlier worked simulation](figures-two-three.md)
compares a fit with the known generating effect.

## Draw the figure

Use the [paired refit format](figure-two-three-refits.md). The main fits
and the study refits await Methods approval. To exercise the export on
synthetic reports and constructed parameter vectors, run the following
from the repository root.

```sh
out=$(mktemp -d)
julia --startup-file=no --project=environments/pilot-profile \
  test/m13_figure_two.jl "$out/example"
rsvg-convert -f pdf -o "$out/example.pdf" "$out/example/figure/figure-two.svg"
rsvg-convert -f pdf -o "$out/bands.pdf" "$out/example/bands/figure-two.svg"
```

The second example removes the original shared and local estimates and
keeps the same resampled fits. The parameters, likelihoods and fit
statuses in both examples are artificial. Neither example estimates
the strength of a climate effect.

For saved fits, supply a 2013–2017 bundle, the original fit directory,
the paired refit directory, a new output directory and one location ID
from each country. Choose the two locations before comparing curves.

```sh
julia --startup-file=no --project=environments/pilot-profile \
  scripts/m13_figure_two.jl "$BUNDLE" "$ORIGINAL" "$PAIRED" "$OUTPUT" \
  "$PREFECTURE" "$HHS_REGION" "$WIDER" "$UNSMOOTHED"
```

- Each directory has a regional `run.toml` for the same bundle. The
  original four-unit fit and optional eight-unit fit each have a
  `fit.toml` with the fields of a regional draw and all week weights one.
  Supply the selected fit for each network. Retain failed fits with their
  status. The original four-unit fits and paired refits must use the same
  smoothing strengths, network coefficient penalty and location input
  penalty. Both must estimate the duration of immunity with the same
  prior median and log standard deviation.
- The paired directory has `draws/draw-NNN.toml` for each completed draw.
  The number planned comes from `settings.draws`. An absent draw reduces
  the number available for every network. A failed fit affects only the
  series that require it. Both monotonic directions must qualify. Each
  draw uses its own selected direction.
- The optional unsmoothed directory uses the same numbered files, one per
  start, with all week weights one and smoothing zero. Each main network
  has its own best unpenalised surveillance log likelihood among usable
  starts. The grey lines include starts within 1.92 of that value.
  Agreement among them cannot establish that the data determine the curve.
  Omit either optional directory with `-`.

## Reading the figure

**Estimated effects of climate on reproduction potential and fitted weekly
RSV surveillance in Japan and the US, 2013–2017.** Reproduction potential
describes transmission before depletion of susceptible individuals.

**A** shows the percentage change for a 1 g/kg increase in specific
humidity at each indicated temperature. Circles show the shared network
and squares the monotonic network. Each comparison needs seven equivalent
days near each endpoint in each of at least three common years in one
location. Days count within 1 °C and 0.5 g/kg, with lower boundaries
included and upper boundaries excluded. States contribute their daily
population shares. Blank positions lack an available comparison.

**B** compares the shared and monotonic multipliers on the weather that
occurred each week. **C** allows the response to vary by location.
A multiplier of one corresponds to the mean log effect over the training
weather, with equal weight per location and equal weight per day within
location. The local model uses the reference at zero location input.
The weekly multiplier is the geometric mean of the daily multipliers.
US regions average log effects over states by daily population.
Dotted lines show the corresponding eight-unit network where available.
Grey lines show unsmoothed fits with similar likelihoods on the original
weeks.

**D** compares weekly reports (points) with the shared and monotonic fits
(lines). Japan reports cases per sentinel site and the US reports PCR
test positivity. Dates mark the middle of each native week. Missing
weeks interrupt the lines and shading.

Bars in A and shaded bands in B–D span the pointwise 2.5th and 97.5th
empirical percentiles across usable refits to resampled 13-week blocks.
For each percentile, multiply its probability by the number of usable
refits and round up to the next whole rank if needed. With 40 usable
refits the bounds are the first and 39th values in ascending order.
Bands refer to the shared network in B and D and the local network in C.
An interval can stand alone when the original fit is unavailable.
Intervals describe fitted expectations and climate effects. They exclude
the extra variation in a new report.

## Tables

- `weekly.csv` gives every eligible week for every fitted location and
  network, with the original estimate, bounds and usable and planned
  refit counts. US activity is a proportion in the file.
- `humidity-contrasts.csv` gives the percentage change calculated within
  each fit before taking percentiles across refits. For local networks
  the location itself must support the increment.
  `humidity-location-support.csv` gives the number of qualifying years
  even where no increment qualifies.
- `similar.csv` gives the weekly multipliers, start indices and
  unpenalised log likelihoods for the grey curves. `run.toml` records
  the inputs and absent draw numbers. Empty numeric cells indicate
  unavailable estimates. The larger networks have no planned refits.
