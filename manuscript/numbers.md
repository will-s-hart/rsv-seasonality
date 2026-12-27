# Abstract and results numbers

This ledger records the values quoted in the [Abstract](abstract.md) and [Results](results.md), with design details for interpreting the comparisons. Log-score differences are paired on matched native weeks and stay on each surveillance stream’s scale. The tables use published differences because rounded component scores can give different last digits.

## Study design

| Quantity | Value | Source |
| --- | --- | --- |
| Locations | Four locations (Hokkaido, Okinawa, HHS Region 1 and HHS Region 5) | [Pilot freeze](../notes/decisions.md#pilot-freeze) |
| Training, tuning and evaluation | 2013–2016, 2017 and 2018–2019 respectively | [Pilot freeze](../notes/decisions.md#pilot-freeze) |
| Temporal forecast origin | One origin at the end of training, with the daily state propagated through the tuning and evaluation years without outcome updates. | [Evaluation windows and prediction rules](../configs/frozen/README.md) · [Model and inference](model-and-inference.md#prediction-and-scoring) |
| Matched temporal evaluation weeks | 414 location-weeks in total. The location counts are below. | [M5 summary](../notes/results.md#m5-held-out-evaluation) |
| Primary models | Two shared zero-lag weather slopes, one per predictor. The reference has annual and semiannual harmonic pairs per location. | [Freeze models](../notes/decisions.md#pilot-freeze-m4-proposal-15-december-2026) |
| Target calibration | One reporting multiplier per target and model on complete 2013–2016 target weeks, 207 for each Japanese target and 208 for each US target | [Calibration records](../notes/results.md#m5-held-out-evaluation) |
| Shared neural secondary | Four hidden units, L2 penalty 0.1 | [Registered secondaries](../notes/decisions.md#freeze-addendum-20-december-2026) |

## Frozen temporal evaluation

The primary difference is linear weather minus harmonics, in log units. Annual totals use week midpoint. The two-year benchmark is 6.14 log units per 52 weeks, scaled to the number of matched weeks. The class “Shared climate response supported” requires positive totals in all four locations and at least one total above its own benchmark in each country. The criterion compares the frozen weather and harmonic predictions at their own dispersions. [Primary score table](../reports/2026-12-22_will_m5_held_out_evaluation.md#primary-temporal-fold) · [Registered rule](../notes/decisions.md#freeze-addendum-20-december-2026)

| Location | Matched weeks | 2018 difference | 2019 difference | Total difference | Two-year benchmark |
| --- | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | 104 | +142.17 | +40.00 | +182.17 | 12.28 |
| Okinawa | 104 | −21.43 | +32.62 | +11.18 | 12.28 |
| HHS Region 1 | 103 | +47.79 | +91.47 | +139.26 | 12.16 |
| HHS Region 5 | 103 | +53.77 | +108.53 | +162.30 | 12.16 |

### Registered temporal secondaries

All differences below sum 2018–2019 log scores on the same weeks as the primary. The two common-dispersion columns are linear minus harmonics, first at the harmonic fit's dispersion and then at the linear fit's dispersion. At both common dispersions, Hokkaido’s lead came from 2018. In 2019, linear weather minus harmonics was −8.90 at the harmonic anchor and −3.39 at the linear anchor. The other columns compare fits at their own dispersions, using a separate linear refit on 2013–2016 mean seasonal weather and a separate shared neural refit. [Common-dispersion table](../reports/2026-12-22_will_m5_held_out_evaluation.md#common-dispersion) · [Profile and neural table](../reports/2026-12-22_will_m5_held_out_evaluation.md#seasonal-profile-linear-and-four-unit-shared-neural)

| Location | Harmonic dispersion | Linear dispersion | Profile minus harmonics, own dispersion | Actual minus profile, own dispersion | Neural minus actual, own dispersion |
| --- | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | +85.27 | +41.45 | +185.13 | −2.96 | −109.13 |
| Okinawa | −99.48 | −55.42 | +19.32 | −8.13 | −453.00 |
| HHS Region 1 | +5.15 | +20.68 | +113.61 | +25.65 | −5.57 |
| HHS Region 5 | +66.79 | +44.97 | +106.11 | +56.19 | −9.40 |

## Same-country transfer

The differences are linear minus harmonics over 2018–2019. Linear led in two of four blind folds and all four calibrated folds. Each fold retained the three locations other than the target, with the other location from the target’s country serving as the donor. Both cross-country directions were unavailable. [Blind scores](../reports/2026-12-22_will_m5_held_out_evaluation.md#blind) · [Calibrated scores](../reports/2026-12-22_will_m5_held_out_evaluation.md#calibrated) · [Cross-country eligibility](../reports/2026-12-22_will_m5_held_out_evaluation.md#cross-country-transfer)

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
| Shared linear slopes | Full panel −0.01283 per °C and +0.01972 per g/kg. Without Okinawa, −0.00394 per °C and −0.00791 per g/kg. Units are log daily reproduction potential per predictor unit. | [Published C5 slopes](../reports/2026-12-25_6_torkel_codex.md#empirical-sensitivity-analysis-post-hoc) |
| Joint training profiles | The 3.00-log-unit regions are on opposite sides of zero humidity slope and both exclude the joint origin. The remaining slope estimates and contour ranges are in the response-shape section. | [C5 profiles](https://github.com/will-s-hart/rsv-seasonality/pull/635) · [Response shape](response-shape.md#how-the-linear-slopes-varied-across-locations) |
| Country-specific linear slopes | Separate slope pairs gained 43.79 training log units in Japan and 13.70 in the US at each fit’s own dispersion. | [Country-specific slope comparison](https://github.com/will-s-hart/rsv-seasonality/pull/501) |
| M6 fixed-feature country contrast | Freeing the country weight on the joint weather feature gained +50.53 training log units, including +47.22 from Hokkaido. | [Full-panel contrast](../notes/results.md#m6-interpretation) |

## 2017 tuning comparisons

C1, C2 and C6 used 52 complete matched 2017 weeks per location. Score triples give own dispersion, common frozen harmonic dispersion and common frozen linear dispersion, in that order. The common harmonic anchor was NB2 shape 8.69781 for Japan and beta-binomial concentration 175.47405 for the US. The common linear anchor was 3.71884 and 84.04402, respectively. These frozen anchors also apply to the registered common-dispersion comparisons and O1. [2017 C1 scores and anchors](https://github.com/will-s-hart/rsv-seasonality/pull/637) · [2017 C2 scores](https://github.com/will-s-hart/rsv-seasonality/pull/633) · [M7 criteria](../notes/pilot/pilot-manuscript-checks.md)

### Harmonic and calendar references

Each cell is frozen linear weather minus the indicated reference in log units. The frozen reference and the two refit rows come from C1. The four calendar rows come from C2. [C1 paired table](https://github.com/will-s-hart/rsv-seasonality/pull/637) · [C2 paired tables](https://github.com/will-s-hart/rsv-seasonality/pull/633)

| Reference, 2017 | Hokkaido | Okinawa | HHS Region 1 | HHS Region 5 |
| --- | ---: | ---: | ---: | ---: |
| Frozen location-specific harmonics | +132.53 / −8.13 / −3.27 | +5.94 / −1.78 / +1.68 | +48.76 / +13.83 / +15.14 | +21.91 / +16.45 / +14.39 |
| Harmonic refit, floor 1.05 | +156.29 / +7.00 / +3.83 | +6.43 / −1.76 / +1.69 | +48.76 / +13.83 / +15.14 | +21.91 / +16.45 / +14.39 |
| Harmonic refit, floor 0.5 | +156.29 / +7.00 / +3.83 | +6.43 / −1.76 / +1.69 | +76.70 / +10.17 / +12.98 | +34.97 / +15.37 / +14.10 |
| Calendar regression without renewal | +46.59 / −54.14 / −25.58 | +8.13 / +3.73 / +4.60 | +5.04 / −48.64 / −24.35 | +61.83 / +21.30 / +8.34 |
| Renewal with shared harmonics | −20.21 / −46.78 / −22.64 | +26.88 / +51.41 / +26.27 | +19.72 / +37.93 / +24.45 | +16.17 / +25.94 / +16.43 |
| Renewal with constant transmission | −104.00 / −235.15 / −109.04 | +39.98 / +136.96 / +67.06 | +24.59 / +172.48 / +100.25 | +58.11 / +314.04 / +160.92 |
| Renewal with location-specific annual harmonics | +102.44 / +40.10 / +19.15 | −9.98 / −17.14 / −7.36 | +44.41 / +9.25 / +10.15 | +21.52 / +15.97 / +12.10 |

| Quantity | Value | Source |
| --- | --- | --- |
| Harmonic refit floors | 1.05 for the pooled-start refit and 0.5 for the lower-floor refit | [C1 refits](https://github.com/will-s-hart/rsv-seasonality/pull/637) |
| Lower-floor linear control | Refitting linear weather at the 0.5 floor reproduced the frozen 2017 scores to two decimal places. | [C1 refits](https://github.com/will-s-hart/rsv-seasonality/pull/637) |
| Temporal training likelihood gains | +4.72 log units from pooled starts at the original floor and another +42.87 from lowering it | [C1 results](../notes/results.md#m7-checks-behind-the-papers-claims) |
| Calendar and refit criteria | C1 checks the 6.14-log-unit threshold at own dispersion in Hokkaido and both US regions and whether the lead reverses at common dispersion in a US region. C2 requires a gain above 6.14 log units at own dispersion and a positive gain at each common dispersion at each location. | [C1 and C2 criteria](../notes/pilot/pilot-manuscript-checks.md#c1-harmonic-reference) |
| C1 rainfall trigger and follow-up | The lower floor reduced the harmonic reference’s own-dispersion score by 27.94 log units in HHS Region 1 and 13.06 in HHS Region 5, both above the 6.14-log-unit trigger. At the lower floor, adding rainfall changed scores by less than one log unit in the US regions at all three settings. | [C1 and rainfall follow-up](https://github.com/will-s-hart/rsv-seasonality/pull/641) |

### Borrowed slopes

C6 fixed the donor country's two slopes on the target weather scale and fitted the local parameters and one country-specific dispersion on complete 2013–2016 target weeks. The comparison requires a lead above 6.14 log units at own dispersion and a positive lead at both common dispersions at both targets in a direction. Borrowing reduced training log likelihood by 114.39 log units in Japan and 241.14 in the US relative to locally estimated slopes. [C6 criteria](../notes/pilot/pilot-manuscript-checks.md#c6-do-one-countrys-slopes-help-predict-the-other) · [C6 scores and training comparison](https://github.com/will-s-hart/rsv-seasonality/pull/644)

The table gives borrowed minus zero slopes in log units on the 2017 tuning weeks.

| Donor country and target | Own dispersion | Common harmonic dispersion | Common linear dispersion |
| --- | ---: | ---: | ---: |
| US to Hokkaido | −67.01 | −214.63 | −98.94 |
| US to Okinawa | +11.82 | +62.81 | +30.82 |
| Japan to HHS Region 1 | +14.65 | +154.51 | +82.55 |
| Japan to HHS Region 5 | +17.31 | +274.93 | +126.59 |

## One-time post hoc temporal comparison (O1)

Six baselines, two harmonic refits and four calendar references, were compared with frozen linear weather on all 414 complete native location-weeks of the 2018–2019 temporal hold-out, at three dispersion settings. Constant transmission in Hokkaido and calendar regression in HHS Region 1 beat frozen linear weather at all three settings. In HHS Region 1, constant transmission also led by 7.70 log units at own dispersion, and the lower-floor harmonic refit and local annual harmonics led by 18.68 and 6.82 log units at common harmonic dispersion. In Okinawa, linear weather beat all six at own dispersion and trailed four, including calendar regression, at both common dispersions. In HHS Region 5, calendar regression led by 80.07 and 48.57 log units at common harmonic and common linear dispersion, respectively. The [table in the supplement](supplement.md#post-hoc-temporal-baselines-20182019) gives linear weather minus baseline and includes both harmonic refit triples quoted in the Discussion. [All six O1 comparisons](https://github.com/will-s-hart/rsv-seasonality/pull/645) · [O1 protocol](../notes/decisions.md#one-time-post-hoc-comparison-o1)

## Held-out sensitivity to weeks (C3)

These ranges describe two observed seasons per location with fixed fits. The block-resampling range spans the 2.5th and 97.5th percentiles of sums resampled in 13-week blocks (12 weeks for the final US block). The omission range spans the smallest and largest totals after dropping one 26-week block at a time (25 weeks for the final US block). A range including zero meets the weakening criterion for the pair at that dispersion setting. [C3 design and score ranges](../notes/pilot/pilot-held-out-block-resampling.md) · [C3 criterion](../notes/pilot/pilot-manuscript-checks.md#c3-how-much-the-held-out-difference-depends-on-particular-weeks)

| Dispersion setting | Location | Block-resampling range | Leave-one-block-out range |
| --- | --- | ---: | ---: |
| Each model's own | Hokkaido | [+15.49, +407.69] | [+35.61, +186.56] |
| Each model's own | Okinawa | [−59.99, +81.43] | [−18.68, +29.35] |
| Each model's own | HHS Region 1 | [−10.00, +317.41] | [+44.76, +149.67] |
| Each model's own | HHS Region 5 | [−47.03, +401.86] | [+43.46, +188.32] |
| Common harmonic | Hokkaido | [−62.68, +242.51] | [−11.96, +123.39] |
| Common harmonic | Okinawa | [−182.23, −16.87] | [−113.76, −35.40] |
| Common harmonic | HHS Region 1 | [−146.75, +149.73] | [−48.08, +52.95] |
| Common harmonic | HHS Region 5 | [−105.05, +244.58] | [−13.53, +116.08] |
| Common linear | Hokkaido | [−28.90, +117.43] | [−4.94, +59.14] |
| Common linear | Okinawa | [−103.59, −10.16] | [−62.04, −20.64] |
| Common linear | HHS Region 1 | [−72.61, +107.99] | [−18.14, +45.97] |
| Common linear | HHS Region 5 | [−54.04, +143.94] | [−3.97, +72.54] |

## Held-out forecast calibration (C4)

This check uses the two frozen temporal forecasts at their own dispersion on the 414 matched 2018–2019 weeks. Coverage is for the central 50% and 90% count intervals. Both models fell below nominal coverage at both levels in all locations. Mean width is in observed count units. Linear weather was closer to nominal 90% coverage everywhere, so the C4 weakening criterion did not trigger. The upper PIT decile was overrepresented for both models in all locations, with both tail deciles overrepresented in Okinawa. [C4 coverage, widths and PIT](https://github.com/will-s-hart/rsv-seasonality/pull/634)

| Location | Model | 50% coverage | 50% mean width | 90% coverage | 90% mean width |
| --- | --- | ---: | ---: | ---: | ---: |
| Hokkaido | Harmonics | 20.19% | 50.24 | 47.12% | 123.36 |
| Hokkaido | Linear weather | 33.65% | 67.38 | 71.15% | 167.38 |
| Okinawa | Harmonics | 34.62% | 15.92 | 62.50% | 39.07 |
| Okinawa | Linear weather | 28.85% | 21.06 | 68.27% | 52.25 |
| HHS Region 1 | Harmonics | 11.65% | 11.01 | 46.60% | 27.81 |
| HHS Region 1 | Linear weather | 33.98% | 14.24 | 55.34% | 36.62 |
| HHS Region 5 | Harmonics | 21.36% | 61.66 | 54.37% | 153.17 |
| HHS Region 5 | Linear weather | 28.16% | 82.80 | 64.08% | 209.97 |
