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

[Figure 4](figure-four.md) compares the network and simple formulas on mock
data and describes how to supply simulation summaries.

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

Figure 1B shows Fukuoka, Okinawa and HHS Regions 8 and 9. The study-wide
weekly series are in Figures S1 and S2. The renderer uses the baseline
outbreak export to mark seasonal boundaries and qualifying peaks in Figure 1B.
The plotting commands are below.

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

Supply `RESPONSE_CSV` as the fourth argument to `plot-figures.R` to also
draw the preliminary climate panel using the outbreak export below.

```sh
Rscript paper/plot-figures.R paper/figures "$M9_BUNDLE" "$RUN_DIR/25-25" "$RESPONSE_CSV"
```

### Preliminary regional fit

To recreate the fits in Figure S3, use the same 2013–2017 empirical bundle
as the surveillance panels. The command uses the merged regional fitter
in this checkout. Run it from the repository root with the
`environments/pilot-profile` environment instantiated and a new `FIT_DIR`.

```sh
julia --startup-file=no --project=environments/pilot-profile --threads=4 \
  scripts/fit-preliminary-regional.jl "$M9_BUNDLE" "$FIT_DIR"
```

The script selects Hokkaido, Okinawa and HHS Regions 1 and 5 and fixes
mean immunity duration at 300 days. It fits the network on 2013–2016
at each of four smoothing strengths (0, 1, 10 and 100), chooses the
strength with the highest total log predictive probability on complete
2017 weeks, and refits on 2013–2017. A tie favours the smaller strength.
Smoothing for the main study is planned on separate simulated datasets
with pooled scores.

The full-period fits include the selected strength and strengths 10 and 100.
The script records the tuning scores and optimisation diagnostics and
saves the matched weekly series. Figure S3 uses strength 100 for the
preliminary illustration. The dashed line shows the fit without smoothing,
which gave the best pooled 2017 log predictive score and estimated
biologically implausible weekly changes in the climate multiplier. Use
`--figure "$FIT_DIR"` in place of `"$M9_BUNDLE" "$FIT_DIR"` in the
command above to redraw the comparison from the saved series.

```sh
rsvg-convert --format pdf --output paper/figures/preliminary-regional-fit.pdf \
  "$FIT_DIR/comparison.svg"
```

### Fitted climate effects and altered outbreaks

[Figures 2 and 3](figures-two-three.md) give the commands and input formats for
the standalone climate-response and outbreak-timing figures.

### Observed outbreaks

Use the staged empirical bundle above as `M9_BUNDLE`. Set `BOUNDARIES`
to the directory with the staged geoBoundaries Japan and US files and
set `RUN_DIR` to a fresh scratch directory. Run from the repository root.
The map requires R with `jsonlite` and GDAL's `ogr2ogr` with SQLite spatial
functions. The surveillance plots use base R.

```sh
mkdir -p "$RUN_DIR"
julia --startup-file=no --project=. scripts/observed_outbreaks.jl "$M9_BUNDLE" "$RUN_DIR/25-25"
Rscript paper/plot-observed-outbreak-map.R "$RUN_DIR/25-25/annual-outbreaks.csv" \
  "$BOUNDARIES/jpn-adm1.geojson" "$BOUNDARIES/usa-adm1.geojson" \
  "$M9_BUNDLE/hhs_members.csv" paper/figures/observed-outbreak-map.pdf
Rscript paper/plot-figures.R paper/figures "$M9_BUNDLE" "$RUN_DIR/25-25"
```

The map shades each prefecture and HHS region by the number of seasonal
years with two or more qualifying outbreaks. Each location contributes
four complete seasons, labelled by their starting years (2013–2016).
The date of the first native week of each seasonal year comes from
that location's reports.

For the supplement, rerun with each pair of minimum relative peak
height and minimum drop in percent. Both baseline thresholds are 25%.
All runs keep the same seasonal years because the start depends only
on average smoothed activity by native reporting week.

```sh
for pair in 20-25 33-25 25-33 25-50; do
  julia --startup-file=no --project=. scripts/observed_outbreaks.jl \
    "$M9_BUNDLE" "$RUN_DIR/$pair" "${pair%-*}" "${pair#*-}"
done
```

Tabulate `outbreak_count` by country in `annual-outbreaks.csv` and count
locations with at least two outbreaks in at least three seasonal years.
For the seven prefectures meeting that criterion at 25% and 25%, use
`peaks.csv` to summarize the month of first and second peaks and the gap
in weeks between adjacent peaks within each seasonal year.
[Export fields](../scripts/README.md#export-reported-outbreaks-by-seasonal-year)
