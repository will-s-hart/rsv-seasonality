# Weekly score changes along the pilot’s within-country climate contrasts

14 December 2026 · [Starting main `a5946c768d26907d7bd45584c1a8f0fcd631185b`](https://github.com/will-s-hart/rsv-seasonality/commit/a5946c768d26907d7bd45584c1a8f0fcd631185b) · [Training identifiability #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)

A small step in the negative direction improved the Japan training score on both weather axes at both saved opening ceilings. The largest gains were 1.865–1.945 log units at a step of −0.001 daily RMS along the weaker axis. Large steps generally reduced scores. In the US, the strong-axis loss at +0.010 daily RMS was 1,135–1,162 log units with binomial PCR and 70–76 with beta-binomial PCR. These are conditional score changes with the fit parameters held at the saved values except for the specified climate weights and intercept adjustment. [Torkel’s contrast geometry #388](https://github.com/will-s-hart/rsv-seasonality/pull/388) · [Saved training profiles](2026-12-13_will_pilot_opening_score_comparison.md)

| Pair and weather axis | US PCR law | −0.010 | −0.001 | +0.001 | +0.010 |
| --- | --- | ---: | ---: | ---: | ---: |
| Okinawa minus Hokkaido, stronger | Binomial | −48.377 to −47.666 | +1.077 to +1.129 | −2.608 to −2.561 | −102.587 to −102.312 |
| Okinawa minus Hokkaido, stronger | Beta-binomial | −48.158 to −47.405 | +1.089 to +1.142 | −2.619 to −2.571 | −102.566 to −102.314 |
| Okinawa minus Hokkaido, weaker | Binomial | +0.180 to +0.671 | +1.888 to +1.945 | −2.383 to −2.323 | −44.675 to −43.956 |
| Okinawa minus Hokkaido, weaker | Beta-binomial | −0.017 to +0.508 | +1.865 to +1.926 | −2.364 to −2.300 | −44.447 to −43.684 |
| Region 5 minus Region 1, stronger | Binomial | −931.775 to −878.884 | −11.183 to −7.236 | −13.539 to −9.853 | −1,162.288 to −1,134.643 |
| Region 5 minus Region 1, stronger | Beta-binomial | −56.171 to −49.359 | −0.435 to +0.136 | −1.335 to −0.773 | −76.096 to −70.099 |
| Region 5 minus Region 1, weaker | Binomial | −135.135 to −121.588 | −2.515 to −1.103 | −1.178 to +0.246 | −105.802 to −90.985 |
| Region 5 minus Region 1, weaker | Beta-binomial | −8.235 to −6.064 | −0.174 to +0.040 | −0.172 to +0.042 | −7.203 to −5.051 |

Cells give the range across the 0.005 and 0.020 opening ceilings in log-score units relative to the corresponding saved baseline. Each baseline is weak-grid index 3 with four locations, lag zero and 830 native training intervals. For each two-location comparison, add the signed difference along Torkel’s weather direction, with the common weights adjusted by the least-squares projection on the centred daily features. Adjust each intercept by the opposite change in its daily mean log reproduction contribution. The step’s RMS uses the full 5,838 propagated days as its denominator. Repropagate the two affected locations, retaining the saved opening states, concentration, reporting scales, NB2 shape, weather scaling and demography. The other pair retains its baseline score.

On Japan’s weaker axis at −0.001 RMS, Okinawa gained 1.936–2.020 log units and Hokkaido lost 0.071–0.076. The Japan gains at the small negative step and the larger declines at +0.010 support using a grid that resolves values near equality. The fixed-parameter loss in the US changes substantially with the PCR law and its corresponding saved fit. Torkel can profile both signs near zero on the original producing records with the same nuisance freedom at each point. Will can verify location scores, convergence and profile keys. Tuning and evaluation outcomes were outside this calculation. [Original records and matched refits](https://github.com/will-s-hart/rsv-seasonality/issues/65#issuecomment-7671813440) · [Joint freeze #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Reproduction

Generate the direction CSV with Julia 1.11.2 and the `--within-country` command from [Torkel’s exact head `91fff6a2aa9a051a540c47ee8e87ed40598e4540`](https://github.com/will-s-hart/rsv-seasonality/blob/91fff6a2aa9a051a540c47ee8e87ed40598e4540/Reports/2026-12-14_2_torkel_codex.md). It has SHA-256 `30a28ed10330608419307af2a9e2c33be423f561cbd2518b8b07876ec5e416d4`. Use the same verified panel and regional weather, and the pinned producer at [`d4d5ff216b5d9afbf0f7b66b4026d47ffe979007`](https://github.com/will-s-hart/rsv-seasonality/commit/d4d5ff216b5d9afbf0f7b66b4026d47ffe979007) under its Julia 1.12.6 project. The producer records below are receiving copies. [Receiving run provenance](2026-12-09_6_will_codex.md#independent-receiving-replay-of-the-first-training-profiles)

```sh
julia --startup-file=no --project="$PRODUCER/environments/pilot-profile" \
  scripts/replay_pilot_location_contrasts.jl \
  "$PRODUCER/scripts/pilot_training_profile.jl" "$PANEL" "$REGIONAL_WEATHER" \
  "$DIRECTIONS" "$RECEIVING_RUN" "$RUN_SHA256" "$DIRECTIONS_SHA256"
```

| Opening ceiling | Receiving `run.toml` SHA-256 | Weekly CSV SHA-256 |
| ---: | --- | --- |
| 0.020 | `948c4b427992d2f31ee12b38e78921c63c4a7c43ef729a218fd90e2fadcdcc94` | `e44814733da7e1c13d1dba935ff0f06453adbed7a08ca586b7483d1e05f18f80` |
| 0.005 | `fb0ad7f8497bd1cb47c8497d1fe32eaff72b29dc5f67ec9f0a3f391cc0920872` | `82fbc98091cea9b7c96dd6fdc42c1aa4e5a921e80d4d90d3a5c682bee905e0e4` |

A separate QR calculation, forward renewal recurrence and log-mass calculation matched all 29,880 weekly instances to within `2.84e-11` in log mass and `2.16e-13` relative in expected reports. All 3,320 baseline weekly records matched their independently pinned archived rows. The verifier rejected a wrong direction digest before output. The shared loader change left the earlier spatial replay byte-identical with a zero-gap input across 4,980 weekly records. [Independent recurrence source](https://github.com/will-s-hart/rsv-seasonality/blob/07bca164a5f9bc36e8a0a685e7e514f387d9a3df/scripts/verify_pilot_training_profile.py)
