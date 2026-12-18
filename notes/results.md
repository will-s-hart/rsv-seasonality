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

In a synthetic same-country transfer experiment with a shared neural response, harmonics had the highest mean calibrated score in the Midwest example on two training draws and shared neural on the third. The mixed network recovered the daily forcing most closely on the first two draws. Each eligible fit was scored on 2,000 fresh sets of 2017 observations. [Transfer and recovery handoff](../reports/2026-12-18_torkel_codex.md)

On Okinawa pilot weather, harmonics won all 2,000 blind and calibrated redraws per draw across three synthetic training draws. Shared neural recovered daily forcing most closely in all three gradient-qualified blind comparisons. Its only calibration-qualified draw, draw 2, had forcing RMSE 0.32045 in the refit and scored 205.19 log units below harmonics. [Report and reproduction](../reports/2026-12-18_will_okinawa_pilot_weather_transfer.md) · [#475](https://github.com/will-s-hart/rsv-seasonality/pull/475)

On the regenerated synthetic Okinawa draw 2, harmonics won all 2,000 redraws both blind and with the teacher’s reporting scale and NB2 shape. With the teacher’s opening state and reference intercept as well, harmonics won 1,953 redraws, linear weather won 25 and shared neural won 22. Harmonics led shared neural by 33.05 mean log units, and shared neural had the smallest daily forcing error. [Report and reproduction](../reports/2026-12-18_will_okinawa_known_nuisance.md) · [#478](https://github.com/will-s-hart/rsv-seasonality/pull/478)

Continuing three shared-neural starts on synthetic Okinawa draw 2 produced two returns to the selected fit and one distinct fit. The distinct fit had forcing RMSE 0.48772, had no interior calibration root, and scored −703.06 with known target parameters. Harmonics led the known-target mean for all four endpoints. [Matched scores and reproduction](../reports/2026-12-18_will_okinawa_transfer_start_sensitivity.md) · [#487](https://github.com/will-s-hart/rsv-seasonality/pull/487)

On pilot weather and native exposures with a known shared-neural response, shared neural had the closest daily forcing and highest mean calibrated Region 5 score in all three synthetic draws. Linear weather led the blind score on draw 3. [Report and reproduction](../reports/2026-12-18_will_pilot_weather_transfer_forcing.md) · [#466](https://github.com/will-s-hart/rsv-seasonality/pull/466)

One same-country reporting multiplier fitted on complete 2013–2016 target weeks reversed two empirical 2017 target rankings. Linear weather gained +141.26 log units in Okinawa and +15.26 in Region 1 after calibration, from −109.59 and −18.72 when blind. Both Region 1 scores fell. [Report and reproduction](../reports/2026-12-17_will_same_country_calibration_tuning.md) (#448) Omitting one calibration year at a time preserved both reversals. The calibrated 2017 linear-weather lead ranged from +112.79 to +159.11 in Okinawa and from +9.39 to +22.21 in Region 1. [Year omission and reproduction](../reports/2026-12-17_will_calibration_year_influence.md) (#452)

Retained-location folds: zero-lag linear weather beat harmonics on the 2017 score at all 12 retained location–fold pairs, and all eight fold fits met the gradient criterion. [Report](../reports/2026-12-15_will_pilot_retained_fold_fits.md) (#412). The freeze proposal is #411.
With both primary models trained through 2015, harmonics led in Okinawa and HHS Region 1 in 2016. Linear weather led in all four locations in 2017 with the same saved fits. [Earlier temporal sensitivity](../reports/2026-12-17_will_early_temporal_score_sensitivity.md) · [#449](https://github.com/will-s-hart/rsv-seasonality/pull/449)

Training through 2014 gave linear weather 10 of 12 annual location wins across 2015–2017. Okinawa moved from −20.36 and −19.79 in 2015–2016 to +25.59 in 2017. On the same 2016 weeks, HHS Region 1’s linear gain was +26.90 with fits through 2014 and −23.46 with fits through 2015. [Earlier training origin](../reports/2026-12-17_will_temporal_scores_through_2014.md) · [#454](https://github.com/will-s-hart/rsv-seasonality/pull/454)

On Okinawa’s 52 temporal tuning weeks, linear weather led harmonics by 5.94 log units with the configured fit and 6.43 with an alternate harmonic warm start. Only the final 13-week block favored linear weather in both comparisons. Omitting it reversed both rankings. [Block scores and reproduction](../reports/2026-12-17_will_okinawa_tuning_blocks.md) · [#446](https://github.com/will-s-hart/rsv-seasonality/pull/446)

Configured training and tuning reproduced all per-location training log likelihoods and 2017 scores exactly for the temporal comparison and four retained-location folds. All ten fits met the `1e-4` gradient criterion. [Results and reproduction](https://github.com/will-s-hart/rsv-seasonality/pull/432)

At common observation dispersion on the same 52 complete 2017 weeks per location, Hokkaido’s linear lead of +132.53 reversed (−8.13 and −3.27). Okinawa changed from +5.94 to −1.78 or +1.68. Linear weather still led both US regions at either common PCR concentration. [Report and reproduction](../reports/2026-12-17_will_temporal_common_dispersion.md) · [#451](https://github.com/will-s-hart/rsv-seasonality/pull/451)

Configured synthetic recovery reproduced all four country-mixed location scores and all eight start diagnostics for harmonic-null draw 10, with 52 synthetic tuning weeks per location and a maximum absolute gradient of `5.28e-7`. [Results and reproduction](https://github.com/will-s-hart/rsv-seasonality/pull/435)

With a synthetic US PCR reporting-odds shift under harmonic forcing, all ten refit pairs met the gradient cutoff. Linear weather won two of 40 location comparisons, both in Region 1. Its largest gain was +5.35 log units on 52 matched tuning weeks, below 6.14. [US PCR shift report and reproduction](../reports/2026-12-17_will_us_pcr_null_benchmark.md) ([#453](https://github.com/will-s-hart/rsv-seasonality/pull/453))

## M5. Held-out evaluation

None before the freeze ([R5](decisions.md#reset-14-december-2026)).
