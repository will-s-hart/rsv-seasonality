# Synthetic fitted-linear stress control on the pilot weather

Across three fitted-linear synthetic draws, linear weather recovered the generating response most closely in all 12 location–draw comparisons. The fixed neural comparator led two local tuning scores, and its two-country gain ranged from −0.471 to −0.274 log units.

This M3 sensitivity asks whether the four-unit shared neural comparator can appear to improve prediction when the data come from a fitted linear response. It repeats the fixed-setting comparison from the [synthetic linear stress test](https://github.com/will-s-hart/rsv-seasonality/pull/430) on the pilot weather, demography and weekly observation design. The generating fit uses the provisional zero-lag linear model estimated on retained 2013–2016 outcomes. The refits and 2017-equivalent scores use simulated observations throughout. [M3 promotion evidence](https://github.com/will-s-hart/rsv-seasonality/issues/425)

## Synthetic results

Each draw compares harmonics, linear weather and the fixed four-unit shared neural candidate with L2 penalty 0.1. The harmonic comparator has a zero climate term for the recovery calculation. Each location contributes the same 52 complete native tuning weeks to all three scores. Recovery errors compare each curve with the generating response on the 1,461 training-weather days after centering both curves within location.

| Draw | Joint gain | Harmonic max gradient | Linear max gradient | Neural max gradient | All three pass |
| --- | ---: | ---: | ---: | ---: | --- |
| 1 | −0.471 | `1.53e-09` | `8.67e-08` | `7.38e-07` | Yes |
| 2 | −0.434 | `5.23e-08` | `7.41e-08` | `3.83e-06` | Yes |
| 3 | −0.274 | `2.01e-06` | `9.58e-06` | `2.59e-05` | Yes |

| Draw | Location | Neural gain | Harmonic RMSE | Linear RMSE | Neural RMSE |
| --- | --- | ---: | ---: | ---: | ---: |
| 1 | Hokkaido | +0.808 | 0.0519 | 0.0033 | 0.0442 |
| 1 | Okinawa | −3.949 | 0.0480 | 0.0073 | 0.0586 |
| 1 | HHS Region 1 | −1.268 | 0.0618 | 0.0034 | 0.0689 |
| 1 | HHS Region 5 | −0.471 | 0.0694 | 0.0033 | 0.0603 |
| 2 | Hokkaido | −0.434 | 0.0519 | 0.0016 | 0.0260 |
| 2 | Okinawa | −2.659 | 0.0480 | 0.0039 | 0.0549 |
| 2 | HHS Region 1 | −0.371 | 0.0618 | 0.0018 | 0.0457 |
| 2 | HHS Region 5 | −1.771 | 0.0694 | 0.0017 | 0.0353 |
| 3 | Hokkaido | −0.274 | 0.0519 | 0.0008 | 0.0123 |
| 3 | Okinawa | −4.159 | 0.0480 | 0.0002 | 0.0402 |
| 3 | HHS Region 1 | +0.400 | 0.0618 | 0.0008 | 0.0239 |
| 3 | HHS Region 5 | −1.511 | 0.0694 | 0.0009 | 0.0203 |

All nine refits passed the gradient threshold. The best tuning scores went to linear weather in nine comparisons, shared neural in two and harmonics in one. The two neural wins occurred in different draws. The largest difference between the best and third-best recorded start objectives was 4.160 log units in the first draw, for the neural fit. These three draws describe the fixed setting on this pilot design and are too few to estimate a false-promotion rate.

## Reproduction

Use Julia 1.12.6 and the pinned profile environment. Use the four-location baseline retained training and tuning exports, the staged demography and fixed regional weather. The linear generating fit is the [configured M4 temporal training fit](https://github.com/will-s-hart/rsv-seasonality/pull/432) at `6726f98`. Its maximum absolute gradient was `2.82e-7`.

```sh
julia --startup-file=no --threads=1 --project=environments/pilot-profile \
  scripts/pilot_training_fit.jl --retained-observations \
  "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$REGIONAL_WEATHER" "$LINEAR_FIT" \
  --config configs/m4/linear-temporal.toml

julia --startup-file=no --threads=1 --project=environments/pilot-profile \
  scripts/pilot_recovery_scenarios.jl --retained-observations \
  "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" \
  "$LINEAR_FIT" "$SCENARIO" --config configs/m4/recovery-linear-teacher-scenario.toml

mkdir -p "$OUT"
for draw in 1 2 3; do
  sed -e "s/^first_replicate = 1$/first_replicate = $draw/" \
      -e "s/^last_replicate = 3$/last_replicate = $draw/" \
      configs/m4/recovery-linear-teacher-refits.toml > "$OUT/draw-$draw.toml"
  julia --startup-file=no --threads=1 --project=environments/pilot-profile \
    scripts/pilot_recovery_null_refit.jl --retained-observations \
    "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" \
    "$SCENARIO" "$OUT/draw-$draw" --config "$OUT/draw-$draw.toml" --teacher "$LINEAR_FIT" || exit "$?"
done
```

The seeded scenario contains 830 training and 208 tuning weeks per draw. Its `weeks.csv` SHA-256 is `9227c75d36a96df13232a450713d8da72348596856becd5696103b476282106d`. The fit runner records the source fit and scenario digests, selected gradient and all eight start diagnostics in `run.toml`. It checks population balance and replays the penalized training objective to within `1e-6`.

Use `tuning_log_score` and `weather_response_rmse` in each draw's `locations.csv`. Shared-neural gain is its 2017-equivalent log score minus the greater of the harmonic and linear scores on the same 52 complete native weeks. The joint gain takes the smaller of the best location gains in Japan and in the US. Recovery error is the RMSE in log-response units after subtracting the location's training-weather mean from each curve. Qualification requires all three maximum absolute gradients to be at most `1e-4`.

The scenario and refits ran at clean commit `00587a7`. Julia 1.11.2 passed `make check`. Julia 1.12.6 passed `make test-profile`, including 36 configured-recovery assertions. `make docs` and `git diff --check` passed.

Run: 2026-12-16 01:00
