# Abstract and results numbers

Use the source values below when drafting the abstract and results. Report log-score differences as paired differences on the same native weeks, on separate Japan and US surveillance scales. Use published differences directly because rounded component scores can give different last digits. The section PRs list new numbers and sources in their descriptions. At integration, match this ledger to the final text and tables and have one reviewer check each quotation against its source.

## Study design

| Quantity | Value | Source |
| --- | --- | --- |
| Locations | Four locations (Hokkaido, Okinawa, HHS Region 1 and HHS Region 5) | [Pilot freeze](../notes/decisions.md#pilot-freeze) |
| Training, tuning and evaluation | 2013–2016, 2017 and 2018–2019 respectively | [Pilot freeze](../notes/decisions.md#pilot-freeze) |
| Matched temporal evaluation weeks | 414 location-weeks in total. The location counts are below. | [M5 summary](../notes/results.md#m5-held-out-evaluation) |
| Primary models | Two shared zero-lag weather slopes, one per predictor. The reference has annual and semiannual harmonic pairs per location. | [Freeze models](../notes/decisions.md#pilot-freeze-m4-proposal-15-december-2026) |
| Target calibration | One reporting multiplier per target and model on complete 2013–2016 target weeks, 207 for each Japanese target and 208 for each US target | [Calibration records](../notes/results.md#m5-held-out-evaluation) |
| Shared neural secondary | Four hidden units, L2 penalty 0.1 | [Registered secondaries](../notes/decisions.md#freeze-addendum-20-december-2026) |

## Frozen temporal evaluation

The primary difference is linear weather minus harmonics, in log units. Annual totals use week midpoint. The two-year benchmark is 6.14 log units per 52 weeks, scaled to the number of matched weeks. The class “Shared climate response supported” requires positive totals in all four locations and at least one total above its own benchmark in each country. [Primary score table](../reports/2026-12-22_will_m5_held_out_evaluation.md#primary-temporal-fold) · [Registered rule](../notes/decisions.md#freeze-addendum-20-december-2026)

| Location | Matched weeks | 2018 difference | 2019 difference | Total difference | Two-year benchmark |
| --- | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | 104 | +142.17 | +40.00 | +182.17 | 12.28 |
| Okinawa | 104 | −21.43 | +32.62 | +11.18 | 12.28 |
| HHS Region 1 | 103 | +47.79 | +91.47 | +139.26 | 12.16 |
| HHS Region 5 | 103 | +53.77 | +108.53 | +162.30 | 12.16 |

### Registered temporal secondaries

All differences below sum 2018–2019 log scores on the same weeks as the primary. The two common-dispersion columns are linear minus harmonics, first at the harmonic fit's dispersion and then at the linear fit's dispersion. The profile column is actual-weather linear minus the separate linear refit on 2013–2016 mean seasonal weather. The last column is the separate shared neural refit minus actual-weather linear. [Common-dispersion table](../reports/2026-12-22_will_m5_held_out_evaluation.md#common-dispersion) · [Profile and neural table](../reports/2026-12-22_will_m5_held_out_evaluation.md#seasonal-profile-linear-and-four-unit-shared-neural)

| Location | Harmonic dispersion | Linear dispersion | Actual minus profile | Neural minus actual |
| --- | ---: | ---: | ---: | ---: |
| Hokkaido | +85.27 | +41.45 | −2.96 | −109.13 |
| Okinawa | −99.48 | −55.42 | −8.13 | −453.00 |
| HHS Region 1 | +5.15 | +20.68 | +25.65 | −5.57 |
| HHS Region 5 | +66.79 | +44.97 | +56.19 | −9.40 |

## Same-country transfer

The differences are linear minus harmonics over 2018–2019. Linear led in two of four blind folds and all four calibrated folds. Both cross-country directions were unavailable. [Blind scores](../reports/2026-12-22_will_m5_held_out_evaluation.md#blind) · [Calibrated scores](../reports/2026-12-22_will_m5_held_out_evaluation.md#calibrated) · [Cross-country eligibility](../reports/2026-12-22_will_m5_held_out_evaluation.md#cross-country-transfer)

| Held target | Blind difference | Calibrated difference |
| --- | ---: | ---: |
| Hokkaido | +907.71 | +1060.12 |
| Okinawa | −834.46 | +242.84 |
| HHS Region 1 | −44.57 | +49.05 |
| HHS Region 5 | +325.89 | +239.72 |

## Training diagnostics and response shape

| Quantity | Value | Source |
| --- | --- | --- |
| Baseline reproduction number in the pinned temporal harmonic fits, before seasonal forcing | Both US regions at the 1.05 lower bound | [Steering fit diagnostics](../notes/pilot/pilot-manuscript-checks.md#why-these-checks) |
| Geographic harmonic training-fit shortfall | In three of four folds, using retained temporal harmonic parameters yielded higher training log likelihood. Gains were 17.1 omitting Hokkaido, 14.5 omitting Okinawa and 26.2 omitting HHS Region 1. | [Steering fit diagnostics](../notes/pilot/pilot-manuscript-checks.md#why-these-checks) |
| Primary harmonics versus primary linear in training | Harmonics led by 278.9 log units on 2013–2016, with 16 seasonal weights versus two shared weather slopes. | [Steering fit diagnostics](../notes/pilot/pilot-manuscript-checks.md#why-these-checks) |
| Shared linear slopes, rounded to four decimal places | Full panel −0.0128 per °C, +0.0197 per g/kg. Without Okinawa −0.0039 per °C, −0.0079 per g/kg. Units are log daily reproduction potential per predictor unit. | [Steering fit diagnostics](../notes/pilot/pilot-manuscript-checks.md#why-these-checks) · [Full precision for the full panel](../notes/results.md#m6-interpretation) |
| M6 fixed-feature country contrast | Freeing the country weight on the joint weather feature gained +50.53 training log units, including +47.22 from Hokkaido. | [Full-panel contrast](../notes/results.md#m6-interpretation) |

## 2017 tuning comparison

The pinned temporal linear model gained +132.53, +5.94, +48.76 and +21.91 log units over the pinned harmonic reference in Hokkaido, Okinawa, HHS Region 1 and HHS Region 5, on 52 complete 2017 weeks per location. Use this as the selected-fit 2017 comparison alongside C1 and C2. [M4 results](../notes/results.md#m4-pilot-freeze) · [24-start comparison](../reports/2026-12-15_will_pilot_retained_fold_fits.md#harmonic-start-count-sensitivity)

## Pending M7 entries

Fill these with the merged tables and source links as the checks land. Use the [M7 specification](../notes/pilot/pilot-manuscript-checks.md) for comparison definitions and criteria and [C7](../notes/pilot/pilot-manuscript-checks.md#c7-reading) for the final reading.

| Check | Period and entries to add |
| --- | --- |
| C1, harmonic refits | Training diagnostics and 2017 score differences for the harmonic refits at own and common dispersion, including the geographic targets. Add the rainfall follow-up only if triggered. |
| C2, calendar baselines | 2017 differences against all four calendar baselines by location, at own and common dispersion. |
| C3, dependence on weeks | 2018–2019 block-resampling and leave-block-out ranges for the primary and both common-dispersion pairs, by location. |
| C4, forecast calibration | 2018–2019 coverage and mean width of central intervals by location and model. |
| C5, climate slopes | Training-period raw slopes by panel and the profile region findings. Reconcile quoted precision with the merged table. |
| C6, borrowed slopes | Exploratory 2017 scores by direction at own and common dispersion, with zero slopes as the main contrast. |
| C7, reading | Cite the merged reading beside each check and carry any weakening findings into the manuscript text. |
