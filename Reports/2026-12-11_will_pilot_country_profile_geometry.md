# Check the country-profile weather after holding out Hokkaido

11 December 2026 · [Starting main `4be67303ac96ddd9cfb625b0058de4d15eaeaaa0`](https://github.com/will-s-hart/rsv-seasonality/commit/4be67303ac96ddd9cfb625b0058de4d15eaeaaa0) · [Climate identifiability #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)

The receiving check now verifies the weather scaling, native propagation dates and saved country-contrast coordinates for both PCR laws. When Hokkaido is held out, scaling uses 4,383 calendar location-days from Okinawa and HHS Regions 1 and 5. The mixed design uses 4,382 propagated location-days behind 623 training observations. At lag zero, the 0.010 daily RMS step is **0.0712939537832** in the US-minus-Japan joint-feature weight, compared with **0.0406716303635** with all four locations. At seven days the corresponding retained step is **0.0712056101037**. The contrast is measured after allowing the shared temperature weight and common joint weight to adjust. [Torkel’s proposed refit](https://github.com/will-s-hart/rsv-seasonality/blob/a9d3a08014f7cb43e283d2dd7aaa9e0fbc1610f3/Reports/2026-12-11_2_torkel_codex.md) · [Direct grid design](2026-12-09_will_pilot_country_contrast_grid.md)

| Retained location | Baseline training weeks | Model days | First model date | Last model date |
| --- | ---: | ---: | --- | --- |
| Okinawa | 207 | 1,456 | 2012-12-31 | 2016-12-25 |
| HHS Region 1 | 208 | 1,463 | 2012-12-30 | 2016-12-31 |
| HHS Region 5 | 208 | 1,463 | 2012-12-30 | 2016-12-31 |

The common scaling reference is 1 January 2013 through 31 December 2016, inclusive. Its retained mean and population standard deviation are 14.4284339419 and 10.8971023814 °C for temperature and 9.1810649409 and 5.7878681139 g/kg for specific humidity. The lag shifts each native model date's predictor date while keeping that reference fixed. The profile grid uses five signed RMS displacements around the saved binomial origin, includes exact country equality, and uses the same indexed coordinates under both PCR laws. [Pinned weekly panel and regional weather](../data/analysis-inputs.toml) · [Receiving keys and scores with Hokkaido held out](https://github.com/will-s-hart/rsv-seasonality/pull/272)

## Reproduction

Run the geometry check with NumPy and an independently published digest for the received `run.toml`. Supply `profiles.csv` from the same run directory. The verifier binds both files to those digests, rebuilds the retained design from the pinned panel and weather, checks the claimed mean, standard deviation and native date ranges, and checks the grid displacement and saved coefficient difference under both laws. Its grid assumes the published mixed-design convention. This check covers recorded fit geometry. Use the training-input and score verifiers for the actual weekly observations, exposure and score sums. [Training input receipt](2026-12-10_will_training_profile_input_receipt.md) · [Joint score receipt](2026-12-10_will_pilot_joint_training_scores.md)

```sh
python3 -B scripts/verify_pilot_country_profile_geometry.py \
  "$PILOT_BUNDLE" "$REGIONAL_WEATHER_CSV" "$PROFILE_DIR" \
  --target JP-01 --screen baseline --lag 0 --run-sha256 "$INDEPENDENT_RUN_SHA256"
```

Both preserved four-location receiving runs passed on all 12 saved rows, covering six country coordinates under each law. With NumPy 2.3.5, the wide geometry JSON SHA-256 is `72fe11176da88e3448198cc3887311f45cea5f1527eec42351cac6f56d0f6d82` and the narrow SHA-256 is `1dd4b6b7c74cb08255ccb76b2d4c6d9c9c823c2adb75425ff9b24abb46d2045f`. The published receiving run hashes identify the source inputs for those two replays. [Receiving run pins](2026-12-10_will_training_profile_input_receipt.md#receiving-evidence)

For the Hokkaido-held-out check, a separate date filter and QR projection reproduced the geometry at lags zero and seven to within `2e-16` in minimum RMS per unit. The resulting test records used an illustrative binomial origin and checked all 12 rows per lag. The check rejected rehashed records carrying the four-location weather mean or an extra Hokkaido propagation endpoint. Four focused tests cover missed pairs and coordinates, a changed country coefficient, and a country holdout with no estimable two-country contrast. All 269 Python fixtures passed with NumPy present. Julia 1.11.2 setup and all 23 root test sets passed on the same main baseline.

Torkel can supply the retained-location fit records and member digests for both opening ceilings, along with the scaled design and score members. Will can run the geometry, input and score checks on those bundles. The three-location fit, convergence review, original four-location producing artifacts, and the joint scoring freeze remain pending. [Original bundle request](https://github.com/will-s-hart/rsv-seasonality/issues/65#issuecomment-7606566890) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)
