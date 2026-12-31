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

### Observed outbreak-count map

Use the staged empirical M9 bundle from 29 December 2026 at 11:00
for `M9_BUNDLE`. Set `BOUNDARIES` to the directory with the staged
geoBoundaries Japan and US files, and set `RUN_DIR` to a new scratch
directory. The map requires R with `jsonlite` and GDAL's `ogr2ogr` with
SQLite spatial functions.

```sh
julia --startup-file=no --project=. scripts/observed_outbreaks.jl "$M9_BUNDLE" "$RUN_DIR" --provisional
Rscript paper/plot-observed-outbreak-map.R "$RUN_DIR/annual-outbreaks.csv" \
  "$BOUNDARIES/jpn-adm1.geojson" "$BOUNDARIES/usa-adm1.geojson" \
  "$M9_BUNDLE/hhs_members.csv" "$RUN_DIR/observed-outbreak-map.pdf"
```

Use `--provisional` when reproducing the committed Figure 1A. Its map
shades each prefecture and HHS region by how often it had exactly two
qualifying peaks in 2014–2016 under the earlier rule. Follow the
[seasonal-year export command](../scripts/README.md#export-reported-outbreaks-by-seasonal-year)
to prepare counts under the adopted rule for the updated figure.
