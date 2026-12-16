# PCR screens in the temporal pilot pair

Zero-lag linear weather scored above harmonics at all four locations after each PCR screen refit. The converged 100-test pair raised linear's gain in HHS Region 1 by 2.28 log units and lowered it in Region 5 by 0.64. The CDC flag screen changed the gains more, including a 14.50-log-unit reduction in Region 5. Its selected linear fit exceeded the gradient threshold, which limits interpretation of that comparison. Keep the baseline screen as the proposed primary choice for [M4](https://github.com/will-s-hart/rsv-seasonality/issues/108).

This empirical sensitivity advances the screens item of the freeze proposal. The temporal pair used 2013–2016 training weeks, NB2 with the sentinel-site offset in Japan, beta-binomial PCR in the US and a prehistory ceiling of 0.02. Each screen used 24 seeded harmonic starts and eight linear starts. The 100-test screen omitted 36 Region 1 training weeks. The flag screen retained explicitly unflagged weeks and omitted two in Region 1 and one in Region 5. Both Japanese locations retained 207 training weeks in every comparison. [Baseline fit and settings](https://github.com/will-s-hart/rsv-seasonality/pull/432)

The three tuning exports were byte-identical. Every score below uses the same 52 complete 2017 weeks per location, with each refit's parameters fixed through tuning. Higher log scores are better.

| Screen | Location | Harmonic score | Linear score | Linear gain |
| --- | --- | ---: | ---: | ---: |
| Baseline | Hokkaido | −528.86 | −396.33 | +132.53 |
| Baseline | Okinawa | −222.46 | −216.52 | +5.94 |
| Baseline | HHS Region 1 | −264.11 | −215.35 | +48.76 |
| Baseline | HHS Region 5 | −291.19 | −269.28 | +21.91 |
| Minimum 100 tests | Hokkaido | −528.86 | −402.13 | +126.72 |
| Minimum 100 tests | Okinawa | −222.46 | −216.39 | +6.07 |
| Minimum 100 tests | HHS Region 1 | −259.19 | −208.15 | +51.04 |
| Minimum 100 tests | HHS Region 5 | −290.06 | −268.79 | +21.27 |
| CDC flag | Hokkaido | −552.62 | −396.33 | +156.29 |
| CDC flag | Okinawa | −222.95 | −216.45 | +6.50 |
| CDC flag | HHS Region 1 | −255.54 | −215.64 | +39.90 |
| CDC flag | HHS Region 5 | −277.32 | −269.91 | +7.41 |

The minimum-100-test fits reached maximum absolute gradients of `6.06e-5` for harmonics and `1.13e-6` for linear weather. The CDC flag fits reached `3.49e-7` for harmonics and `3.69e-4` for linear weather. For the flagged linear fit, seven start objectives clustered within `2e-6` of the selected objective and each exceeded the `1e-4` gradient rule. The converged start had an objective 388.06 log units higher. The scope is the pre-freeze temporal comparison.

## Reproduce

Run the sensitivities at `1905e13` with Julia 1.12.6. Set `PILOT_BUNDLE` to the pinned bundle (`weekly.csv` SHA-256 `bd99a425b5c5701c1c2f4b3483902e384de0be847c0547f66fd63bad91a2fe1e`), `REGIONAL_WEATHER` to the regional daily weather CSV (`5db82de8f5196456b5637268e15afbfd7759804475458ec26b5754a5a81093c3`) and `OUTPUT` to a fresh directory. Use the [baseline temporal commands](https://github.com/will-s-hart/rsv-seasonality/pull/432) for the baseline pair.

```sh
mkdir -p "$OUTPUT"
for screen in min_100_tests unflagged; do
  run="$OUTPUT/$screen"
  mkdir "$run"
  for role in training tuning; do
    python3 -B python/export_pilot_fit_observations.py "$PILOT_BUNDLE" \
      --target none --purpose "$role" --screen "$screen" > "$run/$role.csv"
  done
  for model in harmonic linear; do
    sed 's/^screen = "baseline"$/screen = "'"$screen"'"/' \
      "configs/m4/$model-temporal.toml" > "$run/$model-temporal.toml"
    OPENBLAS_NUM_THREADS=1 julia --startup-file=no --threads=1 \
      --project=environments/pilot-profile scripts/pilot_training_fit.jl \
      --retained-observations "$PILOT_BUNDLE/demography" "$run/training.csv" \
      "$REGIONAL_WEATHER" "$run/$model" --config "$run/$model-temporal.toml"
  done
  cp configs/m4/score-temporal.toml "$run/"
  OPENBLAS_NUM_THREADS=1 julia --startup-file=no --threads=1 \
    --project=environments/pilot-profile scripts/pilot_tuning_score.jl \
    --retained-observations "$PILOT_BUNDLE/demography" "$run/training.csv" "$run/tuning.csv" \
    "$REGIONAL_WEATHER" "$run/tuning" --config "$run/score-temporal.toml" "$run/harmonic" "$run/linear"
done
```

The run records carry the exact export digests, TOMLs and per-start objectives and gradients. The scorer writes the location totals to `locations.csv` and the matching native-week keys to `weeks.csv`. For the unflagged screen, the export applies the flag filter before the Julia fit and scorer read the data.

`make check` passed on Julia 1.11.2, and `make test-profile` passed on Julia 1.12.6. The synthetic tests cover the test-count boundary and a configured score round-trip. `make docs` and `git diff --check` passed.

Run: 2026-12-16 10:00
