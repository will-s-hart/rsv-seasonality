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
- **Synthetic checks behind the M4 sensitivities** (harmonic forcing unless fitted linear weather generated the data; 6.14 log units is the descriptive benchmark):
  - US PCR reporting shift and dispersion ([#453](https://github.com/will-s-hart/rsv-seasonality/pull/453), [#488](https://github.com/will-s-hart/rsv-seasonality/pull/488), [#490](https://github.com/will-s-hart/rsv-seasonality/pull/490), [#491](https://github.com/will-s-hart/rsv-seasonality/pull/491)): with a reporting-odds shift, linear weather’s largest gain was +5.35 log units, below 6.14. With lowered PCR concentration, neither arm crossed 6.14 across all ten qualified paired draws. With fitted linear weather generating the data, the decrease reduced the paired median linear gain by 3.26 log units in Region 1 and 5.24 in Region 5.
  - US PCR persistent reporting ([#492](https://github.com/will-s-hart/rsv-seasonality/pull/492)): linear weather won 2 of 36 qualified location comparisons with persistence and 0 of 36 with independent noise. Zero of nine qualified draws in either arm crossed 6.14.
  - Japan NB2 dispersion ([#457](https://github.com/will-s-hart/rsv-seasonality/pull/457), [#462](https://github.com/will-s-hart/rsv-seasonality/pull/462), [#467](https://github.com/will-s-hart/rsv-seasonality/pull/467)): a July 2016 decrease in shape let linear weather cross 6.14 log units in one of 20 draws (+12.39 in Hokkaido), compared with zero of 20 with constant shape. With fitted linear weather generating the data, linear wins fell from 32 to 26 of 36 matched location–draw comparisons.
  - Japan persistent reporting ([#468](https://github.com/will-s-hart/rsv-seasonality/pull/468), [#480](https://github.com/will-s-hart/rsv-seasonality/pull/480)): harmonics led all 36 qualified location comparisons in each arm, with largest linear gains of −8.20 with independent noise and −7.89 with persistence. With fitted linear weather generating the data, linear wins fell from 36 to 34 of 40 matched comparisons.
  - Four-pair calendar null ([#500](https://github.com/will-s-hart/rsv-seasonality/pull/500)): linear weather beat the ordinary two-pair harmonics in zero of 36 qualified comparisons. The largest gain was −10.93, compared with −6.19 in the ten-draw two-pair control.
  - Configured recovery replay ([#435](https://github.com/will-s-hart/rsv-seasonality/pull/435)): reproduced all four country-mixed location scores and all eight start diagnostics for harmonic-null draw 10, with a maximum absolute gradient of `5.28e-7`.

## M4. Pilot freeze

Empirical. The freeze proposal ([#411](https://github.com/will-s-hart/rsv-seasonality/pull/411)) compares zero-lag linear weather with location-specific two-pair harmonics. Against the selected 24-start temporal harmonic fit, linear weather gained +132.53 in Hokkaido, +5.94 in Okinawa, +48.76 in Region 1 and +21.91 in Region 5 on 52 complete 2017 weeks per location ([#412](https://github.com/will-s-hart/rsv-seasonality/pull/412)). The descriptive benchmark for preferring linear weather locally is 6.14 log units per 52 tuning weeks ([#407](https://github.com/will-s-hart/rsv-seasonality/pull/407)).

Retained-location folds: zero-lag linear weather beat harmonics on the 2017 score at all 12 retained location–fold pairs, and all eight fold fits met the gradient criterion. [Report](../reports/2026-12-15_will_pilot_retained_fold_fits.md) ([#412](https://github.com/will-s-hart/rsv-seasonality/pull/412)).

Configured training and tuning reproduced all per-location training log likelihoods and 2017 scores exactly for the temporal comparison and four retained-location folds; all ten fits met the `1e-4` gradient criterion ([#432](https://github.com/will-s-hart/rsv-seasonality/pull/432)).

Sensitivity of the 2017 ranking of linear weather against harmonics, in log units on the same complete 2017 weeks unless stated. Each PR gives the report and the command that reproduces it.

| Sensitivity | Key results | PRs |
| --- | --- | --- |
| Common dispersion | At common observation dispersion, Hokkaido’s linear lead of +132.53 reversed (−8.13 and −3.27); linear weather still led both US regions. After refitting, Hokkaido’s gain was −18.09 at the higher Japan NB2 shape and +4.79 at the lower shape. | [#451](https://github.com/will-s-hart/rsv-seasonality/pull/451), [#455](https://github.com/will-s-hart/rsv-seasonality/pull/455), [#506](https://github.com/will-s-hart/rsv-seasonality/pull/506) |
| Harmonic fit pins and starts | In the hold-Hokkaido fold, the alternate qualified harmonic endpoint narrowed the linear lead from +274.40 to +186.46 blind and from +334.59 to +251.76 after calibration. At both common dispersions, the higher-likelihood harmonic warm start flipped Hokkaido’s gain from −8.13 to +7.00 and from −3.27 to +3.83. | [#508](https://github.com/will-s-hart/rsv-seasonality/pull/508), [#512](https://github.com/will-s-hart/rsv-seasonality/pull/512), [#515](https://github.com/will-s-hart/rsv-seasonality/pull/515), [#506](https://github.com/will-s-hart/rsv-seasonality/pull/506) |
| 13-week block omissions | Omitting Okinawa’s final 13-week block reversed both rankings. Late-year US omissions reversed all six comparisons; at each fit’s own concentration, omitting 1 October–30 December changed gains from +48.76 to −5.70 in Region 1 and from +21.91 to −14.80 in Region 5. | [#446](https://github.com/will-s-hart/rsv-seasonality/pull/446), [#499](https://github.com/will-s-hart/rsv-seasonality/pull/499) |
| Seasonal-profile weather | With the configured linear fit fixed, actual 2017 weather scored +0.99, −1.51, +8.93 and +7.16 over the training-average seasonal profile in Hokkaido, Okinawa, Region 1 and Region 5. At the common harmonic dispersions, the full-origin refitted profile led harmonics only in Okinawa (+8.09). | [#477](https://github.com/will-s-hart/rsv-seasonality/pull/477), [#479](https://github.com/will-s-hart/rsv-seasonality/pull/479), [#484](https://github.com/will-s-hart/rsv-seasonality/pull/484), [#485](https://github.com/will-s-hart/rsv-seasonality/pull/485), [#486](https://github.com/will-s-hart/rsv-seasonality/pull/486), [#502](https://github.com/will-s-hart/rsv-seasonality/pull/502), [#516](https://github.com/will-s-hart/rsv-seasonality/pull/516), [#517](https://github.com/will-s-hart/rsv-seasonality/pull/517) |
| Reporting delay | Moving both infection-to-report kernels two days later preserved the linear lead at all four locations; Hokkaido’s margin widened from +132.53 to +160.67. | [#494](https://github.com/will-s-hart/rsv-seasonality/pull/494) |
| Four calendar pairs | Actual linear still led at all four locations, with gains from +3.08 in Region 5 to +179.10 in Hokkaido. After both refits at the two-pair fit’s common dispersion, four-pair harmonics led in Hokkaido (28.76) and linear weather led in the other three. | [#493](https://github.com/will-s-hart/rsv-seasonality/pull/493), [#496](https://github.com/will-s-hart/rsv-seasonality/pull/496), [#497](https://github.com/will-s-hart/rsv-seasonality/pull/497), [#510](https://github.com/will-s-hart/rsv-seasonality/pull/510) |
| Same-country calibration | One reporting multiplier reversed two rankings: linear weather gained +141.26 in Okinawa and +15.26 in Region 1 after calibration, from −109.59 and −18.72 blind. With common-dispersion donor refits, omitting each calibration year left harmonics ahead in all eight Okinawa comparisons; Region 1 switched to a linear lead in three of eight. | [#448](https://github.com/will-s-hart/rsv-seasonality/pull/448), [#452](https://github.com/will-s-hart/rsv-seasonality/pull/452), [#456](https://github.com/will-s-hart/rsv-seasonality/pull/456), [#464](https://github.com/will-s-hart/rsv-seasonality/pull/464), [#465](https://github.com/will-s-hart/rsv-seasonality/pull/465), [#514](https://github.com/will-s-hart/rsv-seasonality/pull/514) |
| Dispersion epochs | At each model’s late-2016 PCR concentration, the linear gain fell from +48.76 to +28.93 in Region 1 and from +21.91 to +14.61 in Region 5. At either common late-2016 NB2 shape, the saved means favoured harmonics by 3.10–4.67 in Hokkaido and linear weather by 0.96–1.74 in Okinawa. | [#489](https://github.com/will-s-hart/rsv-seasonality/pull/489), [#498](https://github.com/will-s-hart/rsv-seasonality/pull/498), [#504](https://github.com/will-s-hart/rsv-seasonality/pull/504) |
| Earlier training origins | Trained through 2015, harmonics led in Okinawa and Region 1 in 2016, and linear weather led in all four locations in 2017. Across 20 location-years with fits through 2014 or 2015, linear weather led 16 at each fit’s own dispersion, six at the common harmonic dispersion and seven at the common linear dispersion. | [#449](https://github.com/will-s-hart/rsv-seasonality/pull/449), [#454](https://github.com/will-s-hart/rsv-seasonality/pull/454), [#461](https://github.com/will-s-hart/rsv-seasonality/pull/461), [#481](https://github.com/will-s-hart/rsv-seasonality/pull/481), [#495](https://github.com/will-s-hart/rsv-seasonality/pull/495) |
| Transfer windows | With same-country donor fits and target multipliers fixed through 2015, Region 1’s linear gain changed from −24.79 blind and +15.88 calibrated in 2016 to +2.01 and +68.33 in 2017. Okinawa’s earlier linear-fit NB2 log-multiplier roots (4.237 and 4.157) both exceed the +4 bound. | [#458](https://github.com/will-s-hart/rsv-seasonality/pull/458), [#459](https://github.com/will-s-hart/rsv-seasonality/pull/459) |
| Country pooling | The four-location shared linear fit led the country-only fits in Hokkaido and both US regions, and the Japan-only fit led in Okinawa. The shared gains were +28.46, −4.71, +9.46 and +1.68 in Hokkaido, Okinawa, Region 1 and Region 5; refitting the country trajectories at the joint fit’s dispersion preserved all four rankings. | [#501](https://github.com/will-s-hart/rsv-seasonality/pull/501), [#503](https://github.com/will-s-hart/rsv-seasonality/pull/503) |
| Screens | Continuing the CDC-unflagged linear fit kept linear weather ahead at all four locations, with gains of +39.90 in Region 1 and +7.41 in Region 5, compared with +48.76 and +21.91 at baseline. | [#460](https://github.com/will-s-hart/rsv-seasonality/pull/460) |

The full list of M4 sensitivity results is in the PR list of [#108](https://github.com/will-s-hart/rsv-seasonality/issues/108).

## M5. Held-out evaluation

None before the freeze ([R5](decisions.md#reset-14-december-2026)).

## M6. Interpretation

Empirical. On the 2013–2016 training weather, 87 of 133 occupied temperature–specific-humidity cells contain days from both Japan and the US at a resolution of 2 °C by 1 g/kg. Okinawa has 911 of its 1,461 days in those shared cells, compared with 1,448 in Hokkaido, 1,373 in HHS Region 1 and 1,402 in HHS Region 5. These counts describe daily weather coverage at the stated resolution. [#535](https://github.com/will-s-hart/rsv-seasonality/pull/535)
