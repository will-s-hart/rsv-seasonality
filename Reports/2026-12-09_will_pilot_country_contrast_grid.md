# A direct Japan–US contrast grid for the first mixed profile

9 December 2026 · Starting integration commit `cc793aa23854900812343f364c732eb87a81f95e` · [Training profile proposal](https://github.com/will-s-hart/rsv-seasonality/blob/481c6aaa43373f5cff2c2686b0340533c8a28af3/Reports/2026-12-09_torkel_codex.md) · [Climate contrast #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)

In the all-location mixed design at lag zero, a 0.010 daily RMS change corresponds to a direct step of **0.04067** in the US-minus-Japan joint-feature weight after adjusting the common climate weights. An equal RMS step along the weakest axis changes the difference by only **0.01139**. With Okinawa held out, the weak-axis step changes the difference by about 0.000031. The direct grid includes equality of the country weights and spans larger changes in the country difference than the equal-RMS weak-axis grid in these two folds.

## Construct the direct grid

Let `X` be the mixed feature matrix after subtracting each location’s mean, with columns for the shared temperature feature and the Japan and US joint temperature–humidity features. For a unit increase in `d = US − Japan`, shift the two joint weights by `−0.5` and `+0.5`, then solve a two-column least-squares problem for adjustments to the temperature weight and the common joint weight. Divide the length of the resulting response by the square root of the number of location-days. This gives the smallest daily RMS change per unit difference. It is a weather-design calculation. The weekly profile still refits the common climate weights, transmission intercepts, openings and observation parameters at each fixed `d`. [Mixed design](../notes/modelling-methodology.md#what-the-training-weather-can-identify-in-the-two-feature-ude)

Multiply each reported direct step by `−2, −1, 0, 1, 2` for the proposed grid through equality. With all four locations and lag zero, the coordinates are approximately `−0.08134, −0.04067, 0, 0.04067, 0.08134`. If the common weights were held fixed, the comparable 0.010 RMS step would be 0.03744. Use the full-precision values from the replay for a run.

| Held out | Propagated location-days | Direct step, lag 0 | Direct step, lag 7 | Absolute change in the country difference at the weak-axis step, lag 0 |
| --- | ---: | ---: | ---: | ---: |
| None | 5,838 | 0.04067 | 0.04065 | 0.01139 |
| Hokkaido | 4,382 | 0.07129 | 0.07121 | 0.04387 |
| Okinawa | 4,382 | 0.03213 | 0.03210 | 0.00003 |
| HHS Region 1 | 4,375 | 0.04235 | 0.04233 | 0.01555 |
| HHS Region 5 | 4,375 | 0.04317 | 0.04316 | 0.01562 |

Both country holdouts have a structurally absent joint-feature column. A fitted country difference requires retained days in both countries. The two lags use the same retained weekly intervals, native starts and 2013–2016 standardization reference. For the published 100-test sensitivity, the same propagation endpoints preserve this geometry while the weekly likelihood keys change. [Fixed-lag support](2026-12-08_will_fixed_lag_weather_support.md) · [Screened propagation dates](2026-12-09_will_pilot_training_weather_days.md)

## Verify the inputs and profile handoff

The receiving replay rebuilt the panel from 29 surveillance files and four demographic inputs, verified the measured ERA5 bundle including both Region 5 clocks, and reproduced the release-index digest `189ddbd881722896a9b0cdb0d6b5abe25336c2e7edd0ada485166b2af8827d99`. The two Julia 1.11.2 runs at the [fixed-lag source](https://github.com/will-s-hart/rsv-seasonality/tree/87b4e0f822792396040b0eeb514c075cdf4544b0) reproduced both full-precision direction and support hashes and the shared 4,150-key file. An independent solve reconstructed each mixed design’s cross-product from the Julia singular values and vectors. It matched the ten direct scaling factors within `5.6e-16`, the coefficient adjustments within `1.3e-14` and the weak-axis steps within `2.8e-16`. [Measured input pins](2026-12-08_will_fixed_lag_weather_support.md#verification-and-scope)

```sh
python3 -B scripts/pilot_country_contrast_grid.py "$PILOT_BUNDLE" "$REGIONAL_WEATHER" \
  > results/pilot-country-contrast-grid.json
```

The replay reads the weekly and regional-weather pins from the analysis manifest. Two NumPy 2.3.5 replays produced SHA-256 `a5a6095728f4f26dc5a6f7deb341274b6ea523247349ab76d356d59affd7d999`.

| All-location training support | Native weeks | Hokkaido site-weeks | Okinawa site-weeks | Region 1 PCR tests | Region 5 PCR tests |
| --- | ---: | ---: | ---: | ---: | ---: |
| Baseline | 830 | 29,519 | 7,035 | 53,365 | 344,733 |
| Published 100-test floor | 794 | 29,519 | 7,035 | 51,774 | 344,733 |

The expected key files came from the training observation exporter and passed the merged key verifier. The profile runner can emit its actual four-field key CSV at the likelihood sum and use the [same verifier](../notes/pilot/pilot-geographic-holdouts.md#verify-the-native-keys-supplied-to-a-training-profile). Torkel can supply the baseline lag-zero mixed profile across the direct and weak-axis grids with both reporting rules, concurrent nuisance refits, the exact sign convention and native keys. Will can match its exposures and compare the paired training profiles. The joint observation, opening, transfer and scoring decisions remain pending. [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)
