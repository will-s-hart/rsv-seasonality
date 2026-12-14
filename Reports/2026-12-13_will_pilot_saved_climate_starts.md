# Starting scores from all saved pilot climate fits

13 December 2026 · [Source main](https://github.com/will-s-hart/rsv-seasonality/commit/364ff94fec16d47f0ce8dfccc4889e395214ec28) · [Training issue #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)

Choosing separate Hokkaido and Okinawa starting parameters from all saved training fits improves the best recombined country-level starting score by 9.53 log units at the wide opening-history ceiling and 10.02 at the narrow ceiling. Both US PCR laws give the same Japanese improvement because the two US trajectories and their shared observation parameters stay fixed within each comparison. Torkel’s earlier calculation used country-grid index 4 as the donor for both Japanese locations. The wider search finds a higher-scoring donor for each prefecture. [Torkel’s starting-score report](https://github.com/will-s-hart/rsv-seasonality/blob/c0703a2020af88f8acf2798a6c1ab1a380a91c0d/Reports/2026-12-13_2_torkel_codex.md)

| Opening ceiling | US PCR law | Best saved mixed fit | Separate countries | Separate Japan locations | Gain over separate countries |
| ---: | --- | ---: | ---: | ---: | ---: |
| 0.020 | Binomial | −5,290.552 | −5,290.507 | −5,280.974 | 9.533 |
| 0.020 | Beta-binomial | −3,370.828 | −3,366.052 | −3,356.519 | 9.533 |
| 0.005 | Binomial | −5,316.465 | −5,316.441 | −5,306.423 | 10.018 |
| 0.005 | Beta-binomial | −3,380.470 | −3,376.107 | −3,366.089 | 10.018 |

Every candidate uses the same fixed weather features and scaling, renewal settings, baseline observation mask and 830 training intervals. A separate-country start takes both Japanese trajectories from one donor and both US trajectories from one donor fitted with the designated US law. The Japan location comparison can choose a different donor for each prefecture. It takes the climate weights, local intercept, opening state and reporting scale together from each donor. The US pair keeps its own shared concentration when applicable. Within a ceiling and law, all terms used to select a donor are additive across the chosen location groups, so their independently selected group maxima give the best saved combination. [Input pins and independent recurrence](2026-12-09_6_will_codex.md#independent-receiving-replay-of-the-first-training-profiles) · [Observation score receipt](2026-12-10_will_pilot_joint_training_scores.md)

The separate-country start uses the Japan pair from beta-binomial weak-axis index 3 at both ceilings. The location-specific start uses binomial weak-axis index 2 for Hokkaido and binomial country-grid index 6 for Okinawa. Japan uses the same NB2 shape of 15 in every donor. Both beta-binomial starts use the US pair from beta-binomial weak-axis index 1, with common concentrations 87.593 and 87.380 at the wide and narrow ceilings. The binomial US pair is from weak-axis index 3 at the wide ceiling and country-grid index 4 at the narrow ceiling. Nearby saved binomial maxima are numerically tied at the reported precision. The receipt carries every selected donor’s convergence flag and gradient.

## Verification and reproduction

The receiving tool pins the release weather, weekly panel and all four daily demography files. It recomputes **36,520** weekly log masses across both 22-fit grids. Maximum absolute weekly and four-location total errors were `8.99e-12` and `2.92e-11` log units. An independent daily recurrence replay verified all donor predictions. Exhaustive enumeration from those separate totals checked 968 possible country and 21,296 possible location combinations across the four comparisons. A second join selected all 830 saved weekly masses for each of the four winning sets and independently reproduced its total. All 323 local Python fixtures, Julia 1.11.2 setup and 25 Julia test sets passed. [Daily recurrence verifier](https://github.com/will-s-hart/rsv-seasonality/blob/07bca164a5f9bc36e8a0a685e7e514f387d9a3df/scripts/verify_pilot_training_profile.py)

```sh
python3 -B scripts/summarize_pilot_profile_starts.py \
    PANEL WEATHER_DAILY_CSV RECEIVING_RUN --run-sha256 RECEIVING_RUN_SHA256
```

| Receiving ceiling | Independently published run SHA-256 | Starting-score receipt SHA-256 |
| --- | --- | --- |
| Wide | `948c4b427992d2f31ee12b38e78921c63c4a7c43ef729a218fd90e2fadcdcc94` | `23bedc2429dea860857097fcf76107dbcc03e13454e6dfe3d6fc8f4b5849ecc4` |
| Narrow | `fb0ad7f8497bd1cb47c8497d1fe32eaff72b29dc5f67ec9f0a3f391cc0920872` | `c3421eb5383773e5f737bc4eb9986a53273a0ab9c60463f0f85c7b7633b698c8` |

These scores give feasible starts on the receiving training runs. The candidate search changes local nuisance parameters along with climate weights, so the gain cannot be attributed to the climate weights alone. Torkel can repeat the assembly on the original producing files and refit the nested models with matched nuisance freedom and multiple starts. Will can check the weekly contributions and convergence flags. The original producing digests, selection protocol and joint release remain open. [Producing draft #212](https://github.com/will-s-hart/rsv-seasonality/pull/212) · [Release issue #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)
