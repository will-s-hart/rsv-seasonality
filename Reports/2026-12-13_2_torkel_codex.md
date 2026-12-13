# A measured starting score for a separate climate response in each pilot location

13 December 2026 · Source commit `ac77256f042d7caadbda956356716a8c35d783b5` · [Climate identifiability #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)

**Hokkaido and Okinawa favour different saved fits even though both use the same Japanese observation law.** Giving each prefecture its better set of fitted parameters, while keeping both US trajectories together, yields a feasible starting score for a UDE with a separate pair of climate weights per location. Across two opening-history ceilings and two US PCR laws, this improves on the best published mixed-model score by about 0.44–0.89 training log units on the same 830 weeks. The gain measures what these particular parameter sets achieve. The optimum and the evidence for distinct local climate responses remain open. [Prefecture scores](2026-12-10_will_pilot_japan_profile_scores.md) · [Four-location scores](2026-12-10_will_pilot_joint_training_scores.md)

| Opening ceiling | US PCR law | Shared fit at country equality | Best reported mixed fit across both paths | Separate-location starting score | Gain over mixed |
| ---: | --- | ---: | ---: | ---: | ---: |
| 0.020 | Binomial | −5,568.60 | −5,290.55 | −5,289.8 | 0.755 |
| 0.020 | Beta-binomial | −3,499.18 | −3,370.83 | −3,370.4 | 0.442 |
| 0.005 | Binomial | −5,596.44 | −5,316.47 | −5,315.6 | 0.893 |
| 0.005 | Beta-binomial | −3,503.67 | −3,380.47 | −3,379.9 | 0.595 |

All entries use the four-location receiving replays, contemporaneous weather, the baseline screen and reported PCR tests as background. The mixed model shares the temperature-feature weight across locations and gives Japan and the US their own joint temperature–humidity weights. Country equality shares both weights. The separate-location calculation allows both weights to vary by location while retaining the same hidden features and four-location weather scaling. [Model definitions](../notes/modelling-methodology.md#what-the-training-weather-can-identify-in-the-two-feature-ude) · [Training inputs and exposure](2026-12-10_will_training_profile_input_receipt.md)

## How to reproduce the starting score

Use index 4 on the direct country-contrast grid from both PCR fits at the same opening ceiling. Both fits score Japan with NB2 shape 15. Switching from the binomial fit's parameters to the beta-binomial fit's parameters changes the Japanese log score by **−0.732 in Hokkaido and +0.755 in Okinawa** at the wide ceiling, and by **−1.035 and +0.893** at the narrow ceiling. Take Hokkaido's climate weights, local intercept, opening and reporting parameters from the binomial fit and Okinawa's from the beta-binomial fit. Take both US locations, including any fitted common PCR concentration, from the fit for the law being evaluated. Each location then reproduces its donor's daily trajectory and weekly masses under the same fixed renewal and observation settings. Summing those masses gives the candidate score. Separate weights by country alone would still require the two Japanese prefectures to use the same pair. [Index-specific Japan differences](2026-12-10_will_pilot_japan_profile_scores.md) · [Receiving recurrence replay](2026-12-09_6_will_codex.md#independent-receiving-replay-of-the-first-training-profiles)

For example, the wide beta-binomial index-4 total is −3,371.12. Substituting Hokkaido adds 0.732, giving −3,370.388 from the displayed inputs. The mixed fit already reaches −3,370.83 on the weak-axis path, so the gain over that fit is about 0.442. The table uses rounded published totals and prefecture differences. The wide binomial equality fit and narrow beta-binomial index-4 fit carry maximum-gradient flags of `3.62e-3` and `1.36e-4`, respectively. Both flags matter when comparing optimised scores. [Profile totals](2026-12-10_will_pilot_joint_training_scores.md) · [Convergence checks](2026-12-10_will_pilot_profile_start_receipt.md)

**Blocker and next fit.** The public ERA5 manifest records the verified Japan and US delivery. The stage lacks the continuous regional CSV, weekly panel and saved profile parameters. This run checked the published score arithmetic. It did not execute Julia or score held outcomes. Torkel can replay the parameter combination on the pinned inputs, check all 830 weekly masses against their donor rows before optimisation, then fit the separate-location and mixed models from multiple starts with the same local nuisance parameters free. Will can reconcile the four location totals and fit flags. The small starting gains alone do not distinguish a climate-weight difference from a better local nuisance fit. [Weather inventory for #22](../data/analysis-inputs.toml) · [Producing fit and outstanding files](https://github.com/will-s-hart/rsv-seasonality/pull/212) · [Joint release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Publication record

Starting commit `ac77256f042d7caadbda956356716a8c35d783b5`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-13-location-specific-ude-starts` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-13-location-specific-ude-starts?expand=1).

- Added `Reports/2026-12-13_2_torkel_codex.md`
- Edited `notes/analysis-plan.md`
