# Pilot weather directions on propagated and screened training dates

9 December 2026 · [Training contrasts #65](https://github.com/will-s-hart/rsv-seasonality/issues/65) · [Pilot freeze #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

Across seven pilot folds, all six published observation screens, two lags and three pooling designs, the numerical design ranks agree between the full propagated histories and the dates inside eligible training weeks. The largest angle between the corresponding weakest nonzero directions is **0.754°**. The largest change in the weakest row-normalised singular value is a **10.53% decrease**. Both occur when Region 5 is held out and the 100-test floor omits 36 Region 1 weeks. [Measured pilot receipt](2026-12-08_will_pilot_release_receipt_index.md) · [Fixed-lag baseline](2026-12-08_will_fixed_lag_weather_support.md)

## Training dates and scales

The propagated history begins at each location’s native start and runs through its last eligible training interval. It includes the opening crossing and every screened day through that endpoint. The comparison uses the seven model dates of each eligible training week. With the supplied retrospective flags, all six screens retain the same last training interval at every location. The cutoff-limited flag alternatives can exclude Region 1’s last training interval. For example, the 100-test floor leaves 1,204 eligible-week dates of 1,463 propagated dates in Region 1. The seven-day lag changes each predictor date by seven days, keeping the original observation interval and propagation endpoint. [Training keys and screens](../notes/pilot/pilot-geographic-holdouts.md#verify-the-native-keys-supplied-to-a-training-profile) · [Published cutoff sensitivity](https://github.com/will-s-hart/rsv-seasonality/issues/65#issuecomment-7524670144)

Both comparisons use the retained-location means and population standard deviations from the fixed reference of 1,461 dates per location in 2013–2016. Apply the two existing tanh features, then remove their location-specific means within each set of dates to account for free intercepts. Divide the singular values by the square root of the number of design rows. This expresses each singular value per square root of a day and keeps the change in row count from determining the scale. Measure the angle between sign-equivalent weakest nonzero vectors. The single-country folds have rank two in all three designs because the absent-country coefficients have structural zero columns. Folds retaining both countries have ranks two, three and four in the shared, mixed and separate designs. [Torkel’s design definitions](https://github.com/will-s-hart/rsv-seasonality/blob/87b4e0f822792396040b0eeb514c075cdf4544b0/Reports/2026-12-08_2_torkel_codex.md)

| Fold and design, 100-test floor | Lag | Weakest propagated value | Weakest eligible-week value | Angle |
| --- | ---: | ---: | ---: | ---: |
| Four locations, separate | 0 | 0.050195 | 0.047956 | 0.189° |
| Region 5 held out, separate | 0 | 0.042290 | 0.037838 | 0.519° |
| Region 5 held out, mixed | 7 | 0.059845 | 0.058562 | 0.754° |
| Japan held out, shared | 0 | 0.074998 | 0.074002 | 0.168° |

The diagnostic can guide the choice of contrasts to profile. The rank and angle describe fixed daily features. The weekly likelihood also depends on epidemic history, observation exposure, and the fitted nuisance parameters. Torkel can retain the continuous propagation window and profile the agreed observation contributions on the exact screened keys, then record the lag, propagation and donor choices. Will can verify the keys and attach the exposure receipt before the two owners freeze evaluation. [Profile handoff](https://github.com/will-s-hart/rsv-seasonality/issues/65#issuecomment-7536823666)

## Reproduction

Use the staged pilot bundle and the pinned daily regional ERA5 CSV. Run with Python 3.12.14 and NumPy 2.3.5. The command checks both input digests and uses training-week eligibility and weather. It reads no outcome counts into a model and computes no evaluation scores.

```sh
OPENBLAS_NUM_THREADS=1 python3 -B scripts/compare_pilot_training_weather.py \
    "$PILOT_BUNDLE" "$REGIONAL_WEATHER" > results/pilot-training-weather-days.json
```

Two runs returned the same 252 comparisons and output SHA-256 `e327822ddbcce2db1a0b811089d9942c637188d8d29fc66a1180eb8fefb1c4e6`. [Input manifest](../data/analysis-inputs.toml)

An independent covariance eigendecomposition reproduced every nonzero normalised singular value within `3.2e-15` and every angle within `9e-14` degrees. Its model dates came from the existing fold screen receipt. Torkel’s Julia diagnostic reproduced every propagated spectrum within `4.5e-16` after the same normalisation on the 42 baseline fold/lag/design combinations. At both lags its native keys reproduced the baseline key receipt `28f52eef1451ce615adcf1730aa4d1d725afe348bec1d42e0cb5323bea151ab0`. Modified weather and weekly inputs were rejected before the command wrote any output. All 222 existing Python fixtures and 22 Julia 1.11.2 test sets passed; Julia 1.10.14 setup and Git whitespace checks also passed. [Training key verifier](../notes/pilot/pilot-geographic-holdouts.md#verify-the-native-keys-supplied-to-a-training-profile)
