# Figure 4. Recovery of known climate effects and outbreak counts

[Figure plan](main.tex) · [Renderer](../scripts/m12_figure_four.jl) · [Simulation scenarios](../src/synthetic_transmission.jl)

Run from the repository root. Julia draws the vector figure using the project
environment. The last command uses librsvg to make a PDF for inspection.

```sh
out=$(mktemp -d)
julia --startup-file=no --project=. scripts/m12_figure_four.jl --mock "$out/mock"
rsvg-convert -f pdf -o "$out/figure-four.pdf" "$out/mock/figure-four.svg"
```

Keep the mock output in scratch. The example uses the study's equation for a
warm, humid peak and invents the fitted curves, errors and failures. The curves
and error summaries illustrate the layout independently. There are no fits or
surveillance data behind them. Each scenario has 20 mock datasets solely for
the display. The SVG and the summary CSV both identify mock data.

## Caption for the mock figure

**Figure 4. Recovery of known climate effects by a neural network and four
simple formulas (mock data).** A shows the true (dashed) and fitted (solid)
transmission multipliers for an example with a peak in warm, humid weather.
Temperature and specific humidity rise together, each measured in standard
deviations from its mean. A multiplier of one means unchanged transmission
relative to the joint mean weather. Gaps indicate unavailable values.
T×H denotes the product of standardised temperature and specific humidity.

B and C illustrate comparisons across 47 Japanese prefectures and ten US
regions in 2013–2017. B compares root mean square errors in the centred
daily log climate effect. We use the same days for the true and fitted
effects, giving equal weight to each location and to each day within a
location. C compares the number of outbreaks per seasonal year in the
expected surveillance series from the generating and fitted models. We
average absolute differences in counts over the same location-years for
all models. Each location’s seasonal years start in its quietest week,
determined from that dataset’s simulated reports.

Within each dataset we subtract the formula’s error from the network’s
error. Negative values favour the network. Dots show the median difference
and lines span the 2.5th to 97.5th percentiles across paired datasets.
These intervals describe variation between datasets. A single pair gives
a dot alone.
The numbers give the median errors for the network (N) and formula (F)
on the same pairs, followed by the number of pairs. Failed or absent fits
are counted separately for each model. An unavailable outbreak count can
remove a count comparison while leaving the climate comparison intact.

## Draw from prepared summaries

Supply the following three files in a single directory. For an example of the
format, see `$out/mock/inputs` from the command above. Use a fresh destination.

```sh
julia --startup-file=no --project=. scripts/m12_figure_four.jl "$SUMMARY_DIR" "$out/figure-four"
```

- **`plan.toml`** gives the Boolean `mock`, the `example_id` for panel A and
  a `[replicates]` table with a positive planned total for each of the eight
  [transmission scenarios](../src/synthetic_transmission.jl). The renderer
  uses the constant-reporting evaluation IDs numbered from one to that total.
  Do not set the totals from the number of successful fits. Calibration,
  smoothing and reporting variants have separate IDs and are excluded.
- **`errors.csv`** has columns
  `simulation_id,model,status,effect_rmse,count_mae`. Supply one row per
  planned dataset and model. Use `network`, `linear`, `linear_interaction`,
  `quadratic` and `quadratic_interaction`. Use `failed` with both errors blank
  for an unusable fit. Missing rows also count as failed. An `ok` row needs a
  finite non-negative climate error. Leave its count error blank if counts
  are unavailable. Zero is a measured error.
- **`multipliers.csv`** has columns
  `simulation_id,joint_sd,truth,network,linear,linear_interaction,quadratic,quadratic_interaction`.
  Use one `warm_humid_peak` dataset matching `example_id`. Supply increasing
  common standardised weather coordinates and positive multipliers. Divide
  each curve by its own value at zero. Include that coordinate. Leave gaps
  where the weather conditions lack support and leave the whole estimate
  blank for a failed fit. Identify the example, weather reference and
  coverage rule in the result caption.

The producer must calculate the errors on common days and location-years
within a dataset. Centre each daily log effect over the same reference days,
weighting locations equally and days equally within each location. Use those
weights for the mean squared difference before taking its square root.
Compare counts in the generating and fitted expected series using the same
[seasonal years from the simulated reports](../notes/decisions.md#counting-outbreaks-30-december-2026).
Average the absolute count differences over the common location-years.
The renderer consumes those errors and does no outbreak counting.

`paired-errors.csv` records the plotted summaries at full precision. A formula
failure affects only its own comparisons. A network failure affects all four.
With no pair the medians and percentiles are blank. Differences are calculated
before taking quantiles, so the dot need not equal the difference of the two
printed medians. The renderer uses Julia's interpolated sample quantiles
and leaves interval endpoints blank for a single pair. These display
choices are provisional until the Methods are approved.
