# RSV paper

[main.tex](main.tex) is the manuscript source. It uses Elsevier's
`elsarticle` preprint class and the author–year reference style used by
*Epidemics*. [Journal instructions](https://www.sciencedirect.com/journal/epidemics/publish/guide-for-authors)

## Build the PDF

Install Latexmk, the Elsevier article class and Latin Modern fonts. On
Ubuntu, use the packages `latexmk`, `texlive-latex-recommended`,
`texlive-publishers` and `lmodern`. Run this from the repository root.

```sh
(cd paper && latexmk -pdf -interaction=nonstopmode -halt-on-error -outdir=build main.tex)
```

The output is `paper/build/main.pdf`. The Paper PDF workflow builds it on
pull requests that change `paper/` and attaches it as the `rsv-paper` artifact.
The committed vector figures in [figures](figures/) are sufficient to
build the PDF. Generating figures from the source data is a separate step.

## Reproduce the figures

### Weekly surveillance panels

Set `M9_BUNDLE` to the full empirical bundle staged on 29 December 2026
at 11:00 London time (`inputs/m9-bundle-full-20261229-1100` in the
project's private artifact index). The renderer uses `weekly.csv` and
`locations.csv` from this bundle. [Staged bundle](https://github.com/will-s-hart/rsv-seasonality/pull/690)

For Japan, divide weekly reported RSV cases by the number of paediatric
sentinel sites. Both are from the final annual Infectious Diseases
Weekly Report tables. For the US, divide reported RSV PCR positives by
reported tests and express the result as a percentage. The series use the
HHS regions as reported by CDC. These are the same rates used for the
outbreak count, with US positivity expressed as a percentage in the plots.
Points mark the midpoints of native weeks that fall entirely within
2013–2017. [Japanese annual tables](https://id-info.jihs.go.jp/surveillance/idwr/annual/2024/archive/index.html) · [CDC surveillance](https://data.cdc.gov/d/52kb-ccu2)

Run from the repository root with base R. This draws Figure 1B for
Mie, Okinawa and HHS Regions 2 and 8, plus the full series for all
57 locations in Figures S1 and S2. Figure 1A uses the committed map.

```sh
Rscript paper/plot-figures.R paper/figures "$M9_BUNDLE"
(cd paper && latexmk -pdf -interaction=nonstopmode -halt-on-error -outdir=build main.tex)
```

### Preliminary climate response

The preliminary climate figure uses the saved, zero-lag shared neural
estimate with four hidden units and an L2 penalty of 0.1, fitted to the
four pilot locations in 2013–2016. Use the saved daily response CSV
from the training-weather comparison as `RESPONSE_CSV`. To recreate
that export from the corresponding saved fit and pinned pilot weather,
run [the fitted response exporter](../scripts/pilot_fitted_weather_response.jl)
and set `RESPONSE_CSV` to `$RESPONSE_DIR/weather-response.csv`.
[Training-weather comparison](https://github.com/will-s-hart/rsv-seasonality/pull/552) · [Response export](https://github.com/will-s-hart/rsv-seasonality/commit/2aee0a7a0bc2907824e39d32cca2d8ce52c6861f)

```sh
julia --startup-file=no --project=environments/pilot-profile \
  scripts/pilot_fitted_weather_response.jl \
  "$FIT_DIR" "$REGIONAL_WEATHER_CSV" "$RESPONSE_DIR"
```

Supply `RESPONSE_CSV` to also draw the preliminary climate panel.

```sh
Rscript paper/plot-figures.R paper/figures "$M9_BUNDLE" "$RESPONSE_CSV"
```

### Preliminary regional fit

The temporal tuning check reproduced the parameters and curves of the
original fit. To redraw the figure, set `FIT_DIR` to the saved fit indexed
under **Preliminary four-location regional fit, 30 December 2026, 09:00
London**. The tuning record is indexed under **Preliminary four-location
regional fit with selected smoothing, 30 December 2026, 21:00 London**.

To recreate the fit, use the same 2013–2017 empirical bundle as the
surveillance panels. Set `FITTER_DIR` to a checkout of the
[regional fitting revision](https://github.com/will-s-hart/rsv-seasonality/tree/86164a59469d295ef8e08659c766e54ac32477d7)
with its `environments/pilot-profile` environment instantiated. Run the
command from the paper checkout with a new `FIT_DIR`.

```sh
julia --startup-file=no --project="$FITTER_DIR/environments/pilot-profile" --threads=4 \
  scripts/fit-preliminary-regional.jl "$FITTER_DIR" "$M9_BUNDLE" "$FIT_DIR"
```

The script selects Hokkaido, Okinawa and HHS Regions 1 and 5. For this
four-location temporal tuning check, it fits the network on 2013–2016
at each of four smoothing strengths (0, 1, 10 and 100), chooses the
strength with the highest total log predictive probability on complete
2017 weeks, and refits on 2013–2017. A tie favours the smaller strength.
Smoothing for the main study is planned on separate simulated datasets
with pooled scores. The run record gives the tuning scores and
optimisation diagnostics. On convergence the script writes fitted
weekly series and `preliminary.svg`.

Convert the saved SVG to PDF with larger labels for print. The page height
leaves the figure notes to the manuscript caption.

```sh
rsvg-convert --format pdf --stylesheet paper/preliminary-regional-fit.css \
  --page-width 1120px --page-height 766px \
  --output paper/figures/preliminary-regional-fit.pdf "$FIT_DIR/preliminary.svg"
```

### Observed outbreak-count map

Use the staged empirical M9 bundle from 29 December 2026 at 11:00
for `M9_BUNDLE`. Set `BOUNDARIES` to the directory with the staged
geoBoundaries Japan and US files, and set `RUN_DIR` to a new scratch
directory. The map requires R with `jsonlite` and GDAL's `ogr2ogr` with
SQLite spatial functions.

```sh
julia --startup-file=no --project=. scripts/observed_outbreaks.jl "$M9_BUNDLE" "$RUN_DIR"
Rscript paper/plot-observed-outbreak-map.R "$RUN_DIR/annual-outbreaks.csv" \
  "$BOUNDARIES/jpn-adm1.geojson" "$BOUNDARIES/usa-adm1.geojson" \
  "$M9_BUNDLE/hhs_members.csv" "$RUN_DIR/observed-outbreak-map.pdf"
```

Figure 1A shades each prefecture and HHS region by how often
it had exactly two qualifying peaks in 2014–2016. The map groups states by
US Department of Health and Human Services (HHS) region using the staged
membership. Each location contributes all three years. The
[provisional rule](../notes/modelling-methodology.md#weekly-outbreak-counts)
uses a centred three-week mean. A peak requires a drop of at least 25%
within eight weeks on each side, and retained peaks are at least eight
weeks apart. The native reporting week midpoint sets the date and year.
An annual count requires 16 weeks of context on each side. The staged
series lack that context for 2013 and 2017. Small fluctuations can qualify
under this rule when activity is low.

`annual-outbreaks.csv` has one row per location and year from 2013
through 2017. A blank count indicates unavailable coverage. A count of
zero indicates a complete year with no qualifying peaks. Within a year
with a known count, blank dates indicate absent peaks. The height ratio
uses the first two peaks in date order and is blank where it cannot be
calculated. `peaks.csv` lists every qualifying peak from countable years,
so years with three or more peaks retain all dates and smoothed heights.
US heights are fractions. `run.toml` records the staged input digests and
the settings.
