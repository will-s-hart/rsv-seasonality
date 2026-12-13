# How the PCR observation law changes the saved training contrast

13 December 2026 · [Starting main `d1b42c463b638f1ee744086ce4c491cc15a998d7`](https://github.com/will-s-hart/rsv-seasonality/commit/d1b42c463b638f1ee744086ce4c491cc15a998d7) · [Training #65](https://github.com/will-s-hart/rsv-seasonality/issues/65) · [Pilot freeze #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

Switching from the binomial fit to the beta-binomial fit reduces the saved country-equality penalty by 149.985 training log units at the wide opening ceiling and 157.209 at the narrow ceiling. The share attributed to the PCR law depends strongly on whether it is changed before or after the weekly probabilities. At Hokkaido, all of the observed change comes from the saved predictions under the same Japanese count law. [Earlier opening comparison](2026-12-13_will_pilot_opening_score_comparison.md)

## Compare both probability sets under both laws

At each saved country grid point, score the binomial fit's weekly probabilities under both PCR laws, then score the beta-binomial fit's weekly probabilities under both laws. Each comparison uses the same reported positives and total tests on 208 complete 2013–2016 weeks in each US region. For both probability sets, use that point's recorded beta-binomial concentration. Japan uses the NB2 means from the corresponding saved fit, with shape 15 and the same 207 complete weeks per prefecture. Switching the US score law leaves those Japan means and scores fixed for that leg. The input checks pin the four-location panel, lag-zero weather, daily demography, baseline training keys and matched opening settings. [Joint training score receipt](2026-12-10_will_pilot_joint_training_scores.md)

At each opening ceiling, both original fits have their highest saved country score at index 4. Equality is index 1. For each set of probabilities and scoring law, subtract its equality score from its index-4 score. The table gives the components of the change from the binomial diagonal to the beta-binomial diagonal. The two paths through the score table end at the same diagonal change.

| Opening ceiling | Order | PCR law change | Saved prediction change | Combined change |
| ---: | --- | ---: | ---: | ---: |
| 0.020 | Law first | −59.805 | −90.181 | −149.985 |
| 0.020 | Predictions first | −1045.943 | +895.958 | −149.985 |
| 0.005 | Law first | −62.506 | −94.703 | −157.209 |
| 0.005 | Predictions first | −1093.986 | +936.777 | −157.209 |

Under binomial scoring, replacing the saved trajectories increases the index-4 advantage over equality. Under beta-binomial scoring, replacing them decreases that advantage. The two orders therefore give opposite signs for the prediction contribution. The average of the two paths is a descriptive convention for comparing locations.

| Opening ceiling | Location | Average law change | Average prediction change | Combined change |
| ---: | --- | ---: | ---: | ---: |
| 0.020 | Hokkaido | 0.000 | −139.391 | −139.391 |
| 0.020 | Okinawa | 0.000 | +1.114 | +1.114 |
| 0.020 | HHS Region 1 | −37.646 | +53.526 | +15.880 |
| 0.020 | HHS Region 5 | −515.228 | +487.640 | −27.589 |
| 0.005 | Hokkaido | 0.000 | −141.182 | −141.182 |
| 0.005 | Okinawa | 0.000 | +0.855 | +0.855 |
| 0.005 | HHS Region 1 | −28.001 | +38.244 | +10.243 |
| 0.005 | HHS Region 5 | −550.245 | +523.120 | −27.125 |

The recorded beta-binomial concentration ranges from 80.696 to 89.531 across the six wide points and from 80.562 to 89.274 across the six narrow points. It changes from 83.454 to 85.604 between equality and index 4 at the wide ceiling and from 83.409 to 85.409 at the narrow ceiling. The law contribution to the indexed contrast thus includes variation in the fitted concentration. If Will and Torkel justify a common concentration using training data, applying it at every point would show how the same amount of extra-binomial variation changes relative scores on the saved predictions. A matched refit at that concentration would address a separate question about the training fit under that constraint.

The replay describes two archived receiving runs. The original producing results, any matched refit, and the joint observation decision are pending. The wide binomial equality and narrow beta-binomial index-4 fits retain their reported convergence flags. Only 2013–2016 outcomes enter the calculations. [Original producing-run handoff](https://github.com/will-s-hart/rsv-seasonality/issues/65#issuecomment-7671813440) · [Joint freeze #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Reproduction and verification

Supply the verified panel, regional weather file and both archived receiving directories. The command verifies each run record, all six country points and each matching weekly score member against its pins. The JSON records the four score combinations, the two paths and their average by location and index, and the saved concentration and convergence diagnostics.

```sh
python3 -B scripts/compare_pilot_pcr_score_laws.py \
    "$PILOT_BUNDLE" "$REGIONAL_WEATHER_CSV" "$WIDE_PROFILE_DIR" "$NARROW_PROFILE_DIR" \
    --wide-run-sha256 948c4b427992d2f31ee12b38e78921c63c4a7c43ef729a218fd90e2fadcdcc94 \
    --narrow-run-sha256 fb0ad7f8497bd1cb47c8497d1fe32eaff72b29dc5f67ec9f0a3f391cc0920872
```

The resulting JSON SHA-256 was `448345ddd7839a82b3472f3a952b14c157b08b6844d4ae8d092f6ee68556b403`. An independent join of the released native keys with the pinned archived counts followed by a SciPy 1.17.0 calculation reproduced all 19,968 US probability masses and 9,936 Japan diagonal masses. The largest discrepancies were `1.49e-11` for a saved weekly mass, `1.12e-10` for a location score, and `1.23e-10` for a component of either path. All 24 archived fit totals and all 192 path components were checked. Swapped run digests were rejected. All 343 Python fixtures, Julia 1.11.2 setup and 26 Julia test sets passed. [Receiving inputs and run pins](2026-12-10_will_pilot_joint_training_scores.md#reproduce)
