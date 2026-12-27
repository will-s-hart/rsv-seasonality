# Results

## Temporal prediction

In the 2018–2019 temporal hold-out, a renewal model with two shared weather slopes outpredicted the frozen location-specific harmonic reference at each model's own dispersion, but did not consistently outpredict simpler models without weather. The comparisons with simpler models were post hoc. The weather model shared slopes for temperature and specific humidity across locations. The models were fitted on 2013–2016 and evaluated retrospectively using realized weather and recorded surveillance exposure. The paired difference *D* sums the linear-minus-harmonic differences in weekly log predictive mass over the same complete native weeks within each location. Annual totals assign weeks by their midpoint. The Japanese scores describe paediatric sentinel case counts with a site offset, and the US scores describe PCR-positive counts conditional on reported tests. Comparisons stay on each surveillance stream's own scale. [Figure 3](figures/03-primary-temporal-comparison.svg) · [Published temporal scores](../reports/2026-12-22_will_m5_held_out_evaluation.md#primary-temporal-fold)

| Location | Matched weeks | 2018 *D* | 2019 *D* | Two-year *D* | Benchmark *B* |
| --- | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | 104 | +142.17 | +40.00 | +182.17 | 12.28 |
| Okinawa | 104 | −21.43 | +32.62 | +11.18 | 12.28 |
| HHS Region 1 | 103 | +47.79 | +91.47 | +139.26 | 12.16 |
| HHS Region 5 | 103 | +53.77 | +108.53 | +162.30 | 12.16 |

The descriptive benchmark *B* scales 6.14 log units per 52 weeks to each location's matched week count. The registered class was “Shared climate response supported”. The label names the prespecified outcome. The rule did not test whether the countries share a response, or whether weather outperforms other seasonal models. The two-year difference was positive in all four locations and exceeded the benchmark in at least one location in each country. Hokkaido and both US regions exceeded their benchmarks. Okinawa fell below its benchmark, with harmonics leading in 2018 and linear weather leading in 2019. [Registered rule](../notes/decisions.md#freeze-addendum-20-december-2026)

At either common dispersion, the linear weather advantage narrowed at every location and reversed in Okinawa. Each comparison used one model's fitted dispersion for both forecasts, holding their expected sentinel counts or predicted PCR positivity fixed. Hokkaido’s common-dispersion lead came from 2018. In 2019, harmonics led there by 8.90 log units at common harmonic dispersion and 3.39 at common linear dispersion. The actual-weather linear fit led the separate linear refit on the 2013–2016 mean seasonal weather profile in both US regions and trailed it in both Japanese locations. At each model’s own dispersion, the seasonal-profile fit outscored the harmonic reference by 185.13 log units in Hokkaido, 19.32 in Okinawa, 113.61 in HHS Region 1 and 106.11 in HHS Region 5. The separately refitted shared neural model trailed the actual-weather linear fit at every location over the two years. [Figure 4](figures/04-temporal-secondary-comparisons.svg) · [Common-dispersion scores](../reports/2026-12-22_will_m5_held_out_evaluation.md#common-dispersion) · [Seasonal-profile and neural scores](../reports/2026-12-22_will_m5_held_out_evaluation.md#seasonal-profile-linear-and-four-unit-shared-neural) · [Fitted response shape](response-shape.md)

| Location | Linear minus harmonics, common harmonic dispersion | Linear minus harmonics, common linear dispersion | Actual-weather linear minus seasonal-profile linear, own dispersion | Neural minus actual-weather linear, own dispersion |
| --- | ---: | ---: | ---: | ---: |
| Hokkaido | +85.27 | +41.45 | −2.96 | −109.13 |
| Okinawa | −99.48 | −55.42 | −8.13 | −453.00 |
| HHS Region 1 | +5.15 | +20.68 | +25.65 | −5.57 |
| HHS Region 5 | +66.79 | +44.97 | +56.19 | −9.40 |

## Geographic transfer

Cross-country hold-outs were unavailable in both directions, in both blind and calibrated modes. A target observation rule for mapping donor-model infections to the other surveillance stream remained unspecified at the freeze. [Cross-country eligibility decision](../notes/decisions.md#cross-country-observation-eligibility-m4-follow-up-17-december-2026)

In same-country transfer over 2018–2019, linear weather led harmonics in the blind forecasts for Hokkaido and HHS Region 5 and in the calibrated forecasts for all four locations. Each fold fitted both models on the three retained locations shown below. For the blind forecast, the same-country donor supplied the local intercept, opening susceptible fraction, prehistory rate, reporting scale and harmonic coefficients where applicable. Linear weather used the slopes and weather standardization from the retained training panel. Dispersion came from the retained fit for the target’s surveillance stream. Calibration fitted one reporting multiplier per target and model on complete 2013–2016 target weeks, scaling expected reports in Japan or PCR odds in the US with dynamics, opening states and dispersion held fixed. The ranking reversed after calibration in Okinawa and HHS Region 1. In Region 1, calibration lowered both models' scores relative to their own blind forecasts. [Figure 5](figures/05-same-country-transfer.svg) · [Frozen folds and donor rules](../notes/decisions.md#pilot-freeze) · [Published transfer scores](../reports/2026-12-22_will_m5_held_out_evaluation.md#same-country-transfer)

| Held target | Same-country donor | Other retained training locations | Blind linear minus harmonics | Calibrated linear minus harmonics |
| --- | --- | --- | ---: | ---: |
| Hokkaido | Okinawa | HHS Regions 1 and 5 | +907.71 | +1060.12 |
| Okinawa | Hokkaido | HHS Regions 1 and 5 | −834.46 | +242.84 |
| HHS Region 1 | HHS Region 5 | Hokkaido and Okinawa | −44.57 | +49.05 |
| HHS Region 5 | HHS Region 1 | Hokkaido and Okinawa | +325.89 | +239.72 |

## Harmonic fit diagnostics and 2017 sensitivity comparisons

The frozen temporal harmonic fit reached the 1.05 lower bound on baseline reproduction number before seasonal forcing in both US regions. In both regions, the training log-likelihood gradient at the bound pointed toward a lower reproduction number. Three geographic harmonic fits also missed a higher-likelihood solution. Applying the frozen temporal harmonic parameters to the retained locations raised training log likelihood by 17.1 when omitting Hokkaido, 14.5 when omitting Okinawa and 26.2 when omitting HHS Region 1. The transfer scores describe the frozen recipes with this optimization shortfall. [Training diagnostics](../notes/pilot/pilot-manuscript-checks.md#why-these-checks)

The post hoc harmonic refits and calendar baselines used 52 matched complete weeks per location in the 2017 tuning year. The first row below gives the original frozen comparison for context. Each cell gives the frozen linear weather score minus the indicated reference score, in log units, at each fit's own dispersion, the common frozen harmonic dispersion and the common frozen linear dispersion, in that order. [Harmonic refits and geographic sensitivity scores](https://github.com/will-s-hart/rsv-seasonality/pull/637) · [Calendar baseline methods](model-and-inference.md#calendar-baselines) · [Calendar baseline scores](https://github.com/will-s-hart/rsv-seasonality/pull/633)

| Reference, 2017 | Hokkaido | Okinawa | HHS Region 1 | HHS Region 5 |
| --- | ---: | ---: | ---: | ---: |
| Frozen location-specific harmonics | +132.53 / −8.13 / −3.27 | +5.94 / −1.78 / +1.68 | +48.76 / +13.83 / +15.14 | +21.91 / +16.45 / +14.39 |
| Harmonic refit, floor 1.05 | +156.29 / +7.00 / +3.83 | +6.43 / −1.76 / +1.69 | +48.76 / +13.83 / +15.14 | +21.91 / +16.45 / +14.39 |
| Harmonic refit, floor 0.5 | +156.29 / +7.00 / +3.83 | +6.43 / −1.76 / +1.69 | +76.70 / +10.17 / +12.98 | +34.97 / +15.37 / +14.10 |
| Calendar regression without renewal | +46.59 / −54.14 / −25.58 | +8.13 / +3.73 / +4.60 | +5.04 / −48.64 / −24.35 | +61.83 / +21.30 / +8.34 |
| Renewal with shared harmonics | −20.21 / −46.78 / −22.64 | +26.88 / +51.41 / +26.27 | +19.72 / +37.93 / +24.45 | +16.17 / +25.94 / +16.43 |
| Renewal with constant transmission | −104.00 / −235.15 / −109.04 | +39.98 / +136.96 / +67.06 | +24.59 / +172.48 / +100.25 | +58.11 / +314.04 / +160.92 |
| Renewal with location-specific annual harmonics | +102.44 / +40.10 / +19.15 | −9.98 / −17.14 / −7.36 | +44.41 / +9.25 / +10.15 | +21.52 / +15.97 / +12.10 |

Warm starts at the original floor improved the temporal harmonic training log likelihood by 4.72 log units. Lowering the floor to 0.5 gained another 42.87. Both refits kept the linear weather lead above 6.14 log units at own dispersion in Hokkaido and both US regions, and kept it positive at either common dispersion in both US regions. The harmonic refits therefore left the C1 weakening criterion untriggered. Linear weather refitted at the 0.5 floor reproduced its frozen 2017 scores to two decimal places, so the unequal floors do not explain the rankings. The lower-floor refit lost 27.94 and 13.06 log units at own dispersion in HHS Regions 1 and 5 relative to the frozen harmonic reference. Those changes triggered the lower-floor rainfall follow-up. [C1 results](../notes/results.md#m7-checks-behind-the-papers-claims)

The exploratory rainfall follow-up fitted its own harmonic arm at the lower floor on 2013–2016, using the frozen temporal harmonic fit as a warm start. In 2017, adding rainfall to temperature and humidity improved scores in Japan and changed scores by less than one log unit in either US region at all dispersion settings. Adding temperature and humidity to the rainfall arm improved scores across dispersion settings in Japan, improved them only at common dispersion in HHS Region 1, and lowered them throughout in HHS Region 5. [Rainfall follow-up](https://github.com/will-s-hart/rsv-seasonality/pull/641)

The calendar-baseline check weakened the weather comparison in Hokkaido, Okinawa and HHS Region 1. Constant transmission and shared harmonics each beat linear weather at all three dispersion settings in Hokkaido, as did local annual harmonics in Okinawa. Calendar regression beat linear weather at both common dispersions in Hokkaido and HHS Region 1, and its deficit at own dispersion in Region 1 was within the 6.14-log-unit threshold. The weather advantage in HHS Region 5 stayed above that threshold at own dispersion and positive at both common dispersions against every calendar baseline. These rankings describe the repeatedly used 2017 tuning year. [C2 definitions and weakening criterion](../notes/pilot/pilot-manuscript-checks.md#c2-calendar-baselines) · [C2 results](https://github.com/will-s-hart/rsv-seasonality/pull/633)

## Borrowed slopes in the 2017 tuning year

We converted each coefficient from the donor’s country-only fit to a slope per physical unit by dividing it by the corresponding donor training standard deviation. We then multiplied by the target training standard deviation and used the resulting fixed coefficient with the target’s standardized weather. On 2013–2016 target outcomes, we fitted the local intercept, opening susceptible fraction, prehistory infection rate and reporting scale for each target location and one dispersion parameter for the target country’s surveillance stream. This post hoc comparison used the same 52 complete 2017 weeks per location as the calendar checks. The table gives borrowed minus zero slopes in log units. The zero-slope reference is the renewal model with constant local transmission. The comparison also includes C1’s lower-floor temporal harmonic refit for context. The common-dispersion anchors come from the frozen temporal pair. [C6 scaling and fitting code](../scripts/pilot_c6_borrowed_slopes.jl) · [C6 protocol and full scores](https://github.com/will-s-hart/rsv-seasonality/pull/644)

| Donor country and target | Own dispersion | Common harmonic dispersion | Common linear dispersion |
| --- | ---: | ---: | ---: |
| US to Hokkaido | −67.01 | −214.63 | −98.94 |
| US to Okinawa | +11.82 | +62.81 | +30.82 |
| Japan to HHS Region 1 | +14.65 | +154.51 | +82.55 |
| Japan to HHS Region 5 | +17.31 | +274.93 | +126.59 |

The US slopes trailed zero slopes in Hokkaido at every dispersion, weakening the shared-response claim in that direction. In Okinawa and both US regions, borrowed slopes cleared the criterion of a lead above 6.14 log units at own dispersion and a positive lead at both common dispersions. Borrowing reduced training log likelihood relative to locally estimated slopes by 114.39 log units in Japan and 241.14 in the US. In the 2017 scores, borrowed slopes beat locally estimated slopes at every dispersion in Hokkaido and trailed them throughout in the other locations. Lower-floor harmonics also outscored borrowed slopes across settings in Okinawa and HHS Region 5. These comparisons use local training outcomes in both countries. The frozen cross-country hold-out remained unavailable. [C6 comparison and training diagnostics](https://github.com/will-s-hart/rsv-seasonality/pull/644)

## Calendar comparisons on 2018–2019 (post hoc)

The one-time O1 comparison evaluated frozen linear weather against six baselines on the same 414 complete native location-weeks as the registered temporal comparison. The baselines were the pooled-start harmonic refit at the original floor, the lower-floor harmonic refit, calendar regression without renewal, renewal with shared harmonics, renewal with constant transmission and renewal with location-specific annual harmonics. The full table reports all six together at each model’s own dispersion and at the two frozen common dispersions. Predictions were pinned before scoring. O1 was approved after the registered results were known and provides weaker evidence than that test. [Full O1 table](supplement.md#post-hoc-temporal-baselines-20182019) · [O1 protocol](../notes/decisions.md#one-time-post-hoc-comparison-o1)

Linear weather beat renewal with shared harmonics everywhere at every dispersion setting. Constant transmission in Hokkaido and calendar regression in HHS Region 1 beat frozen linear weather at every setting. In HHS Region 1, constant transmission also led by 7.70 log units at own dispersion, and the lower-floor harmonic refit and local annual harmonics led by 18.68 and 6.82, respectively, at common harmonic dispersion. In Okinawa, linear weather led all six baselines at own dispersion and trailed four, including calendar regression, at both common dispersions. In HHS Region 5, calendar regression trailed linear weather across all settings in 2017. In O1, it led by 80.07 log units at common harmonic dispersion and 48.57 at common linear dispersion. [2017 calendar baselines](https://github.com/will-s-hart/rsv-seasonality/pull/633)

## Held-out sensitivity to weeks and forecast calibration

The post hoc block check varies the set of scored weeks within the two observed seasons of 2018–2019 at each location, holding fitted parameters fixed. The block-resampling range gives the 2.5th and 97.5th percentiles of totals from resampling blocks of 13 consecutive scored weeks. The leave-one-block-out range gives the smallest and largest totals after omitting one 26-week block at a time. The last US block is one week shorter in each calculation. [Block-resampling definitions and scores](../notes/pilot/pilot-held-out-block-resampling.md)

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

For the primary pair, both ranges stayed positive in Hokkaido. The block-resampling range included zero in both US regions and Okinawa, where the omission range also included zero. These inclusions met the C3 weakening criterion. At either common dispersion, both ranges included zero in Hokkaido and the US regions, meeting the criterion there. Both ranges stayed negative in Okinawa. [C3 results](../notes/pilot/pilot-held-out-block-resampling.md)

The post hoc calibration check used the frozen temporal pair at each model's own dispersion. Coverage was below nominal at both interval levels in every location. The linear weather intervals were wider throughout, and their central 90% coverage was closer to nominal at every location, leaving the C4 weakening criterion untriggered. At the central 50% level, Okinawa was the only location where linear weather had lower coverage. The count-adjusted probability integral transform summaries showed excess mass in the upper decile for both models in every location and in both tail deciles in Okinawa. Mean widths below are in reported sentinel cases or PCR positives, respectively. [Coverage, width and count PIT results](https://github.com/will-s-hart/rsv-seasonality/pull/634)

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
