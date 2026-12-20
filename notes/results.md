# Current results

The headline results so far, one section per milestone. Each figure links to the report or PR that produced it, which gives the command to reproduce it. Everything here uses training (2013–2016) and tuning (2017) data only, until the freeze.

**Updating.** A result PR adds its own lines to its milestone's section, citing the PR, and removes lines it supersedes; keep each section short. The weekly steering meeting checks that each section is still current. Live status is in the [milestone tracking issues](https://github.com/will-s-hart/rsv-seasonality/issues?q=is%3Aopen+label%3Atracking); definitions are in the [plan](analysis-plan.md#current-milestones).

## M1. Fitting pipeline

`scripts/pilot_training_fit.jl` fits a named variant to the staged training weeks with seeded multiple starts and writes a run record (#402). The rerun from `main` reproduced all four published #212 grid maxima to two decimals on the same 830 complete native training weeks. The only gradient flag was the binomial PCR fit at country equality (`3.62e-3`), matching #402 (#418).

## M2. Comparator ladder

Empirical. 2017 log predictive score on 52 complete weeks per location; higher is better. Japan uses NB2 with the sentinel-site offset; the US uses beta-binomial PCR positives; lag 0; all four fits shown met the gradient criterion. [Comparator report](../reports/2026-12-14_will_pilot_comparator_scores.md) (#410)

| Fit | Hokkaido | Okinawa | HHS Region 1 | HHS Region 5 |
| --- | ---: | ---: | ---: | ---: |
| Harmonics (no climate) | −528.86 | −222.46 | −253.60 | −276.56 |
| Linear weather | −396.33 | −216.52 | −215.35 | −269.28 |
| Shared neural, 4 units, L2 0.1 | −333.72 | −284.27 | −226.39 | −271.84 |
| Country-mixed neural, 4 units, L2 0.1, deviation L2 0.4 | −467.14 | −218.54 | −244.31 | −304.70 |

- Linear weather beats harmonics in all four locations. Shared neural beats linear only in Hokkaido (+62.61).
- A 7-day lag helps Hokkaido's linear score and Okinawa's neural score; lag 0 leads elsewhere. A binomial PCR law scores far below beta-binomial in both US regions.
- With 24 harmonic starts instead of 8, the harmonic scores for Regions 1 and 5 fall, and linear's gain grows to +48.76 and +21.91 ([retained-fold report](../reports/2026-12-15_will_pilot_retained_fold_fits.md)).
- Neural setting: Torkel's handoff proposes 4 units with L2 0.1 ([decisions, Proposed](decisions.md#proposed); [handoff](../reports/2026-12-15_torkel_codex.md)).

## M3. Recovery on the pilot weather

Synthetic, on the pilot weather, demography and observation design.

- **Positive control** (four-unit shared neural teacher, nine draws where all fits converged): shared neural had the smallest response error in 36 of 36 location–draw comparisons, and the best 2017-equivalent score in 32 of 36. [Report](../reports/2026-12-15_will_pilot_four_unit_recovery.md) (#416)
- **Positive-control tuning grid:** six of ten completed draws met the gradient cutoff for every fit. All six tuning winners cleared zero in both countries. The two-unit, L2-1 setting won draw 4 and recovered the response better than both simple fits only in Okinawa. [Report and reproduction](../reports/2026-12-17_will_positive_grid_summary.md) (#441)
- **Nulls** (harmonic forcing, with and without a Japan reporting shift; 20 complete grids): shared neural beat the better simple model in at least one location in 8 of 20 grids, and in both countries at once in 0 of 20. [Report](../reports/2026-12-15_will_pilot_neural_promotion.md) (#413)
- **Country-mixed recovery** (convergence-qualified draws): country-mixed led 12 of 28 location scores under shared truth and 5 of 8 Hokkaido scores under the reporting shift. It had no location wins under the harmonic null. [Report](../reports/2026-12-15_will_pilot_country_mixed_recovery.md) (#415)
- **Country-mixed refit command** (harmonic-null draw 10): harmonics had the highest 2017-equivalent score in all four locations. Its maximum absolute gradient of `2.79e-4` exceeded the `1e-4` threshold, so draw 10 stays outside the convergence-qualified paired table. [#421](https://github.com/will-s-hart/rsv-seasonality/pull/421)
- **[Shared-neural promotion proposal](decisions.md#proposed)** ([#436](https://github.com/will-s-hart/rsv-seasonality/pull/436) · [handoff](../reports/2026-12-17_torkel_codex.md)). Four units with L2 0.1 passed the synthetic recovery test but missed the 2017 prediction threshold (−2.56 log units, required >0). On [constructed linear draws 2 and 7](synthetic/synthetic-linear-promotion.md), the winning settings gained +0.491 and +0.056 despite at least four times the linear fit’s centred response error at every location.

## M4. Pilot freeze

One same-country reporting multiplier fitted on complete 2013–2016 target weeks reversed two empirical 2017 target rankings. Linear weather gained +141.26 log units in Okinawa and +15.26 in Region 1 after calibration, from −109.59 and −18.72 when blind. Both Region 1 scores fell. [Report and reproduction](../reports/2026-12-17_will_same_country_calibration_tuning.md) (#448) Omitting one calibration year at a time preserved both reversals. The calibrated 2017 linear-weather lead ranged from +112.79 to +159.11 in Okinawa and from +9.39 to +22.21 in Region 1. [Year omission and reproduction](../reports/2026-12-17_will_calibration_year_influence.md) (#452)

The 2016 same-country sensitivity yielded three eligible calibrated pairs. Okinawa’s linear NB2 root exceeded the upper calibration bound. In 2017, either common donor NB2 shape removed Okinawa’s ranking reversal. Region 1’s reversal persisted at one of two common PCR concentrations, with a +0.21 log-unit calibrated linear gain. [Results and reproduction](../reports/2026-12-18_will_same_country_calibration_robustness.md) · [#456](https://github.com/will-s-hart/rsv-seasonality/pull/456)

Refitting the Okinawa donor models at the two common NB2 shapes preserved the 2017 ranking. The calibrated linear gains were −37.88 and −13.64 log units, compared with −24.58 and −14.16 at the same respective shapes with the original trajectories. [Matched scores and reproduction](../reports/2026-12-18_will_okinawa_common_shape_refits.md) · [#464](https://github.com/will-s-hart/rsv-seasonality/pull/464)

In Region 1, refitting the donor harmonics at the lower common PCR concentration changed the 2017 calibrated linear gain from +0.21 to −0.51 log units. Harmonics led after calibration at the higher common concentration as well. [Matched scores and reproduction](../reports/2026-12-18_will_hhs1_common_concentration_refits.md) · [#465](https://github.com/will-s-hart/rsv-seasonality/pull/465)

Across both common-dispersion donor refit pairs, omitting each target calibration year in turn left harmonics ahead in all eight Okinawa comparisons by 0.50–72.12 log units. Region 1 switched to a linear lead of 0.16–1.41 log units in three of eight comparisons. Both Region 1 models lost log score relative to blind transfer for every omission. [Matched scores and reproduction](../reports/2026-12-19_will_common_dispersion_calibration_year.md) · [#514](https://github.com/will-s-hart/rsv-seasonality/pull/514)

Retained-location folds: zero-lag linear weather beat harmonics on the 2017 score at all 12 retained location–fold pairs, and all eight fold fits met the gradient criterion. [Report](../reports/2026-12-15_will_pilot_retained_fold_fits.md) (#412). The freeze proposal is #411.

In Hokkaido, the alternate qualified harmonic endpoint was 15.01 training log units worse on the retained locations. On the same 52 target weeks in 2017, it narrowed the linear lead from +274.40 to +186.46 blind and from +334.59 to +251.76 after calibration. [Report and reproduction](../reports/2026-12-19_will_hokkaido_harmonic_fit_pin.md) · [#508](https://github.com/will-s-hart/rsv-seasonality/pull/508)

On 52 complete 2017 Region 5 target weeks, linear weather led by 88.15 log units blind and 58.28 after calibration with either saved two-pair harmonic endpoint. The 24-start harmonic fit gained 4.72 retained training log units, while its Region 5 scores changed by less than 0.000005 log units in both modes. [Report and reproduction](../reports/2026-12-19_will_hhs5_harmonic_fit_pin.md) · [#512](https://github.com/will-s-hart/rsv-seasonality/pull/512)

Increasing harmonic starts from 8 to 24 gained 12.80 retained training log units in hold-Region 1 and reproduced the hold-Okinawa objective to numerical precision. On 52 complete 2017 weeks per target, linear weather’s gains stayed at −109.59 blind and +141.26 calibrated in Okinawa and −18.72 blind and +15.26 calibrated in Region 1. [Matched scores and reproduction](../reports/2026-12-19_will_okinawa_hhs1_harmonic_fit_pins.md) · [#515](https://github.com/will-s-hart/rsv-seasonality/pull/515)

With both primary models trained through 2015, harmonics led in Okinawa and HHS Region 1 in 2016. Linear weather led in all four locations in 2017 with the same saved fits. [Earlier temporal sensitivity](../reports/2026-12-17_will_early_temporal_score_sensitivity.md) · [#449](https://github.com/will-s-hart/rsv-seasonality/pull/449)

With the through-2015 linear fit fixed, the 2017 actual-minus-profile score signs matched the through-2016 fit at all four locations. The sign changed between 2016 and 2017 in Okinawa (+1.62 to −4.63) and HHS Region 1 (−1.52 to +16.90). The repeated profile preserved the original linear-versus-harmonic winner in all eight location-years. [Matched scores and reproduction](../reports/2026-12-18_will_earlier_temporal_weather_anomalies.md) · [#481](https://github.com/will-s-hart/rsv-seasonality/pull/481)

Refitting through 2015 to repeating seasonal weather preserved the linear-versus-harmonic winner in all eight location-years. The refit led harmonics in Hokkaido and Region 5 in 2016 and all four locations in 2017, with gains from +18.60 to +174.20 that year. Measured weather retained the same ordering against both profile forecasts. [Refitted scores and reproduction](../reports/2026-12-18_will_earlier_temporal_seasonal_profile_refit.md) · [#484](https://github.com/will-s-hart/rsv-seasonality/pull/484)

The refitted seasonal profile led harmonics in six of eight location-years at its own dispersion and only in Okinawa in 2017 at either common dispersion (+7.98 or +7.01 log units). Measured versus refitted weather kept all eight ordering signs at both common values. [Scores and reproduction](../reports/2026-12-18_will_earlier_temporal_profile_common_dispersion.md) · [#485](https://github.com/will-s-hart/rsv-seasonality/pull/485)

Refitting the through-2015 seasonal profile at both fixed harmonic dispersion values preserved all eight shared-dispersion winners. Okinawa in 2017 remained the only profile win, with a +5.85 log-unit gain after refitting compared with +7.98 for the fixed forecast. [Matched scores and reproduction](../reports/2026-12-18_will_earlier_temporal_profile_fixed_dispersion_refit.md) · [#486](https://github.com/will-s-hart/rsv-seasonality/pull/486)

Training through 2014 gave linear weather 10 of 12 annual location wins across 2015–2017. Okinawa moved from −20.36 and −19.79 in 2015–2016 to +25.59 in 2017. On the same 2016 weeks, HHS Region 1’s linear gain was +26.90 with fits through 2014 and −23.46 with fits through 2015. [Earlier training origin](../reports/2026-12-17_will_temporal_scores_through_2014.md) · [#454](https://github.com/will-s-hart/rsv-seasonality/pull/454)

After omitting the 210 native training weeks with a 2015 midpoint and advancing the daily state through all of 2015, linear weather still led in all four locations in 2017. Its Hokkaido and Okinawa leads rose to +173.46 and +29.43 log units, while its HHS Region 1 and Region 5 leads fell to +37.19 and +16.94. [Matched scores and reproduction](../reports/2026-12-19_will_temporal_omit_2015_outcomes.md) · [#495](https://github.com/will-s-hart/rsv-seasonality/pull/495)

With same-country donor fits and target multipliers held fixed through 2015, Region 1’s linear gain changed from −24.79 blind and +15.88 calibrated in 2016 to +2.01 and +68.33 in 2017. The Okinawa calibrated pair was unavailable in both years. [Fixed-origin transfer scores and reproduction](../reports/2026-12-18_will_fixed_origin_transfer_years.md) · [#458](https://github.com/will-s-hart/rsv-seasonality/pull/458)

Adding 2016 target calibration weeks lowered the earlier Okinawa linear fit’s NB2 log-multiplier root from 4.237 to 4.157. Both roots exceed the +4 bound. The donor fit through 2016 qualified using target weeks through 2015 and gave linear weather a +159.11 calibrated gain on the same 52 weeks in 2017. [Crossed fitting and calibration windows](../reports/2026-12-18_will_transfer_calibration_vs_fit_window.md) · [#459](https://github.com/will-s-hart/rsv-seasonality/pull/459)

On Okinawa’s 52 temporal tuning weeks, linear weather led harmonics by 5.94 log units with the configured fit and 6.43 with an alternate harmonic warm start. Only the final 13-week block favored linear weather in both comparisons. Omitting it reversed both rankings. [Block scores and reproduction](../reports/2026-12-17_will_okinawa_tuning_blocks.md) · [#446](https://github.com/will-s-hart/rsv-seasonality/pull/446)

Across all 40 consecutive 13-week omissions from the 2017 tuning scores at fit-specific NB2 shapes, linear weather still led in Hokkaido with either harmonic fit. In Okinawa, eight late omissions favored harmonics with both fits. The sole fit-dependent winner followed the 7 August–5 November omission, with a linear gain of −0.10 log units against the configured harmonics and +0.32 against the warm start. [Matched scores and reproduction](../reports/2026-12-20_will_japan_tuning_windows.md) · [#522](https://github.com/will-s-hart/rsv-seasonality/pull/522)

Continuing the CDC-unflagged temporal linear fit reduced its training gradient from `3.69e-4` to `2.89e-10`. Linear weather still led all four locations on the same 52 complete 2017 weeks per location. The continued gains were +39.90 in Region 1 and +7.41 in Region 5, compared with +48.76 and +21.91 at baseline. [Screen sensitivity and reproduction](../reports/2026-12-18_will_unflagged_pcr_screen_continuation.md) · [#460](https://github.com/will-s-hart/rsv-seasonality/pull/460)

Configured training and tuning reproduced all per-location training log likelihoods and 2017 scores exactly for the temporal comparison and four retained-location folds. All ten fits met the `1e-4` gradient criterion. [Results and reproduction](https://github.com/will-s-hart/rsv-seasonality/pull/432)

Moving both infection-to-report kernels two days later and refitting preserved the linear lead on all four sets of 52 complete 2017 weeks. Hokkaido’s margin widened from +132.53 to +160.67 log units, while the other three changed by less than half a log unit. Both shifted fits met P8. [Matched scores and reproduction](../reports/2026-12-19_will_temporal_reporting_delay.md) · [#494](https://github.com/will-s-hart/rsv-seasonality/pull/494)

With the configured linear fit fixed, actual 2017 weather scored +0.99, −1.51, +8.93 and +7.16 log units over the training-average seasonal profile in Hokkaido, Okinawa, Region 1 and Region 5, respectively. The repeated-profile linear fit still led harmonics at all four locations on the same 52 weeks per location. [Matched scores and reproduction](../reports/2026-12-18_will_temporal_weather_anomalies.md) · [#477](https://github.com/will-s-hart/rsv-seasonality/pull/477)

Replacing 2017 target weather with its 2013–2016 mean seasonal profile preserved the same-country linear lead over harmonics in Hokkaido (+274.57 blind and +333.38 calibrated) and HHS Region 5 (+62.19 and +31.64). Measured weather changed the Hokkaido scores by −0.17 and +1.21 log units and added +25.96 and +26.64 in Region 5. [Matched scores and reproduction](../reports/2026-12-19_will_same_country_target_weather_profile.md) · [#517](https://github.com/will-s-hart/rsv-seasonality/pull/517)

Both same-country linear-weather rank reversals persisted with the target’s 2013–2016 seasonal profile. The profile scores trailed harmonics blind and led after calibration in Okinawa (−225.52 and +117.65 log units) and HHS Region 1 (−8.30 and +10.49). Measured 2017 weather changed the two linear scores by +115.93 and +23.62 in Okinawa and by −10.43 and +4.77 in Region 1. [Matched scores and reproduction](../reports/2026-12-20_will_same_country_weather_rank_reversals.md) · [#523](https://github.com/will-s-hart/rsv-seasonality/pull/523)

Fitting each reporting multiplier directly on the same 52 measured-weather tuning weeks left linear weather ahead by 115.37 log units in Okinawa and harmonics ahead by 17.84 in HHS Region 1. Relative to the 2013–2016 scales, the 2017 fit gained 41.08 log units for harmonics and 15.19 for linear weather in Okinawa, and 69.85 and 36.75 in Region 1. The 2017 fits are in-sample diagnostics. [Matched scores and reproduction](../reports/2026-12-20_will_2017_reporting_scale_transport.md)

In the final 13 complete US weeks of 2017, measured weather added +9.50 and +8.91 log units over the repeated profile in HHS Regions 1 and 5 at fit-specific dispersion. The corresponding profile leads over harmonics were +44.96 and +27.80. At the common harmonic concentration, the measured-weather increments were +16.21 and +15.81, with profile leads of +5.17 and +14.66. The saved linear fit trained at that anchor gave measured-weather increments of +18.04 and +19.20, with late profile leads of +1.91 and +8.87. [Matched block scores and reproduction](../reports/2026-12-19_will_late_us_weather_anomalies.md) · [#502](https://github.com/will-s-hart/rsv-seasonality/pull/502)

Refitting linear weather to the same repeated seasonal profile still gave 2017 gains over harmonics at all four locations (+122.09 in Hokkaido, +10.81 in Okinawa, +30.27 in Region 1 and +5.71 in Region 5). The saved actual-weather linear fit led the refit in Hokkaido and both US regions. [Refitted scores and reproduction](../reports/2026-12-18_will_temporal_seasonal_profile_refit.md) · [#479](https://github.com/will-s-hart/rsv-seasonality/pull/479)

At the common harmonic dispersions, measured weather outscored the full-origin refitted seasonal profile by +32.97 and +29.84 log units across 52 complete 2017 weeks in HHS Regions 1 and 5, respectively. The gains were +36.84 and +36.22 in the final 13 weeks. The refitted profile led harmonics only in Okinawa (+8.09). [Matched scores and reproduction](../reports/2026-12-19_will_full_origin_profile_common_dispersion.md) · [#516](https://github.com/will-s-hart/rsv-seasonality/pull/516)

Four calendar pairs instead of two changed the 2017 log scores by −46.57 in Hokkaido, −2.72 in Okinawa, +6.19 in HHS Region 1 and +18.83 in Region 5. Actual linear still led on all four sets of 52 weeks, with gains from +3.08 in Region 5 to +179.10 in Hokkaido. [Report and reproduction](../reports/2026-12-19_will_temporal_four_harmonics.md) · [#493](https://github.com/will-s-hart/rsv-seasonality/pull/493)

At the shared dispersions from the linear fit, linear weather led in all four locations against the fixed four-pair calendar forecast. After the calendar refit, Hokkaido again favored the calendar (11.63 log units, compared with 28.76 at the two-pair dispersion), while linear led in Okinawa (+3.37), Region 1 (+10.15) and Region 5 (+7.24). [Matched scores and reproduction](../reports/2026-12-19_will_four_harmonics_linear_dispersion.md) · [#510](https://github.com/will-s-hart/rsv-seasonality/pull/510)

At the common dispersion from the two-pair fit, four-pair harmonics led the saved linear forecast in Okinawa (0.49 log units) and Region 5 (1.31). After both refits, four-pair harmonics led in Hokkaido (28.76) and linear weather led in the other three locations. The constrained calendar fit reached 7.91 higher training log units than the saved unrestricted endpoint, so the refit comparison also reflects the optimiser endpoint. [Matched scores and reproduction](../reports/2026-12-19_will_four_harmonics_common_dispersion.md) · [#496](https://github.com/will-s-hart/rsv-seasonality/pull/496)

Releasing both dispersion parameters from the constrained four-pair fit raised its training log likelihood by 8.29 over the previous unrestricted fit and 0.38 over the constrained starting point. The continued fit met P8’s gradient cutoff. The pinned linear fit still led across the same 52 complete 2017 weeks per location, by +130.75 in Hokkaido, +11.51 in Okinawa, +51.53 in Region 1 and +21.74 in Region 5. [Matched scores and reproduction](../reports/2026-12-19_will_four_harmonics_unrestricted_continuation.md) · [#497](https://github.com/will-s-hart/rsv-seasonality/pull/497)

With synthetic counts from the four-pair calendar fit at common dispersion, linear weather beat the ordinary two-pair harmonics in zero of 36 qualified comparisons on 52 weeks each. Zero of nine qualified draws crossed 6.14 log units. The largest gain was −10.93, compared with −6.19 in the ten-draw two-pair control. [Paired scores and reproduction](../reports/2026-12-19_will_four_pair_calendar_null.md) · [#500](https://github.com/will-s-hart/rsv-seasonality/pull/500)

The four-location shared linear fit led the country-only linear fits in Hokkaido and both US regions, and the Japan-only fit led in Okinawa on the same 52 complete 2017 weeks per location. At the shared fit’s dispersion, the respective shared gains were +28.46, −4.71, +9.46 and +1.68 log units in Hokkaido, Okinawa, Region 1 and Region 5. [Matched scores and reproduction](../reports/2026-12-19_will_country_linear_pooling.md) · [#501](https://github.com/will-s-hart/rsv-seasonality/pull/501)

Refitting the two country linear trajectories at the joint fit’s dispersion preserved all four #501 rankings. The shared-fit gains were +28.15 in Hokkaido, −4.85 in Okinawa, +9.45 in Region 1 and +1.66 in Region 5 over 52 complete 2017 weeks each. [Matched scores and reproduction](../reports/2026-12-19_will_country_linear_common_dispersion_refit.md) · [#503](https://github.com/will-s-hart/rsv-seasonality/pull/503)

At common observation dispersion on the same 52 complete 2017 weeks per location, Hokkaido’s linear lead of +132.53 reversed (−8.13 and −3.27). Okinawa changed from +5.94 to −1.78 or +1.68. Linear weather still led both US regions at either common PCR concentration. [Report and reproduction](../reports/2026-12-17_will_temporal_common_dispersion.md) · [#451](https://github.com/will-s-hart/rsv-seasonality/pull/451)

At both common dispersions, replacing the configured two-pair harmonic fit with the higher-likelihood warm start flipped Hokkaido's 2017 linear gain from −8.13 to +7.00 and from −3.27 to +3.83 log units. The other three locations kept their winners at each anchor. [Matched scores and reproduction](../reports/2026-12-19_will_temporal_harmonic_pin_common_dispersion.md) · [#506](https://github.com/will-s-hart/rsv-seasonality/pull/506)

After refitting at those common dispersion values, Hokkaido’s linear-weather gain was −18.09 at the higher Japan NB2 shape and +4.79 at the lower shape. Gains remained positive at both US PCR concentrations, ranging from +10.97 to +12.54 in Region 1 and +8.30 to +11.95 in Region 5. [Report and reproduction](../reports/2026-12-18_will_temporal_constrained_dispersion.md) · [#455](https://github.com/will-s-hart/rsv-seasonality/pull/455)

Across 20 location-year comparisons with fits through 2014 or 2015, linear weather led 16 using each fit’s own dispersion, six at the common harmonic dispersion and seven at the common linear dispersion. Both Japanese locations had harmonic leads in 2017 at both common shapes and both earlier training origins. [Report and reproduction](../reports/2026-12-18_will_earlier_temporal_common_dispersion.md) · [#461](https://github.com/will-s-hart/rsv-seasonality/pull/461)

Configured synthetic recovery reproduced all four country-mixed location scores and all eight start diagnostics for harmonic-null draw 10, with 52 synthetic tuning weeks per location and a maximum absolute gradient of `5.28e-7`. [Results and reproduction](https://github.com/will-s-hart/rsv-seasonality/pull/435)

With a synthetic US PCR reporting-odds shift under harmonic forcing, all ten refit pairs met the gradient cutoff. Linear weather won two of 40 location comparisons, both in Region 1. Its largest gain was +5.35 log units on 52 matched tuning weeks, below 6.14. [US PCR shift report and reproduction](../reports/2026-12-17_will_us_pcr_null_benchmark.md) ([#453](https://github.com/will-s-hart/rsv-seasonality/pull/453))

With matched untreated synthetic counts under harmonic forcing, lowering US PCR concentration from July 2016 increased the paired median linear-weather gain by +6.17 in Region 1 and +6.04 in Region 5. Neither arm crossed 6.14 in the nine qualified draws. The largest shifted gain was +1.33 in Region 5. [Paired scores and reproduction](../reports/2026-12-18_will_us_pcr_dispersion_benchmark.md) · [#488](https://github.com/will-s-hart/rsv-seasonality/pull/488)

Extending the shifted harmonic fit for synthetic draw 3 from eight to 24 starts reduced its maximum absolute gradient from `1.328` to `1.21e-5`. Neither arm crossed 6.14 across all ten qualified paired draws. Lowering PCR concentration increased the linear-weather gain by a paired median of +6.57 in Region 1 and +7.30 in Region 5. [Matched draw and reproduction](../reports/2026-12-19_will_us_pcr_dispersion_draw3.md) · [#490](https://github.com/will-s-hart/rsv-seasonality/pull/490)

With fitted linear weather generating the expected reports, the same synthetic US PCR concentration decrease reduced the paired median linear gain by 3.26 log units in Region 1 and 5.24 in Region 5. Region 1 lost two linear wins. All nine qualified pairs crossed 6.14 somewhere in the US in both arms. [Paired scores and reproduction](../reports/2026-12-19_will_us_pcr_dispersion_linear_teacher.md) · [#491](https://github.com/will-s-hart/rsv-seasonality/pull/491)

With a synthetic July 2016 decrease in Japan NB2 shape under harmonic forcing, linear weather crossed 6.14 log units in one of 20 draws (+12.39 in Hokkaido), compared with zero of 20 with constant shape. The largest gain on the fresh shifted seed was +5.92. All 40 refit pairs passed the gradient cutoff. [Replication and reproduction](../reports/2026-12-18_will_japan_nb2_dispersion_benchmark.md) · [#457](https://github.com/will-s-hart/rsv-seasonality/pull/457)

On the same 52 complete 2017 weeks in each prefecture, scoring the saved means at either common late-2016 NB2 shape favoured harmonics by 3.10–4.67 log units in Hokkaido and linear weather by 0.96–1.74 in Okinawa. At each model’s own late shape, the linear gains were +41.80 and +1.66 with saved means and +20.95 and +1.29 after joint refitting. [Matched scores and reproduction](../reports/2026-12-19_will_japan_nb2_epoch.md) · [#504](https://github.com/will-s-hart/rsv-seasonality/pull/504)

With identical untreated synthetic counts, lowering Japan’s NB2 shape changed the linear-weather gain by a paired median of +13.37 in Hokkaido and +9.67 in Okinawa. Neither arm crossed 6.14 in the eight matched draws with qualified fits. The largest shifted gain was +0.12 in Hokkaido. [Matched comparison and reproduction](../reports/2026-12-18_will_japan_nb2_dispersion_matched_counts.md) · [#462](https://github.com/will-s-hart/rsv-seasonality/pull/462)

With fitted linear weather generating synthetic observations, a July 2016 decrease in Japan NB2 shape reduced linear wins from 32 to 26 of 36 matched location–draw comparisons, including five reversals in Okinawa and one in Hokkaido. [Paired scores and reproduction](../reports/2026-12-18_will_japan_nb2_dispersion_linear_teacher.md) · [#467](https://github.com/will-s-hart/rsv-seasonality/pull/467)

With one-week autocorrelation of 0.5 in Japan’s synthetic latent reporting rates and matched NB2 marginals, harmonics led all 36 qualified location comparisons in each arm. The largest linear gains were −8.20 with independent noise and −7.89 with persistence. Neither arm crossed 6.14. [Paired results and reproduction](../reports/2026-12-18_will_japan_persistent_reporting_noise.md) · [#468](https://github.com/will-s-hart/rsv-seasonality/pull/468)

Under the synthetic harmonic null with US PCR latent Gaussian autocorrelation of 0.5 at one native week, linear weather won 2 of 36 qualified location comparisons with persistence and 0 of 36 with independent noise. The largest gains were +2.30 and −5.44 log units, respectively. Zero of nine qualified draws in either arm crossed 6.14. [Paired scores and reproduction](../reports/2026-12-19_will_us_pcr_persistent_reporting_noise.md) · [#492](https://github.com/will-s-hart/rsv-seasonality/pull/492)

Under fitted linear weather with latent Japan reporting autocorrelation of 0.5 at one week, linear wins fell from 36 to 34 of 40 matched comparisons. Okinawa lost three wins and Hokkaido gained one. All ten qualified draws crossed 6.14 log units in HHS Region 5 in both arms. [Paired scores and reproduction](../reports/2026-12-18_will_japan_persistent_reporting_linear_teacher.md) · [#480](https://github.com/will-s-hart/rsv-seasonality/pull/480)

At each model’s late-2016 PCR concentration, linear weather’s 2017 gain fell from +48.76 to +28.93 log units in Region 1 and from +21.91 to +14.61 in Region 5. Linear led by 14.21–15.47 log units at either common late-training concentration on the same 52 complete weeks per region. [Matched scores and reproduction](../reports/2026-12-19_will_pcr_concentration_epoch.md) · [#489](https://github.com/will-s-hart/rsv-seasonality/pull/489)

Jointly refitting the mean trajectories and the July 2016 PCR concentration split changed linear weather's 2017 gains from +28.93 to +26.59 log units in Region 1 and from +14.61 to +17.63 in Region 5. Both US gains remained above the 6.14-log-unit descriptive benchmark. [Matched scores and reproduction](../reports/2026-12-19_will_pcr_epoch_joint_refit.md) · [#498](https://github.com/will-s-hart/rsv-seasonality/pull/498)

Linear weather led both US regions over all 52 tuning weeks under each of three PCR concentration rules. Late-year 13-week omissions reversed all six comparisons. At each fit’s own concentration, omitting 1 October–30 December changed gains from +48.76 to −5.70 in Region 1 and from +21.91 to −14.80 in Region 5. [All 40 omissions per comparison and reproduction](../reports/2026-12-19_will_us_tuning_blocks.md) · [#499](https://github.com/will-s-hart/rsv-seasonality/pull/499)

## M5. Held-out evaluation

None before the freeze ([R5](decisions.md#reset-14-december-2026)).
