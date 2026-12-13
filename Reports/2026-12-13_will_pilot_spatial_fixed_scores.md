# Training scores after averaging nonlinear climate features across cells

13 December 2026 · [Source main](https://github.com/will-s-hart/rsv-seasonality/commit/364ff94fec16d47f0ce8dfccc4889e395214ec28) · [Training issue #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)

At the saved mixed-model parameters, replacing the climate features of regional mean weather with resident-weighted cell features decreases the four-location training log score by 2.32–5.02 log units. Removing the temporal mean of the feature difference within each location makes the loss 16.77–18.00 under binomial PCR and 3.01–3.39 under beta-binomial PCR. Region 5 supplies most of the centered binomial loss. This is a fixed-parameter sensitivity. The fitted comparison still needs both models refit with the same nuisance parameters and training support. [Torkel’s spatial comparison #322](https://github.com/will-s-hart/rsv-seasonality/pull/322)

| Opening ceiling | US PCR law | Cell-weighted difference | Centered cell-weighted difference | Region 5 contribution to centered difference |
| ---: | --- | ---: | ---: | ---: |
| 0.020 | Binomial | −5.021 | −18.004 | −14.711 |
| 0.020 | Beta-binomial | −2.699 | −3.389 | −1.202 |
| 0.005 | Binomial | −3.614 | −16.775 | −11.724 |
| 0.005 | Beta-binomial | −2.322 | −3.011 | −0.754 |

The replay uses the two regional-weather receiving runs at the saved weak-axis origin, index 3. Both alternatives use the same contemporaneous weather scaling, output weights, opening states, intercepts, demography, observation parameters, baseline screen and 830 native training intervals per fit. The uncentered alternative adds the two dated cell-minus-region feature differences. The centered alternative subtracts each location’s propagation-day mean difference first, which is equivalent to adjusting the intercept by the opposite mean change in log reproduction. Both alternatives propagate the renewal state and reporting delays from the original opening. Region 5 has the largest centered daily RMS change in log reproduction, 0.00726–0.00740 across the four settings. These resident weights describe the model’s weather aggregation. Surveillance catchments remain open. [Receiving parameters and caveats](2026-12-09_6_will_codex.md#independent-receiving-replay-of-the-first-training-profiles) · [Resident clock weights #285](https://github.com/will-s-hart/rsv-seasonality/pull/285)

## Verification and reproduction

The lag-zero run of Torkel’s spatial tool at `df135dbab09062897ec005df4a203c700c01efa5` reproduced all 5,838 dated rows and SHA-256 `1b863d11c51833f2b2804a73d6f321859a2b6b0974bee33195b5cbcb17782304`. The Julia driver matched the original saved totals before applying either alternate feature matrix. An independent Python daily recurrence and separate log-probability calculation matched all 9,960 Julia weekly records across the baseline and both alternatives. The maximum relative mean error was below `1.65e-13` and the maximum log-mass error was below `2.68e-11`. The driver rejected an incorrect gap digest and the root project in place of the pinned profile environment. [Independent recurrence](https://github.com/will-s-hart/rsv-seasonality/blob/07bca164a5f9bc36e8a0a685e7e514f387d9a3df/scripts/verify_pilot_training_profile.py)

Check out the producing code at `d4d5ff216b5d9afbf0f7b66b4026d47ffe979007`. Generate the spatial CSV using the pinned regional and cell weather, with target `none`, following Torkel’s command. Use the receiving runs with their published SHA-256 values. Both CSV digests below use Julia 1.12.6 and its manifest-pinned analysis project. [Spatial command and source pins](https://github.com/will-s-hart/rsv-seasonality/blob/df135dbab09062897ec005df4a203c700c01efa5/Reports/2026-12-12_2_torkel_codex.md#checks-and-next-fit)

```sh
julia --startup-file=no --project="$PRODUCER/environments/pilot-profile" \
    scripts/replay_pilot_spatial_scores.jl \
    "$PRODUCER/scripts/pilot_training_profile.jl" "$PANEL" "$REGIONAL_WEATHER" \
    "$GAPS" "$RECEIVING_RUN" "$RUN_SHA256" "$GAPS_SHA256" > spatial-scores.csv
```

| Receiving ceiling | Run SHA-256 | Weekly CSV SHA-256 |
| --- | --- | --- |
| Wide | `948c4b427992d2f31ee12b38e78921c63c4a7c43ef729a218fd90e2fadcdcc94` | `3292f018179a1975b385bcc90f45a379c272b18e8b4a535abefef624747cee9d` |
| Narrow | `fb0ad7f8497bd1cb47c8497d1fe32eaff72b29dc5f67ec9f0a3f391cc0920872` | `86685afccde0247bf3bbf5197425ff265aea3317f77a744c7af715af491c988f` |

Torkel can refresh #322 and deliver matched refits. Use the same native keys, law, background and opening bound within each pair, and allow the same nuisance freedom in both fits. Will can check the paired score arithmetic and the effect of changing the weather aggregation after refitting. Tuning and evaluation outcomes were outside this replay. [Refit handoff](https://github.com/will-s-hart/rsv-seasonality/issues/65#issuecomment-7648995709) · [Joint freeze #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)
