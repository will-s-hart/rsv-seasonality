# Separating the Japan sentinel offset and NB2 shape

Linear weather still led harmonics in both Japan locations when the sentinel offset was removed and the NB2 shape was estimated. Fixing the shape at 15 in the no-offset fit reversed both rankings. Hokkaido's linear gain fell from +132.53 to +108.02 when the offset was removed, then to −20.81 when shape was fixed. Okinawa's gain went from +5.94 to +5.88 to −4.39. These comparisons support fitting the shape in the temporal pair and give Will and Torkel separate evidence on the offset for [M4](https://github.com/will-s-hart/rsv-seasonality/issues/108).

With fitted shape, removing the offset raised Hokkaido's 2017 score by 27.01 log units for harmonics and 2.50 for linear weather. It changed both Okinawa scores by less than 0.07 and all four US scores by less than 0.006. The fitted shapes without the offset were 8.63 for harmonics and 3.72 for linear weather, compared with 8.70 and 3.72 in the primary fit.

## Common-week scores

The empirical comparison uses the same 830 complete 2013–2016 training weeks and 52 complete 2017 tuning weeks per location for every fit. The two comparators use the baseline screen, US beta-binomial PCR law, a 0.02 prehistory ceiling, 24 harmonic starts and eight linear starts. Each setting refits the parameters before scoring with parameters fixed through tuning. The three Japan settings are the primary `nb2_offset` law, the fitted-shape `nb2_no_offset` law and the fixed-shape `nb2_legacy` law. [Primary result](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [Legacy result](2026-12-16_will_pilot_japan_legacy_law.md)

| Location | Primary harmonic | Primary linear | No offset, fitted harmonic | No offset, fitted linear | Legacy harmonic | Legacy linear |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | −528.86 | −396.33 | −501.85 | −393.82 | −698.97 | −719.78 |
| Okinawa | −222.46 | −216.52 | −222.39 | −216.52 | −233.21 | −237.61 |
| HHS Region 1 | −264.11 | −215.35 | −264.11 | −215.35 | −253.60 | −214.38 |
| HHS Region 5 | −291.19 | −269.28 | −291.19 | −269.29 | −276.56 | −270.81 |

For the no-offset fitted-shape pair, training log likelihoods for harmonics and linear weather were −995.32 and −1064.43 in Hokkaido, −721.59 and −804.48 in Okinawa, −472.43 and −540.56 in Region 1, and −867.28 and −923.90 in Region 5. Their maximum absolute gradients were `5.41e-5` and `2.00e-7`. All six comparison fits passed the `1e-4` criterion. Linear weather retained its two US leads under all three settings.

## Reproduce

Use Julia 1.12.6 and commit `8ebc6b0`. Set `PILOT_BUNDLE` to the pinned bundle (`weekly.csv` SHA-256 `bd99a425b5c5701c1c2f4b3483902e384de0be847c0547f66fd63bad91a2fe1e`), `REGIONAL_WEATHER` to the regional daily weather CSV (`5db82de8f5196456b5637268e15afbfd7759804475458ec26b5754a5a81093c3`) and `OUTPUT` to a fresh directory.

```sh
mkdir -p "$OUTPUT/configs"
for role in training tuning; do
  python3 -B python/export_pilot_fit_observations.py "$PILOT_BUNDLE" \
    --target none --purpose "$role" --screen baseline > "$OUTPUT/$role.csv"
done
for model in harmonic linear; do
  sed 's/^japan_law = "nb2_offset"$/japan_law = "nb2_no_offset"/' \
    "configs/m4/$model-temporal.toml" > "$OUTPUT/configs/$model-temporal.toml"
  OPENBLAS_NUM_THREADS=1 julia --startup-file=no --threads=1 \
    --project=environments/pilot-profile scripts/pilot_training_fit.jl \
    --retained-observations "$PILOT_BUNDLE/demography" "$OUTPUT/training.csv" \
    "$REGIONAL_WEATHER" "$OUTPUT/$model" --config "$OUTPUT/configs/$model-temporal.toml"
done
cp configs/m4/score-temporal.toml "$OUTPUT/configs/"
OPENBLAS_NUM_THREADS=1 julia --startup-file=no --threads=1 \
  --project=environments/pilot-profile scripts/pilot_tuning_score.jl \
  --retained-observations "$PILOT_BUNDLE/demography" "$OUTPUT/training.csv" "$OUTPUT/tuning.csv" \
  "$REGIONAL_WEATHER" "$OUTPUT/scores" --config "$OUTPUT/configs/score-temporal.toml" \
  "$OUTPUT/harmonic" "$OUTPUT/linear"
```

Use the run records for the fitted shapes, exact settings and start diagnostics, `locations.csv` for training and tuning totals, and `weeks.csv` for the matching 2017 native keys and weekly masses. The scorer reproduced the saved training likelihood for each fitted result and the training and tuning export digests matched those of the two prior pairs.

The integrated branch passed `make check` on Julia 1.11.2 and `make test-profile` on Julia 1.12.6. The synthetic tests cover the fitted shape, its gradient, the no-offset score and rejection of invalid saved shapes. `make docs` and `git diff --check` passed.

Run: 2026-12-16 10:00
