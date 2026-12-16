# Japan observation-law sensitivity in the temporal pilot

The proposed Japan NB2 law scored better than the legacy law for both comparators in Hokkaido and Okinawa on the same 2017 weeks. Linear weather led harmonics in both locations under the proposed law. Under the legacy law, harmonics led by 20.81 log units in Hokkaido and 4.39 in Okinawa. Linear weather led in both US regions under either law. Keep the proposed Japan law for the [M4 freeze decision](https://github.com/will-s-hart/rsv-seasonality/issues/108).

The empirical refits used the same 830 complete 2013–2016 training weeks, baseline screen, US beta-binomial PCR law, prehistory ceiling of 0.02 and 24 harmonic or eight linear starts. The primary Japan mean uses the sentinel-site exposure offset and fits a shared NB2 shape of 8.70 for harmonics and 3.72 for linear weather. The legacy setting removes that exposure offset and fixes the shape at 15. The sensitivity measures that combined change. Each fit re-estimates the model parameters under its own law. [Primary fit settings and scores](https://github.com/will-s-hart/rsv-seasonality/pull/432)

### 2017 log predictive scores

All four fits scored the same 52 complete native weeks per location with parameters fixed. Each gain is linear minus harmonic. Higher scores are better.

| Location | Primary harmonic | Primary linear | Primary gain | Legacy harmonic | Legacy linear | Legacy gain |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | −528.86 | −396.33 | +132.53 | −698.97 | −719.78 | −20.81 |
| Okinawa | −222.46 | −216.52 | +5.94 | −233.21 | −237.61 | −4.39 |
| HHS Region 1 | −264.11 | −215.35 | +48.76 | −253.60 | −214.38 | +39.22 |
| HHS Region 5 | −291.19 | −269.28 | +21.91 | −276.56 | −270.81 | +5.75 |

### Training log likelihoods

| Location | Weeks | Primary harmonic | Primary linear | Legacy harmonic | Legacy linear |
| --- | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | 207 | −993.53 | −1064.68 | −1008.14 | −1151.70 |
| Okinawa | 207 | −721.34 | −804.31 | −719.48 | −853.49 |
| HHS Region 1 | 208 | −472.43 | −540.57 | −473.47 | −548.44 |
| HHS Region 5 | 208 | −867.28 | −923.92 | −885.89 | −953.96 |

The legacy maximum absolute gradients were `6.48e-6` for harmonics and `4.97e-8` for linear weather. The primary gradients were `5.81e-5` and `2.82e-7`. All four fit gradients met the `1e-4` rule. The scorer records match the training and tuning export digests across both laws.

## Reproduce

Use Julia 1.12.6 and commit `f4baab65`. Set `PILOT_BUNDLE` to the pinned bundle (`weekly.csv` SHA-256 `bd99a425b5c5701c1c2f4b3483902e384de0be847c0547f66fd63bad91a2fe1e`), `REGIONAL_WEATHER` to the regional daily weather CSV (`5db82de8f5196456b5637268e15afbfd7759804475458ec26b5754a5a81093c3`) and `OUTPUT` to a fresh directory. Use the [temporal commands from #432](https://github.com/will-s-hart/rsv-seasonality/pull/432) for the primary comparison.

```sh
mkdir -p "$OUTPUT/configs"
for role in training tuning; do
  python3 -B python/export_pilot_fit_observations.py "$PILOT_BUNDLE" \
    --target none --purpose "$role" --screen baseline > "$OUTPUT/$role.csv"
done
for model in harmonic linear; do
  sed 's/^japan_law = "nb2_offset"$/japan_law = "nb2_legacy"/' \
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

The fit records contain the configuration, input digests and start diagnostics. The score record embeds the configs and writes the matched weekly keys and individual masses to `weeks.csv`, with location totals in `locations.csv`. The paired runs reproduced their training log likelihoods when scored. `make docs` and `git diff --check` passed. The comparison ends at the 2017 tuning split.

Run: 2026-12-16 10:00
