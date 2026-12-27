# Response shape

## How the linear slopes varied across locations

In all seven fits to the 2013–2016 training data, higher temperature at fixed specific humidity was associated with lower daily reproduction potential. At fixed temperature, higher specific humidity was associated with higher reproduction potential in the full panel. When we left out one location at a time, the humidity slope changed sign only when we excluded Okinawa.

For this post hoc comparison, we expressed each slope as the change in log daily reproduction potential per unit increase in one weather variable, holding the other fixed. We divided each fitted coefficient by the training standard deviation of the corresponding weather variable in that panel, weighting locations equally. The counts are complete surveillance weeks summed across locations. [Training panels and slopes](../reports/2026-12-25_6_torkel_codex.md#empirical-sensitivity-analysis-post-hoc)

| Training panel | Location-weeks | Temperature (per °C) | Specific humidity (per g/kg) |
| --- | ---: | ---: | ---: |
| All four locations | 830 | −0.01283 | +0.01972 |
| Without Hokkaido | 623 | −0.01300 | +0.02197 |
| Without Okinawa | 623 | −0.00394 | −0.00791 |
| Without HHS Region 1 | 622 | −0.01310 | +0.02036 |
| Without HHS Region 5 | 622 | −0.01558 | +0.02270 |
| Japan only | 414 | −0.02181 | +0.02766 |
| US only | 416 | −0.00529 | −0.00233 |

Omitting either Japanese prefecture left 623 location-weeks. The humidity slope rose slightly without Hokkaido, from +0.01972 to +0.02197 per g/kg, but fell to −0.00791 without Okinawa. Each omission removed a whole surveillance series together with its weather history. We therefore cannot isolate which weather conditions, if any, accounted for the reversal.

We profiled the two slopes jointly, refitting all local parameters and both dispersion parameters at each slope pair. On the interpolated contour 3.00 log-likelihood units below the training maximum, the humidity slope ranged from +0.01685 to +0.02271 per g/kg with all locations and from −0.01557 to −0.00028 without Okinawa. Setting both slopes to zero gives constant local reproduction potential before susceptible depletion within the fitted weather model. Both regions excluded this point and lay on opposite sides of zero humidity slope. The contours describe how the summed training log likelihood varies with the two slopes. Serial dependence between surveillance weeks makes the regions too narrow to quantify sampling uncertainty reliably. Weather covaries with calendar season, so excluding the origin is compatible with weather serving as a proxy for other seasonal influences. In Hokkaido, constant transmission outscored the shared slopes at every dispersion setting in the post hoc 2017 and 2018–2019 comparisons. [Joint profiles](../data/pilots/m7-c5-slope-profile/slope-profile.svg) · [Profile ranges](../notes/results.md#m7-checks-behind-the-papers-claims) · [2017 comparisons](results.md#harmonic-fit-diagnostics-and-2017-sensitivity-comparisons) · [2018–2019 comparisons](supplement.md#post-hoc-temporal-baselines-20182019)

## Linear and neural responses where the countries’ weather overlapped

[Figure 2A and B](figures/02-observed-weather-and-responses.svg) show the daily temperature and specific humidity combinations observed during training. Of 133 occupied cells measuring 2 °C by 1 g/kg, 87 contained at least one day from each country. Of 1,461 training days per location, 911 in Okinawa and 1,448 in Hokkaido fell in these shared cells.

Panels C and D show the mean centred weather contribution to log daily reproduction potential in each occupied cell. We compared the frozen linear fit with the shared four-unit neural fit from the tuning grid. The neural scores in [Figure 4C](figures/04-temporal-secondary-comparisons.svg) come from a separate refit.

Even where the countries’ weather overlapped, the two surfaces often sloped in opposite directions. At the daily weather values in the shared cells, the fitted partial slopes differed in sign on 76.1% of location-days for temperature and 68.3% for specific humidity. Each partial slope describes how the fitted weather term changes as one variable varies and the other stays fixed. On consecutive days, both variables can change together, so opposite partial slopes need not imply opposite changes in the fitted weather term. [Supplement A](supplement.md#supplement-a-weather-coverage-and-shape) · [Weather coverage and slope signs](../notes/results.md#m6-interpretation)

## Country differences in training fit

Fitting a separate pair of linear slopes for each country improved training log likelihood over the shared pair by 43.79 log units in Japan and 13.70 in the US, using each fit’s own dispersion. The humidity slope was positive in Japan and negative in the US. [Country-specific fits](../reports/2026-12-19_will_country_linear_pooling.md#training-and-interpretation) · [Training gains](https://github.com/will-s-hart/rsv-seasonality/pull/501)

A separate exploratory comparison allowed the weight on a fixed joint temperature–humidity feature to vary by country. Hokkaido accounted for 47.22 of the 50.53 training log units gained in that comparison. The [temporal comparison](results.md#temporal-prediction) showed that a single pair of slopes could improve prediction over the frozen harmonic reference. Whether the underlying response is the same in both countries remains unresolved. [Supplement E](supplement.md#supplement-e-exploratory-country-contrasts)
