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
The three vector figures in [figures](figures/) are sufficient to build the
PDF. Generating figures from the source data is a separate step.

## Reproduce the figures

The surveillance panels include complete native weeks within 2013–2017.

- Japan uses the 47 prefectures' paediatric sentinel case counts from the
  Infectious Diseases Weekly Report tables compiled by Park et al. The
  figure uses the publication's companion data, which can differ from
  the final annual tables used in the pilot.
  [Paper](https://doi.org/10.1038/s41467-025-66184-y) · [Companion data](https://github.com/parksw3/perturbation/blob/30792e9e2b7d689139b2d4d0bc9b9c8fa9be4d21/data/japan_rsv.csv)
- The United States uses CDC's reported PCR positives divided by reported PCR
  tests, by week and HHS region. The download requests PCR records through
  2017. The series reflect the full regions as reported by CDC.
  [NREVSS public-use dataset](https://data.cdc.gov/d/52kb-ccu2)

Stage the two surveillance extracts into a scratch directory with Python
3.11 or later.

```sh
python3 -B python/stage_first_paper_surveillance.py "$INPUT_DIR"
```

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

Draw the figures with base R.

```sh
Rscript paper/plot-figures.R paper/figures "$RESPONSE_CSV" \
  "$INPUT_DIR/jp-figure-2013-2017.csv" \
  "$INPUT_DIR/us-figure-2013-2017.csv"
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

The panel for Figure 1 shades each prefecture and HHS region by how often
it had exactly two qualifying peaks in 2014–2016. The map groups states by
US Department of Health and Human Services (HHS) region using the staged
membership. The PCR series uses the regions as reported by CDC. Each
location contributes all three years. The observation series are weekly reported cases per
sentinel site in Japan and PCR test positivity in the US. The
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
