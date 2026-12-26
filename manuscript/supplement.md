# Supplementary material

## Main figures and captions

### Figure 1. Evaluation design

![Training, tuning and evaluation timeline with the temporal and same-country geographic designs](figures/01-evaluation-design.svg)

Hokkaido, Okinawa and US HHS Regions 1 and 5 contributed complete native surveillance weeks to the 2013–2016 fit, 2017 tuning and 2018–2019 evaluation. The temporal comparison fitted all four locations and scored 414 matched evaluation location-weeks. Each same-country fold fitted the three retained locations and borrowed the target-local parameters from the donor in its own country. Both evaluations were retrospective and used realized weather and recorded surveillance exposure. The predictions were frozen before the formal release of outcomes for scoring. Earlier source quality checks had included some observations from the evaluation years. [Evaluation design](https://github.com/will-s-hart/rsv-seasonality/pull/607) · [Pilot freeze](../notes/decisions.md#pilot-freeze) · [Prior access to evaluation years](../notes/pilot/pilot-evaluation-access.md)

### Figure 2. Observed weather and fitted shared responses

![Training weather support in Japan and the US and fitted shared linear and neural weather responses](figures/02-observed-weather-and-responses.svg)

Panels A and B count 2013–2016 training location-days in Japan and the US. Of 133 occupied temperature–specific-humidity cells, 87 contain at least one location-day from each country. Cells are 2 °C wide by 1 g/kg high. Panels C and D use the same colour scale for the cell mean of the fit-centred contribution to log daily reproduction potential. Each occupied cell weights its location-days equally. Blank cells have no training location-days. The shared linear panel uses the frozen temporal fit. The four-unit shared neural panel with L2 penalty 0.1 uses the saved tuning-grid fit. Figure 4C scores a separate refit with the same width and penalty. Both surfaces are point estimates. Supplement A compares signs of fitted slopes and day-to-day changes on shared weather. [Support counts](https://github.com/will-s-hart/rsv-seasonality/pull/535) · [Response exports](https://github.com/will-s-hart/rsv-seasonality/pull/536) · [Weather figure](https://github.com/will-s-hart/rsv-seasonality/pull/549)

### Figure 3. Primary temporal comparison, 2018–2019

![Annual and combined linear-minus-harmonic log-score differences with week-scaled descriptive benchmarks](figures/03-primary-temporal-comparison.svg)

Points show the difference in summed weekly log predictive masses for zero-lag shared linear weather versus location-specific annual and semiannual harmonics. Comparisons use identical native weeks within each location, grouped by week midpoint for the annual totals. Japan uses site-offset NB2 sentinel case counts and the US uses beta-binomial PCR positives conditional on reported tests. Figures 3–5 use separate log-score scales for the two surveillance streams.

The two-year differences were +182.17 in Hokkaido, +11.18 in Okinawa, +139.26 in HHS Region 1 and +162.30 in HHS Region 5. Hokkaido and both US regions exceeded the descriptive benchmark of 6.14 log units per 52 matched weeks. All four differences were positive, meeting the registered temporal rule for “Shared climate response supported.” Okinawa fell below its benchmark and favoured harmonics in 2018 and linear weather in 2019. [Published primary comparison](../reports/2026-12-22_will_m5_held_out_evaluation.md#primary-temporal-fold) · [Registered temporal rule](../notes/decisions.md#freeze-addendum-20-december-2026)

### Figure 4. Registered temporal secondary comparisons

![Common-dispersion, seasonal-profile and shared neural comparisons on the same 2018–2019 evaluation weeks](figures/04-temporal-secondary-comparisons.svg)

The panels use the same evaluation weeks as Figure 3. In A, both primary forecasts are scored first at the harmonic fit’s dispersion and then at the linear fit’s dispersion, preserving each forecast’s expected reports or PCR positivity. The linear-minus-harmonic differences are smaller at both anchors than at each fit’s own dispersion. Okinawa favours harmonics at both anchors. In B, actual-weather linear leads the separate linear model refitted on the 2013–2016 mean seasonal weather profile in both US regions and trails it in both Japanese locations. The comparison uses two fitted recipes. In C, the separately fitted four-unit shared neural model with L2 penalty 0.1 trails actual-weather linear over the two years at each location. The registered classification uses Figure 3. [Published secondary comparisons](../reports/2026-12-22_will_m5_held_out_evaluation.md#common-dispersion) · [Pinned secondary fits](../data/pilots/m5-secondaries/README.md)

### Figure 5. Same-country transfer

![Blind and calibrated linear-minus-harmonic log-score differences for the four same-country transfer targets](figures/05-same-country-transfer.svg)

Blind predictions inherit the donor’s target-local parameters. Calibration fits one multiplier per model and target using complete 2013–2016 target weeks. It scales expected reports in Japan or PCR odds in the US and holds dynamics, opening states and dispersion fixed. Linear weather leads harmonics on paired 2018–2019 weeks in two blind folds (Hokkaido and HHS Region 5) and all four calibrated folds. In HHS Region 1 the ranking reverses with calibration while both individual models score below their own blind predictions. The two cross-country directions were unavailable in both modes because the freeze supplied no target observation rule across surveillance streams. [Published transfer comparisons](../reports/2026-12-22_will_m5_held_out_evaluation.md#same-country-transfer) · [Calibration records](../data/pilots/m5-blind/README.md#same-country-calibration) · [Cross-country eligibility](../notes/decisions.md#cross-country-observation-eligibility-m4-follow-up-17-december-2026)

## Supplement A. Weather coverage and shape

The monthly figure follows Figure 2. For each location and fit, the monthly mean weather terms are centred on the fit’s mean over the full local training calendar. Solid curves use all days in each calendar month, dashed curves use the subset in weather cells occupied by both countries at some point in training, and bars show the fraction of days in that subset. The sign figure compares partial slopes at individual days in shared cells, holding the other predictor fixed. Its consecutive-day comparison allows both predictors to vary, requires both days to be in shared cells, and applies the plotted minimum absolute change to both fits. These comparisons use saved training-fit point estimates. [Monthly weather terms and overlap](https://github.com/will-s-hart/rsv-seasonality/pull/588) · [Slope and consecutive-day signs](https://github.com/will-s-hart/rsv-seasonality/pull/599)

### Raw slopes and joint training profiles

This post hoc comparison reports slopes in log daily reproduction potential per unit increase in either predictor, holding the other fixed. Temperature slopes were negative in every 2013–2016 fit. Only the omission of Okinawa reversed the humidity slope among single-location omissions. The Japan-only and US-only humidity slopes also differed in sign. [Published slope table and calculation](../reports/2026-12-25_6_torkel_codex.md#empirical-sensitivity-analysis-post-hoc) · [Slope table review](https://github.com/will-s-hart/rsv-seasonality/pull/649)

| Training panel | Location-weeks | Temperature (per °C) | Specific humidity (per g/kg) |
| --- | ---: | ---: | ---: |
| All locations | 830 | −0.01283 | +0.01972 |
| Without Hokkaido | 623 | −0.01300 | +0.02197 |
| Without Okinawa | 623 | −0.00394 | −0.00791 |
| Without HHS Region 1 | 622 | −0.01310 | +0.02036 |
| Without HHS Region 5 | 622 | −0.01558 | +0.02270 |
| Japan only | 414 | −0.02181 | +0.02766 |
| US only | 416 | −0.00529 | −0.00233 |

The interpolated 3.00-log-unit profile contours ranged from +0.01685 to +0.02271 per g/kg in specific humidity on the full panel and from −0.01557 to −0.00028 without Okinawa. The sign reversal weakens the claim of a consistently positive humidity slope. Both regions excluded the joint zero-slope point, so the second C5 weakening criterion did not trigger. The training log likelihood at that point was 446.80 and 446.55 log units below the respective optima. Dependence between weeks makes both regions too narrow. [Joint profile figure](../data/pilots/m7-c5-slope-profile/slope-profile.svg) · [Profile estimates](https://github.com/will-s-hart/rsv-seasonality/pull/635)

## Supplement B. Tuning and earlier temporal origins

Read the selected simple-model 2017 tuning comparison first, followed by the dispersion and seasonal-profile sensitivities. Scoring the selected forecasts at either common dispersion reverses the linear model’s 2017 lead in Hokkaido and preserves it in both US regions. The 2017 fixed-fit profile swap changes the weather at the switch while holding the fit and opening state fixed. Figure 4B uses a separate refit on mean seasonal weather. The earlier-origin figure then compares forecasts from shorter training windows at own and common dispersions. These use pre-evaluation years and are separate from the registered M5 temporal comparison. [Selected 2017 simple models](https://github.com/will-s-hart/rsv-seasonality/pull/604) · [Dispersion sensitivity](https://github.com/will-s-hart/rsv-seasonality/pull/611) · [Fixed-fit profile swap](https://github.com/will-s-hart/rsv-seasonality/pull/608) · [Earlier origins](https://github.com/will-s-hart/rsv-seasonality/pull/612)

## Supplement C. Neural model selection

The empirical 2017 grid shows how candidate shared neural settings score against the better simple model. The winning neural setting missed the two-country tuning threshold. The synthetic positive control and harmonic nulls, including a reporting-shift null, show recovery under a specified neural teacher and why gains in individual locations were insufficient for promotion. Figure 2D uses the saved grid fit and Figure 4C uses the separately fitted M5 secondary. [Empirical tuning grid](https://github.com/will-s-hart/rsv-seasonality/pull/610) · [Synthetic recovery and nulls](https://github.com/will-s-hart/rsv-seasonality/pull/605) · [Promotion rule](../notes/decisions.md#neural-promotion-and-setting)

## Supplement D. Transfer calibration

The multiplier figure shows the fitted reporting adjustments on the training years. The 2017 sensitivity figure gives blind and calibrated comparisons at each model’s own dispersion, including omissions of each target calibration year. The omission points share calibration years and use the same 2017 score year. Figure 5 gives the frozen 2018–2019 comparison. [Reporting multipliers](https://github.com/will-s-hart/rsv-seasonality/pull/606) · [2017 transfer sensitivity](https://github.com/will-s-hart/rsv-seasonality/pull/609)

## Supplement E. Exploratory country contrasts

Begin with the joint-feature profile and location omissions. In the full panel, freeing the country weight on the fixed joint temperature–humidity feature improves training log likelihood by 50.53 log units, of which 47.22 come from Hokkaido. The Japan dispersion check allows different observation shapes in the two prefectures. The shared-weather figure then compares signs of the country contrasts from different fitted response families. The neural pair-selection comparison shows that the training likelihood cost of imposing the same Japan-to-US multiplier ratio at two weather cells depends on how the pair was chosen. These contrasts are conditional on the fitted families and training weather. [Fixed-feature profile](https://github.com/will-s-hart/rsv-seasonality/pull/550) · [Location omissions](https://github.com/will-s-hart/rsv-seasonality/pull/598) · [Japan dispersion](https://github.com/will-s-hart/rsv-seasonality/pull/601) · [Shared-weather agreement](https://github.com/will-s-hart/rsv-seasonality/pull/602) · [Neural pair selection](https://github.com/will-s-hart/rsv-seasonality/pull/603)

## Calendar-2017 timing scenario

The fixed temporal linear fit was propagated with historical weather and with each location’s 2013–2016 mean calendar-day temperature and humidity from 1 January 2017. Both trajectories started the year with the same state and infection history. The median date is the date at which cumulative modeled infections reached half the calendar-year total. The peak is the centre of the seven-day window with the highest mean modeled incidence. The shifts below are historical minus mean seasonal weather, in days. Calendar-year endpoints can split a season, and near ties can move the reported peak. The scenario describes modeled infections conditional on the fitted model and the two weather sequences. [Empirical timing results](https://github.com/will-s-hart/rsv-seasonality/pull/619) · [Timing definitions and reproduction](../notes/pilot/pilot-timing-scenario.md#reproduce-the-empirical-comparison)

| Location | Median shift (days) | Seven-day peak shift (days) |
| --- | ---: | ---: |
| Hokkaido | +3 | −5 |
| Okinawa | +6 | +11 |
| HHS Region 1 | +12 | −3 |
| HHS Region 5 | +35 | −3 |

## Exploratory rainfall comparison, 2017

All four arms included location-specific annual and semiannual harmonics. The weather additions were shared, zero-lag and linear. The rainfall predictor was the standardized `log1p` of ERA5 daily total precipitation in millimetres of liquid water equivalent, which can include snow. Each row gives the published log scores and differences on 52 matched complete 2017 weeks. With rainfall included, the shared specific-humidity coefficient decreased from +0.25562 to +0.23877 per training standard deviation. All four arms used the 1.05 reproduction-number floor and both US regions reached it in each arm. This exploratory comparison assesses incremental prediction on the 2017 panel. [2017 rainfall fits, scores and reproduction](https://github.com/will-s-hart/rsv-seasonality/pull/622) · [Pinned daily precipitation](../data/pilots/m6-precipitation/README.md) · [Bound details](../notes/pilot/pilot-manuscript-checks.md#c1-harmonic-reference)

| Location | Harmonics | + temperature and humidity | + rainfall | + all weather | Adding rainfall to temperature and humidity | Adding temperature and humidity to rainfall |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | −528.86 | −493.69 | −523.64 | −480.47 | +13.22 | +43.17 |
| Okinawa | −222.46 | −219.11 | −217.40 | −214.35 | +4.76 | +3.05 |
| HHS Region 1 | −264.11 | −312.01 | −264.29 | −309.58 | +2.43 | −45.28 |
| HHS Region 5 | −291.19 | −348.32 | −290.86 | −348.46 | −0.14 | −57.59 |

## Sources for the sensitivity checks

The harmonic refits, calendar baselines, rainfall follow-up and borrowed-slope comparisons use 2017 scores. The block and calibration checks use the frozen temporal results on 2018–2019. The slope table and profile describe training fits. The C7 synthesis reads each finding against its specified weakening criterion. [M7 specification](../notes/pilot/pilot-manuscript-checks.md) · [C7 synthesis](https://github.com/will-s-hart/rsv-seasonality/pull/650)

| Check | Published material |
| --- | --- |
| C1. Harmonic reference | [Training diagnostics and temporal and geographic 2017 scores](https://github.com/will-s-hart/rsv-seasonality/pull/637) · [Lower-floor rainfall comparisons](https://github.com/will-s-hart/rsv-seasonality/pull/641) |
| C2. Calendar baselines | [All four 2017 calendar baseline comparisons](https://github.com/will-s-hart/rsv-seasonality/pull/633) |
| C3. Dependence on weeks | [Block-resampling and leave-block-out ranges](../notes/pilot/pilot-held-out-block-resampling.md) |
| C4. Forecast calibration | [Coverage, widths and count-adjusted PIT histograms tabulated by decile](https://github.com/will-s-hart/rsv-seasonality/pull/634) |
| C5. Climate slopes | [Raw slopes and joint profile](#raw-slopes-and-joint-training-profiles) |
| C6. Borrowed slopes | [2017 scores against zero slopes, locally fitted slopes and lower-floor harmonics](https://github.com/will-s-hart/rsv-seasonality/pull/644) |

## Reproduce the figures

Run the five main commands from the repository root with Julia 1.12.7. Set `OUT` to a fresh absolute output directory and `WEATHER_EXPORTS` to the indexed **Training weather and saved responses** bundle from the 20 December 16:00 run. Figures 1 and 3–5 use repository metadata and published summaries. Figure 2 uses the original training-weather and saved-response exports. The renderers write an SVG and a provenance record in each output directory. [Figure plan](../notes/pilot/pilot-manuscript-figures.md#render-the-main-figures) · [Weather export recipe](../scripts/README.md#shared-climate-response-and-training-weather-support-m6) · [Published M5 score recipe](../reports/2026-12-22_will_m5_held_out_evaluation.md#reproduce-the-scores)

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

The Supplement A–E source links give the original commands and captions. The [monthly weather and sign recipes](../scripts/README.md#shared-weather-terms-across-the-training-calendar-m6) document the required training bundle and the published sign counts. The [timing scenario](../notes/pilot/pilot-timing-scenario.md#reproduce-the-empirical-comparison) and [rainfall comparison](../scripts/README.md#rainfall-comparison-m6) document their staged inputs and commands separately.
