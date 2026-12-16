# Shared-neural tuning and response recovery under a fitted linear pilot model

The four-setting grid cleared the two-country zero cutoff on one of three fully converged fitted-linear draws. Its largest joint gain was +0.028 log units. The score-selected neural response on that draw had 1.81 to 3.31 times the linear recovery error across the four locations.

This synthetic sensitivity extends the [fixed four-unit stress control](2026-12-16_will_pilot_linear_recovery_control.md) on the same three prespecified draws. It covers the four width and L2 settings used for empirical tuning. The generating response is the provisional zero-lag linear fit on 2013–2016 outcomes at all four locations. The refits use synthetic counts and the same 2017-equivalent native weeks. This advances the M3 promotion-rule evidence and stops at these three matched draws. [M3 milestone](https://github.com/will-s-hart/rsv-seasonality/issues/425) · [M2 grid](https://github.com/will-s-hart/rsv-seasonality/pull/408) · [Illustrative-weather stress test](https://github.com/will-s-hart/rsv-seasonality/pull/430)

## Prediction

At each location, subtract the better harmonic or linear 2017-equivalent score from the neural score on all 52 common complete weeks. For a given setting, take the highest gain within each country and then take the smaller of those two gains. The grid statistic maximizes that quantity across the four settings. A draw qualifies when the harmonic, linear and all four neural fits have a maximum absolute training gradient at most `1e-4`. The prediction check asks whether any setting clears zero. [Promotion rule](2026-12-15_will_pilot_neural_promotion.md#synthetic-results)

| Draw | Units | L2 | Hokkaido | Okinawa | HHS Region 1 | HHS Region 5 | Two-country gain | Neural max gradient |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 2 | 0.1 | +0.028 | −0.274 | −0.201 | +0.600 | +0.028 | `4.19e-05` |
| 1 | 2 | 1 | +0.016 | −0.032 | +0.116 | +0.561 | +0.016 | `1.84e-06` |
| 1 | 4 | 0.1 | +0.808 | −3.949 | −1.268 | −0.471 | −0.471 | `7.38e-07` |
| 1 | 4 | 1 | +0.016 | −0.030 | +0.117 | +0.570 | +0.016 | `5.77e-05` |
| 2 | 2 | 0.1 | +0.254 | −0.261 | −1.384 | −2.332 | −1.384 | `1.55e-06` |
| 2 | 2 | 1 | −0.355 | −0.155 | −0.305 | −0.473 | −0.305 | `1.65e-06` |
| 2 | 4 | 0.1 | −0.434 | −2.659 | −0.371 | −1.771 | −0.434 | `3.83e-06` |
| 2 | 4 | 1 | −0.353 | −0.159 | −0.309 | −0.475 | −0.309 | `4.3e-08` |
| 3 | 2 | 0.1 | −0.686 | −0.595 | −1.536 | −1.055 | −1.055 | `3.72e-05` |
| 3 | 2 | 1 | −0.614 | +0.106 | −0.722 | −1.373 | −0.722 | `5.37e-05` |
| 3 | 4 | 0.1 | −0.274 | −4.159 | +0.400 | −1.511 | −0.274 | `2.59e-05` |
| 3 | 4 | 1 | −0.584 | +0.110 | −0.684 | −1.358 | −0.684 | `5.01e-07` |

All three grids met the gradient criterion. The best converged settings gave joint gains of +0.028, −0.305 and −0.274 for draws 1–3, respectively. Draw 1 supplied all three crossings. The earlier fixed four-unit setting at L2 0.1 scored −0.471 on that draw.

The 18 repeated harmonic and linear fits matched their retained references exactly on training likelihood, tuning scores, response RMSE and all recorded optimizer-start diagnostics. The largest gap between the best and third-best neural start objectives among the new fits was 0.285 log units, for the two-unit L2 0.1 fit on draw 1.

## Supported-weather response recovery

Recovery error is the RMSE between the estimated and generating log-response curves after centering each curve on the same 1,461 training-weather days in each location. A ratio above one means the candidate's RMSE was larger than the linear refit's. The harmonic comparator contributes a zero weather response.

The proposed formal recovery check uses the fitted-neural positive control. Here the linear generating fit provides a diagnostic for interpreting any predictive zero-gate crossing under linear truth. [Positive-control recovery](https://github.com/will-s-hart/rsv-seasonality/pull/416) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

Linear had the lowest centered error in all 48 setting-by-location comparisons. The table gives the neural-to-linear RMSE ratio for each setting whose predictive gain cleared zero.

| Draw 1 setting | Hokkaido | Okinawa | HHS Region 1 | HHS Region 5 |
| --- | --- | --- | --- | --- |
| 2 units, L2 0.1 | 1.813 | 2.025 | 3.314 | 2.685 |
| 2 units, L2 1 | 1.005 | 1.139 | 1.093 | 1.304 |
| 4 units, L2 1 | 1.002 | 1.150 | 1.098 | 1.315 |

These three matched draws describe the sensitivity to a fitted-linear generating response. The sample leaves the false-promotion frequency undetermined.

## Reproduction

Use Julia 1.12.6 in the pinned profile environment at `1433fa8`. Use the prior report's retained temporal training and tuning exports, demography, weather, fitted linear model and three-draw scenario. The observations passed to the fit command are the isolated training and tuning exports. The runner replaces their counts with the selected synthetic draw before fitting. Reuse the prior report's harmonic, linear and four-unit L2 0.1 records for each draw. The three additional configurations repeat both simple fits on the same draw for paired comparison. [Fixed-setting reproduction and source inputs](2026-12-16_will_pilot_linear_recovery_control.md#reproduction)

```sh
mkdir -p "$OUT"
for draw in 1 2 3; do
  while read -r width penalty; do
    name="draw-$draw-w$width-l2-$penalty"
    sed -e "s/^first_replicate = 1$/first_replicate = $draw/" \
        -e "s/^last_replicate = 3$/last_replicate = $draw/" \
        -e "s/^hidden_units = 4$/hidden_units = $width/" \
        -e "s/^l2_penalty = 0.1$/l2_penalty = $penalty/" \
        configs/m4/recovery-linear-teacher-refits.toml > "$OUT/$name.toml"
    OPENBLAS_NUM_THREADS=1 julia --startup-file=no --threads=4 \
      --project=environments/pilot-profile scripts/pilot_recovery_null_refit.jl \
      --retained-observations "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" \
      "$REGIONAL_WEATHER" "$SCENARIO" "$OUT/$name" --config "$OUT/$name.toml" \
      --teacher "$LINEAR_FIT" || exit "$?"
  done <<'SETTINGS'
2 0.1
2 1.0
4 1.0
SETTINGS
done
```

Derive the score gains from `tuning_log_score` and recovery ratios from `weather_response_rmse` in each `locations.csv`. The run records pin both isolated observation exports, the scenario and generating fit, and retain the objective and maximum absolute gradient for all eight starts. The scenario seed is `202612160` and the optimizer seed is `20261209`. The runner checked that the penalized likelihood replay matched the selected objective to `1e-6`. `make docs` and `git diff --check` passed.

Run: 2026-12-16 07:00
