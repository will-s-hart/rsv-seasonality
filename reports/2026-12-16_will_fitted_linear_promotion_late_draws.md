# Fitted-linear pilot recovery on draws 8–10

The shared-neural grid cleared zero in both countries on **3 of 3 convergence-qualified synthetic draws** from the fitted linear model. The largest two-country gain was +0.538 log units. Linear had the smallest centered response error in 46 of 48 setting–location–draw comparisons. 3 of 3 complete draws met the gradient criterion.

This shard records 12 configured runs and 18 seeded model fits against the [M3 promotion rule](https://github.com/will-s-hart/rsv-seasonality/issues/425). It follows the same [fitted-linear scenario and grid](2026-12-16_will_fitted_linear_promotion_extension.md) on the four pilot locations. Each fit uses 830 complete synthetic training weeks and 52 complete 2017-equivalent weeks per location. The harmonic and linear comparators and four shared-neural settings each use eight starts. The predictive gain subtracts each location's better simple score, takes the larger gain within each country for the same neural setting, then takes the smaller of those two values. The best setting maximizes that two-country gain.

| Draw | Best setting, width / L2 | Best Japan gain | Best US gain | Two-country gain | All six fit gradients ≤ `1e-4` |
| --- | --- | ---: | ---: | ---: | --- |
| 8 | 2 / 1 | +0.050 | +0.234 | +0.050 | Yes |
| 9 | 4 / 0.1 | +0.334 | +0.461 | +0.334 | Yes |
| 10 | 4 / 0.1 | +0.546 | +0.538 | +0.538 | Yes |

For qualifying settings that cleared zero, the table gives the ratio of neural to linear centered response RMSE. Errors use the 1,461 training-weather days at each location, in log-response units. Ratios above 1 favor linear.

| Draw | Width / L2 | Two-country gain | Hokkaido | Okinawa | Region 1 | Region 5 |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 8 | 2 / 1 | +0.050 | 1.702 | 0.907 | 1.665 | 1.731 |
| 8 | 4 / 1 | +0.041 | 1.711 | 0.924 | 1.630 | 1.708 |
| 9 | 2 / 0.1 | +0.321 | 5.407 | 2.499 | 7.770 | 5.657 |
| 9 | 4 / 0.1 | +0.334 | 5.856 | 2.315 | 8.639 | 6.350 |
| 10 | 2 / 0.1 | +0.337 | 2.263 | 1.825 | 2.813 | 2.218 |
| 10 | 2 / 1 | +0.415 | 1.609 | 1.235 | 1.739 | 1.472 |
| 10 | 4 / 0.1 | +0.538 | 8.395 | 8.019 | 9.721 | 8.283 |
| 10 | 4 / 1 | +0.431 | 1.698 | 1.304 | 1.849 | 1.538 |

The largest best-three neural start objective spread was 0.345 log units (draw 10, width 4, L2 0.1).

The fitted-linear scenario is a stress control for the predictive gate. The promotion proposal uses a separate response-recovery requirement under known neural truth.

## Reproduction

Use Julia 1.12.6 and the pinned profile environment at `7c2ec1b`. Reuse the ten-draw scenario and its [generation recipe](2026-12-16_will_fitted_linear_promotion_extension.md#reproduction), with seed `202612160` and the [2013–2016 temporal linear fit](https://github.com/will-s-hart/rsv-seasonality/pull/432). Set `SCENARIO` to the existing scenario directory, `LINEAR_FIT` to that training fit and `OUT` to a new refit directory. Use the same demography, weather and isolated training and tuning design exports as the earlier shard. The first setting of draw 8 used one Julia thread. The remaining draw-8 settings, all of draw 9 and the draw-10 ladder used two. The final three draw-10 settings used four. The refit substitutes each draw's synthetic counts before fitting.

```sh
mkdir -p "$OUT"
run_late_draws() {
  OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02 \
    julia --startup-file=no --threads="$1" --project=environments/pilot-profile \
    - --retained-observations "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" \
    "$REGIONAL_WEATHER" "$SCENARIO" "$OUT" "$LINEAR_FIT" "$2" <<'JULIA'
include("scripts/pilot_recovery_null_refit.jl")
BLAS.set_num_threads(1)
observations, args = fit_observation_args(ARGS; tuning=true)
weather, scenario, output, teacher_directory, stop_after = args
base = TOML.parsefile("configs/m4/recovery-linear-teacher-refits.toml")
for draw in 8:10, (index, (width, penalty)) in enumerate(((4, 0.1), (2, 0.1), (2, 1.0), (4, 1.0)))
    mode = index == 1 ? "linear_teacher_ladder" : "linear_teacher_neural"
    name = "draw-$draw-w$width-l2-$penalty"
    config = merge(base, Dict("mode" => mode, "first_replicate" => draw,
                       "last_replicate" => draw, "hidden_units" => width, "l2_penalty" => penalty))
    path = joinpath(output, "$name.toml")
    open(io -> TOML.print(io, config; sorted=true), path, "w")
    destination = joinpath(output, name)
    isdir(destination) && continue
    run_configured_null_refit(observations, weather, scenario, destination, path; teacher_directory)
    name == stop_after && exit()
end
JULIA
}
run_late_draws 1 draw-8-w4-l2-0.1
run_late_draws 2 draw-10-w4-l2-0.1
run_late_draws 4 ""
```

Use both simple scores from the four-unit L2 0.1 fit and the shared-neural scores from all four settings. Each `locations.csv` gives the tuning log score and centered weather-response error by location. Each `run.toml` includes its configured settings, scenario and input digests, and fit diagnostics. Every refit and score used synthetic 2013–2017-equivalent counts. The input and configuration checks, `make docs` and `git diff --check` passed.

Run: 2026-12-16 10:00
