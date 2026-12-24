# Draft figures for the four-location RSV pilot

The main sequence follows the frozen design through weather coverage, temporal prediction, its registered secondary comparisons and same-country transfer. The fitted weather terms describe model-dependent associations with daily reproduction potential. Behavioural and biological mechanisms remain unresolved. [Pilot design](../modelling-methodology.md) · [Frozen evaluation](../../reports/2026-12-22_will_m5_held_out_evaluation.md)

## Main figures

### Figure 1. Evaluation design

Hokkaido, Okinawa and US HHS Regions 1 and 5 contribute complete native surveillance weeks to the 2013–2016 fit, 2017 tuning and 2018–2019 evaluation. The temporal comparison uses all four locations for fitting and has 414 matched evaluation location-weeks. Each same-country fold fits the three retained locations and borrows the target-local parameters from the single donor in its own country. Both evaluations are retrospective and use realized weather and recorded surveillance exposure. The frozen predictions preceded the formal outcome release for scoring. Earlier source quality checks had included some observations from the evaluation years. [Design draft](https://github.com/will-s-hart/rsv-seasonality/pull/607) · [Freeze](../decisions.md#pilot-freeze) · [Evaluation access](pilot-evaluation-access.md)

### Figure 2. Observed weather and fitted shared responses

Panels A–B count training location-days in Japan and the US. The 2013–2016 weather occupies 133 temperature–specific-humidity cells, 87 with at least one location-day from each country. Each cell is 2 °C by 1 g/kg. Panels C–D use a common colour scale for the cell mean of the fit-centred contribution to log daily reproduction potential. They weight each observed location-day equally and leave unoccupied cells blank. The shared linear panel uses the frozen temporal fit. The four-unit shared neural panel (L2 penalty 0.1) uses the saved tuning-grid fit. Figure 4C scores a separate refit with the same width and penalty. Both surfaces are point estimates. Supplement A compares the signs of partial slopes and fitted changes between consecutive days on weather shared by both countries. [Support counts](https://github.com/will-s-hart/rsv-seasonality/pull/535) · [Response exports](https://github.com/will-s-hart/rsv-seasonality/pull/536) · [Weather figure draft](https://github.com/will-s-hart/rsv-seasonality/pull/549)

### Figure 3. Primary temporal comparison, 2018–2019

Points show the difference in summed weekly log predictive masses for zero-lag shared linear weather versus location-specific annual and semiannual harmonics, on identical native weeks within each location. Annual groups use the week midpoint. Two-year gains were +182.17 in Hokkaido, +11.18 in Okinawa, +139.26 in HHS Region 1 and +162.30 in HHS Region 5. All were positive, and Hokkaido and both US regions exceeded the descriptive reference of 6.14 log units per 52 weeks. This met the registered temporal rule for supporting the shared climate response. Okinawa fell below its reference and favoured harmonics in 2018 and linear weather in 2019. [Primary temporal draft](https://github.com/will-s-hart/rsv-seasonality/pull/613) · [Registered temporal rule](../decisions.md#freeze-addendum-20-december-2026)

Use separate log-score scales by surveillance stream throughout Figures 3–5. Japan scores sentinel case counts under site-offset NB2. The US scores PCR positives under a beta-binomial conditional on reported tests. Interpret differences within location and comparison.

### Figure 4. Registered temporal secondary comparisons

The panels use the same evaluation weeks as Figure 3. In A, both primary forecasts are scored at the harmonic model's dispersion and then at the linear model's dispersion, preserving each forecast's expected reports or PCR positivity. Gains narrow everywhere and Okinawa favours harmonics at both anchors. In B, actual-weather linear leads a separately refitted linear model driven by the 2013–2016 mean seasonal weather profile in both US regions and trails it in both Japanese locations. This compares two fitted recipes. In C, the separately fitted, pinned M5 four-unit shared neural model (L2 penalty 0.1) trails actual-weather linear over the combined two years at each location. The registered classification comes from Figure 3. [Secondary draft](https://github.com/will-s-hart/rsv-seasonality/pull/615) · [Pinned secondary fits](../../data/pilots/m5-secondaries/README.md)

### Figure 5. Same-country transfer with and without target calibration

Blind predictions inherit the donor's parameters. Calibration fits one multiplier per model and target using complete 2013–2016 target weeks. It scales expected reports in Japan or PCR odds in the US and holds dynamics, opening states and dispersion fixed. Linear weather leads harmonics on paired 2018–2019 weeks in two blind folds (Hokkaido and HHS Region 5) and all four calibrated folds. In HHS Region 1, the relative ranking reverses while both individual models score below their own blind predictions. Both cross-country directions were unavailable in either mode because the freeze supplied no target observation rule across the two surveillance streams. [Transfer draft](https://github.com/will-s-hart/rsv-seasonality/pull/614) · [Calibration records](../../data/pilots/m5-blind/README.md#same-country-calibration) · [Cross-country eligibility](../decisions.md#cross-country-observation-eligibility-m4-follow-up-17-december-2026)

## Render the main figures

Run from the repository root with Julia 1.12.7. Set `OUT` to a fresh absolute output directory and `WEATHER_EXPORTS` to the indexed **Training weather and saved responses** bundle from the 20 December 16:00 run. Figures 1 and 3–5 use repository metadata and published score summaries. Only Figure 2 requires project artifact access. The staged copies below restore the original filenames expected by its generator. All five commands write an editable SVG and a provenance record, and Figures 1 and 3–5 write draft captions. [Weather export recipe](../../scripts/README.md#shared-climate-response-and-training-weather-support-m6) · [M5 score reproduction](../../reports/2026-12-22_will_m5_held_out_evaluation.md#reproduce-the-scores)

```bash
set -eu
umask 077
mkdir "$OUT"

julia --startup-file=no --project=. scripts/pilot_evaluation_design_figure.jl \
  "$OUT/01-design"
julia --startup-file=no --project=. scripts/pilot_held_out_temporal_figure.jl \
  "$OUT/03-temporal"
julia --startup-file=no --project=. scripts/pilot_held_out_secondaries_figure.jl \
  "$OUT/04-secondaries"
julia --startup-file=no --project=. scripts/pilot_held_out_transfer_figure.jl \
  "$OUT/05-transfer"

mkdir -p "$OUT/weather-inputs"/{support,linear,shared-neural}
cp "$WEATHER_EXPORTS/training-weather-support.csv" "$OUT/weather-inputs/support/training_weather_support.csv"
cp "$WEATHER_EXPORTS/support-run.toml" "$OUT/weather-inputs/support/run.toml"
cp "$WEATHER_EXPORTS/linear-weather-response.csv" "$OUT/weather-inputs/linear/weather-response.csv"
cp "$WEATHER_EXPORTS/linear-run.toml" "$OUT/weather-inputs/linear/run.toml"
cp "$WEATHER_EXPORTS/shared-neural-weather-response.csv" "$OUT/weather-inputs/shared-neural/weather-response.csv"
cp "$WEATHER_EXPORTS/shared-neural-run.toml" "$OUT/weather-inputs/shared-neural/run.toml"
julia --startup-file=no --project=. scripts/pilot_primary_weather_figure.jl \
  "$OUT/weather-inputs/support" "$OUT/weather-inputs/linear" \
  "$OUT/weather-inputs/shared-neural" "$OUT/02-weather"
```

Regenerating the Figure 2 inputs requires the pinned regional weather CSV, the selected temporal linear fit and the saved four-unit M2 grid fit. Use the support and response export commands in their source PRs. [Regional weather receipt](../../data/README.md#pilot-release-receipt-index) · [Frozen linear fit pins](../../configs/frozen/README.md#select-the-fits-and-pin-blind-distributions) · [M2 grid](https://github.com/will-s-hart/rsv-seasonality/pull/408) · [Support export](https://github.com/will-s-hart/rsv-seasonality/pull/535) · [Response export](https://github.com/will-s-hart/rsv-seasonality/pull/536)

## Supplementary sequence

| Group | Figures and reading order |
| --- | --- |
| A. Weather coverage and shape | Follow Figure 2 with monthly weather terms and weather overlap, then the sign comparisons on shared weather. Partial slopes hold the other predictor fixed and use days in cells occupied by both countries. Consecutive-day changes allow both predictors to vary and require both days to fall in shared cells. [Monthly support and terms](https://github.com/will-s-hart/rsv-seasonality/pull/588) · [Fitted sign comparisons](https://github.com/will-s-hart/rsv-seasonality/pull/599) |
| B. Tuning and earlier temporal origins | Start with the selected 2017 simple comparison, then its dispersion and seasonal-profile checks, then the earlier-origin comparison. The 2017 fixed-fit seasonal-profile swap holds the opening state and fit fixed at the switch. Figure 4B uses a separate profile refit. [Simple comparison](https://github.com/will-s-hart/rsv-seasonality/pull/604) · [Dispersion](https://github.com/will-s-hart/rsv-seasonality/pull/611) · [Fixed-fit profile](https://github.com/will-s-hart/rsv-seasonality/pull/608) · [Earlier origins](https://github.com/will-s-hart/rsv-seasonality/pull/612) |
| C. Neural model selection | Pair the empirical 2017 tuning grid with the synthetic positive control and null cases. The best empirical setting missed the two-country tuning threshold. The synthetic comparisons show recovery under a specified teacher and the limits of gains in individual locations as evidence for promotion. [Tuning grid](https://github.com/will-s-hart/rsv-seasonality/pull/610) · [Synthetic recovery and null grids](https://github.com/will-s-hart/rsv-seasonality/pull/605) |
| D. Transfer calibration | Show the reporting multipliers beside the 2017 transfer sensitivity. Its year-omission points share calibration years and one score year. Use Figure 5 for the frozen held-out comparison. [Calibration multipliers](https://github.com/will-s-hart/rsv-seasonality/pull/606) · [2017 transfer sensitivity](https://github.com/will-s-hart/rsv-seasonality/pull/609) |
| E. Exploratory country contrasts | Start with the fixed-feature profile and location omission, then the Japan dispersion check. Freeing the joint-feature country weight improves training fit by 50.53 log units in the full panel, with 47.22 from Hokkaido. Follow with common-weather agreement across fitted response families and the neural pair-selection sensitivity. These are conditional training results. [Fixed-feature profile](https://github.com/will-s-hart/rsv-seasonality/pull/550) · [Location omission](https://github.com/will-s-hart/rsv-seasonality/pull/598) · [Dispersion](https://github.com/will-s-hart/rsv-seasonality/pull/601) · [Weather support and agreement](https://github.com/will-s-hart/rsv-seasonality/pull/602) · [Neural pair selection](https://github.com/will-s-hart/rsv-seasonality/pull/603) |

The calendar-2017 timing scenario compares modeled infection timing under historical and mean seasonal weather. The completed exploratory rainfall comparison approved under D13 uses the pinned daily precipitation series and scores four model specifications on matched 2017 weeks. [Timing scenario](https://github.com/will-s-hart/rsv-seasonality/pull/619) · [D13 decision](https://github.com/will-s-hart/rsv-seasonality/blob/main/notes/decisions.md#precipitation-as-a-rival-weather-driver-23-december-2026) · [Precipitation series](https://github.com/will-s-hart/rsv-seasonality/pull/621) · [Rainfall comparison](https://github.com/will-s-hart/rsv-seasonality/pull/622)
