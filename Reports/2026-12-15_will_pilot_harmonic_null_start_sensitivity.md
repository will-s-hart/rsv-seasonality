# Harmonic optimizer sensitivity on three synthetic pilot draws

The 24-start harmonic search left the descriptive 6.14-log-unit benchmark unchanged at the reported precision in these three synthetic draws. The largest linear gain was still in Hokkaido on reporting-shift draw 3, where it moved from +6.137177435 to +6.137177659. The largest absolute change across all 12 location comparisons was `4.21e-7` log units, and each location had the same winning model.

This M3 sensitivity tests the broader harmonic search in the [M4 freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411). The fitted harmonic-null draw 3 and Japan reporting-shift draw 3 had the largest linear gains in their respective scenarios. Harmonic-null draw 10 was the only pair with a selected harmonic gradient above `1e-4`. These three draws define the scope. [Original matched comparisons](https://github.com/will-s-hart/rsv-seasonality/pull/407)

Each refit kept the provisional observation laws, lag, screen, optimizer seed and 1,000-iteration budget per start. The comparison reuses each saved eight-start linear score and scores the eight-start and 24-start harmonic fits on the same 52 synthetic 2017-equivalent weeks per location. Gains are linear minus harmonic log score.

| Draw | Hokkaido | Okinawa | HHS Region 1 | HHS Region 5 |
| --- | ---: | ---: | ---: | ---: |
| Harmonic null 3 | −9.859 → −9.859 | −35.272 → −35.272 | +4.912 → +4.912 | −13.246 → −13.246 |
| Reporting shift 3 | +6.137 → +6.137 | −22.679 → −22.679 | −21.420 → −21.420 | −17.101 → −17.101 |
| Harmonic null 10 | −13.577 → −13.577 | −8.560 → −8.560 | −28.658 → −28.658 | −23.335 → −23.335 |

The harmonic refits reproduced all of the first eight start objectives exactly. The best-three spread below is the largest minus the smallest objective among the three best starts before the final selected-fit polish.

| Draw | Harmonic max gradient, 8 → 24 starts | Harmonic best-three spread, 8 → 24 starts |
| --- | ---: | ---: |
| Harmonic null 3 | `1.67e-6` → `1.67e-6` | `1.66e-8` → `8.57e-10` |
| Reporting shift 3 | `4.12e-5` → `7.54e-7` | 8.04 → `2.41e-8` |
| Harmonic null 10 | `2.79e-4` → `2.79e-4` | 16.30 → 16.30 |

Harmonic-null draw 10 still exceeds the `1e-4` threshold. Its four linear gains remain negative and its pair remains outside the convergence-screened benchmark. The result covers the two earlier maxima and the flagged draw. A benchmark based on 24-start searches for all draws would require the other 17 refits.

## Reproduction

Use the [pinned Julia 1.12.6 environment](../environments/pilot-profile/README.md) and commit `9fc8392c7461c3249f860d63f1108ba320efb46d`. The two scenario directories come from [#406](https://github.com/will-s-hart/rsv-seasonality/pull/406), with seeds `202612141` and `202612142`. Keep their original run TOMLs and synthetic native-week CSVs. Set `PILOT_BUNDLE` and `REGIONAL_WEATHER` to the pinned staged inputs and `OUTPUT` to an empty directory. The recipe selects only harmonics and expands the seeded search from eight to 24 starts. It uses the existing likelihood, score and run-record functions.

```bash
julia --startup-file=no --threads=1 --project=environments/pilot-profile \
  - "$PILOT_BUNDLE" "$REGIONAL_WEATHER" "$HARMONIC_NULL_SCENARIOS" "$SHIFT_SCENARIOS" "$OUTPUT" <<'JULIA'
function harmonic_only(expression)
    expression == :(const NULL_REFIT_VARIANTS = ("no_climate", "linear")) &&
        return :(const NULL_REFIT_VARIANTS = ("no_climate",))
    expression == :(const NULL_REFIT_STARTS = 8) &&
        return :(const NULL_REFIT_STARTS = 24)
    return expression
end

include(harmonic_only, joinpath(pwd(), "scripts/pilot_recovery_null_refit.jl"))
@assert NULL_REFIT_VARIANTS == ("no_climate",) && NULL_REFIT_STARTS == 24
BLAS.set_num_threads(1)
panel, weather, null_draws, shift_draws, output = ARGS
for (label, draw_directory, replicate) in (
    ("harmonic-null", null_draws, 3),
    ("japan-reporting-shift", shift_draws, 3),
    ("harmonic-null", null_draws, 10),
)
    destination = joinpath(output, label, "replicate-$replicate")
    run_null_refit(panel, weather, draw_directory, destination, replicate:replicate)
end
JULIA
```

For each draw and location, subtract the new harmonic `tuning_log_score` from the original linear `tuning_log_score` in the saved [#407](https://github.com/will-s-hart/rsv-seasonality/pull/407) `locations.csv`. This keeps the selected synthetic draw and the 2017 observation keys fixed.

The recovery runner checked population balance and agreement between the replayed and optimized training likelihoods. The new and prior records match on scenario and pilot input digests, scoring windows, and optimizer settings apart from the expanded starts and thread count. All original linear fits met the gradient threshold.
