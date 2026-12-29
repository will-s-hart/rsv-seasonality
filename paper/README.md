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
