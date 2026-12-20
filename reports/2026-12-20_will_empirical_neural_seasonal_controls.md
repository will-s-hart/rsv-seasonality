# Daily weather and two seasonal controls on the 2017 pilot

Empirical. On 52 complete 2017 weeks per location, the country-mixed fit’s daily-weather forecast gained 26.31 log units over the mean fitted response and lost 66.96 against the response to mean weather in HHS Region 1. In Region 5, the corresponding differences were −11.60 and +35.29. For the shared neural fit the two controls agreed on the direction of the score difference in all four locations. In Hokkaido, the shared fit gained 195.07 against the response to mean weather and 88.30 against the mean fitted response.

This completes the empirical joint follow-up identified in Torkel’s synthetic comparison. The result informs the interpretation of the temporal model scores in the first M4 freeze checklist item. [Synthetic follow-up request](https://github.com/will-s-hart/rsv-seasonality/pull/513) · [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

## Matched forecasts

The joint recipe fitted each model to 830 complete baseline weeks in 2013–2016, with zero weather lag, sentinel-site-offset NB2 in Japan and beta-binomial PCR in the US. Each neural fit used four tanh units and L2 0.1. The country-mixed fit also used a 0.4 penalty on its country deviation.

Each seasonal forecast held the fitted parameters fixed and started 2017 from the same fitted daily state. From 1 January 2017, the **input control** evaluated the fitted response at mean temperature and specific humidity for the same calendar day in 2013–2016. The **output control** averaged the four fitted responses on those training dates. Both replaced the weather contribution to log reproduction and propagated the resulting daily states with the same reporting and dispersion parameters.

Each entry uses the same 52 complete native 2017 weeks per location. Scores sum weekly log predictive mass, with higher values preferred. The differences are daily weather minus the corresponding control in log units, calculated before rounding.

| Fit | Location | Weeks | Fitted score | Input control | Output control | Daily − input | Daily − output |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Harmonics | Hokkaido | 52 | −528.86 | — | — | — | — |
| Harmonics | Okinawa | 52 | −222.46 | — | — | — | — |
| Harmonics | HHS Region 1 | 52 | −264.11 | — | — | — | — |
| Harmonics | HHS Region 5 | 52 | −291.19 | — | — | — | — |
| Linear | Hokkaido | 52 | −396.33 | −397.32 | −397.32 | +0.99 | +0.99 |
| Linear | Okinawa | 52 | −216.52 | −215.02 | −215.02 | −1.51 | −1.51 |
| Linear | HHS Region 1 | 52 | −215.35 | −224.28 | −224.28 | +8.93 | +8.93 |
| Linear | HHS Region 5 | 52 | −269.28 | −276.45 | −276.45 | +7.16 | +7.16 |
| Shared neural | Hokkaido | 52 | −333.72 | −528.80 | −422.02 | +195.07 | +88.30 |
| Shared neural | Okinawa | 52 | −284.27 | −240.34 | −212.98 | −43.93 | −71.29 |
| Shared neural | HHS Region 1 | 52 | −226.39 | −234.59 | −254.63 | +8.20 | +28.24 |
| Shared neural | HHS Region 5 | 52 | −271.84 | −281.80 | −290.05 | +9.96 | +18.22 |
| Country-mixed neural | Hokkaido | 52 | −465.82 | −537.97 | −487.57 | +72.15 | +21.75 |
| Country-mixed neural | Okinawa | 52 | −217.96 | −378.27 | −237.79 | +160.31 | +19.83 |
| Country-mixed neural | HHS Region 1 | 52 | −258.72 | −191.76 | −285.04 | −66.96 | +26.31 |
| Country-mixed neural | HHS Region 5 | 52 | −323.76 | −359.05 | −312.16 | +35.29 | −11.60 |

## Fit checks and limits

The recipe accepted the isolated exports after checking calendar bounds, native week alignment and positive exposures. The selected penalised objectives replayed within `1e-6`, and all scored trajectories passed the relative population balance check (`<1e-10`). All four selected fits passed the P8 gradient cutoff of `1e-4` in optimiser coordinates. The table reports the number of seeded endpoints above the cutoff before refinement and the difference between the third-lowest and lowest objective across those starts. The seed was `20261209`.

| Fit | Seeded starts | Starts above cutoff | Best-three objective spread | Selected max absolute gradient |
| --- | ---: | ---: | ---: | ---: |
| Harmonics | 24 | 7 | `1.96e1` | `7.87e-5` |
| Linear | 8 | 7 | `4.48e-7` | `2.73e-7` |
| Shared neural | 8 | 6 | `2.34e1` | `8.80e-5` |
| Country-mixed neural | 8 | 8 | `5.83e0` | `8.39e-5` |

The linear controls agreed to numerical precision and reproduced the published linear contrasts to two decimals. The country-mixed daily scores came from the recipe’s new seeded endpoint. They differ from the earlier M2 scores, by about 19 log units in Region 5. The matched controls use the same endpoint as the corresponding daily forecast. This is a secondary neural sensitivity for one tuning year. Causal attribution and performance in other years require separate evidence. [Linear control result](https://github.com/will-s-hart/rsv-seasonality/pull/477) · [M2 comparator results](https://github.com/will-s-hart/rsv-seasonality/pull/410)

## Reproduction

Use Julia **1.12.7** and the pinned pilot-profile environment from the exact `d654687359af6f286cd0470ae8f50d862c21a1ee` checkout. Set `SOURCE` to a new worktree path, `OUTPUT` to a fresh results path, and `RSV_JULIA` to Julia 1.12.7. Use the pinned daily demography and regional weather, and the separate all-location baseline `training.csv` and `tuning.csv` exports for the temporal fold. [Producing source and recipe](https://github.com/will-s-hart/rsv-seasonality/blob/d654687359af6f286cd0470ae8f50d862c21a1ee/scripts/pilot_seasonal_response.jl)

```sh
git fetch origin refs/pull/513/head
git worktree add --detach "$SOURCE" d654687359af6f286cd0470ae8f50d862c21a1ee
cd "$SOURCE"
OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02 \
  "$RSV_JULIA" --startup-file=no --threads=4 --project=environments/pilot-profile \
  scripts/pilot_seasonal_response.jl "$OUTPUT" joint "$DEMOGRAPHY_DIR" \
  "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER"
```

Read `$OUTPUT/joint/scores.csv` for the location scores and `$OUTPUT/joint/run.toml` for the source, input and environment digests, settings, fitted parameters and objective and gradient for each start.

| Member | SHA-256 |
| --- | --- |
| Training observations | `5492a9dfd3a95920f1c30e285c700fe51eb44b30e9d5b6d6aa5638540ecabdae` |
| Tuning observations | `582eff6c2df2f93f0093fad6c29592219becc75138f24b5763725aca6c3407e9` |
| Regional weather | `5db82de8f5196456b5637268e15afbfd7759804475458ec26b5754a5a81093c3` |
| Pinned environment manifest | `ac20653977175c2b06d2b7fa648e1a40a00e496060e2a4851687b4cfad3cdad0` |
| Produced `scores.csv` | `d47cd5f150f1753127ebfab1247b472d19a53000d18a465eb89f87ab2f80b2fc` |
