# No-shift control for the US PCR reporting benchmark

Harmonics led the linear weather model in all 40 location comparisons in the synthetic no-shift control. In the companion PCR reporting-shift scenario, linear weather led in two of 40, both in HHS Region 1. The highest linear gain was −6.19 log units without the shift and +5.35 with it. Neither scenario crossed the 6.14-log-unit benchmark. These runs advance the M4 score interpretation by matching the generating fit and design of the two synthetic scenarios. [Shift benchmark](https://github.com/will-s-hart/rsv-seasonality/pull/453) · [M4 score proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411) · [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108)

| Location | Linear wins, control | Linear wins, shift | Control median (range) | Shift median (range) |
| --- | ---: | ---: | ---: | ---: |
| Hokkaido | 0/10 | 0/10 | −16.928 (−25.879 to −6.189) | −19.094 (−23.409 to −16.243) |
| Okinawa | 0/10 | 0/10 | −25.724 (−36.387 to −16.485) | −26.113 (−33.390 to −19.710) |
| HHS Region 1 | 0/10 | 2/10 | −18.977 (−21.449 to −14.698) | −4.867 (−11.225 to +5.353) |
| HHS Region 5 | 0/10 | 0/10 | −24.034 (−32.956 to −17.188) | −19.639 (−31.025 to −8.045) |

Gains use linear minus harmonic log scores over 52 complete 2017-equivalent native weeks in each comparison. All ten pairs in each scenario met the gradient cutoff. The largest selected gradients in the no-shift control were `9.80e-5` for harmonics and `5.01e-6` for linear weather. The differences describe two finite synthetic experiments with one generating fit, shift date and magnitude. Within each draw, the four location scores come from the same two refitted models.

## Matched design

The `fitted` control uses the configured 24-start harmonic fit, simulation seed `202612173` and the same pilot exposures, demography, weather and complete native weeks as #453. Ten draws each contain 830 synthetic training weeks and 208 synthetic 2017-equivalent tuning weeks across the four locations. The control retains the fitted observation laws throughout. The #453 generator divides US PCR positive-to-background odds by 1.5 from the first eligible native week on or after 1 July 2016. Both generators retain the fitted Japan NB2 shape and US PCR concentration. [Generating fit and input exports](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [Reporting-shift design](https://github.com/will-s-hart/rsv-seasonality/pull/453)

The two refits in each draw use the same eight-start algorithm and optimizer seed `20261209`, baseline screen, zero weather lag, 0.02 opening prehistory cap and time-invariant reporting parameters. Each gain sums the paired weeks for linear weather minus harmonics at one location. A draw qualifies when both fits meet the `1e-4` maximum absolute gradient threshold. We compare scenario-level counts and score ranges. The same simulation seed holds the setting fixed, but changing probabilities can change how the sampler consumes its random stream, so draw numbers do not define matched observations across scenarios. This comparison uses synthetic training and 2017-equivalent tuning counts and stops at the ten planned draws.

## Reproduction

Run from `6e95e31` with Julia 1.12.6 and the pinned fitting environment. Set `DEMOGRAPHY` and `WEATHER` to the existing pilot daily inputs, `TRAINING` and `TUNING` to the separate baseline-screened all-location 2013–2016 and 2017 exports, and `TEACHER` to the saved temporal harmonic fit from #432. Set `OUT` to a new scratch output directory and `SHIFTED` to the existing #453 scenario and refit outputs. The control scenario's weekly table has SHA-256 `ae94da2f9624371e4cea1000fd5211303ae750bda54663ec15b43ac38c7d2923`. [Unshifted generator and refitter](https://github.com/will-s-hart/rsv-seasonality/tree/6e95e31518a4534535db093591b65af12aad0b23) · [Teacher and export commands](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [Shifted run command](https://github.com/will-s-hart/rsv-seasonality/pull/453)

```sh
export OPENBLAS_NUM_THREADS=1
julia --startup-file=no --threads=1 --project=environments/pilot-profile \
    scripts/pilot_recovery_scenarios.jl --retained-observations \
    "$DEMOGRAPHY" "$TRAINING" "$TUNING" "$WEATHER" "$TEACHER" "$OUT/scenario" fitted 202612173 10

for draw in $(seq 1 10); do
    RSV_PROFILE_HISTORY_MAX=0.02 julia --startup-file=no --threads=1 --project=environments/pilot-profile \
        scripts/pilot_recovery_null_refit.jl --retained-observations \
        "$DEMOGRAPHY" "$TRAINING" "$TUNING" "$WEATHER" "$OUT/scenario" \
        "$OUT/refits/replicate-$draw" "$draw" || exit 1
done
```

The scenario writes its fixed inputs and generator settings to `run.toml`. Each refit's `locations.csv` contains both models' scores, and its `run.toml` records all starts and the selected gradient. The comparison below writes one aggregate row per scenario, draw and location.

<details>
<summary>Aggregate the two benchmarks</summary>

```sh
julia --startup-file=no --project=environments/pilot-profile - \
    "$OUT" "$SHIFTED" "$OUT/paired.csv" <<'JULIA'
using Printf, Statistics, TOML
include(joinpath(pwd(), "scripts/pilot_training_profile.jl"))

function paired_scores(root)
    result = NamedTuple[]
    for draw in 1:10
        folder = joinpath(root, "refits", "replicate-$draw")
        record = TOML.parsefile(joinpath(folder, "run.toml"))
        @assert record["replicates"] == [draw] && record["starts"] == 8
        @assert record["optimizer_seed"] == 20261209 && record["history_max"] == 0.02
        rows = plain_csv(read(joinpath(folder, "locations.csv"), String))
        @assert length(rows) == 8
        for location in IDS
            harmonic = only(row for row in rows if row["location_id"] == location && row["variant"] == "no_climate")
            linear = only(row for row in rows if row["location_id"] == location && row["variant"] == "linear")
            @assert harmonic["tuning_weeks"] == linear["tuning_weeks"] == "52"
            gradient(row) = parse(Float64, row["training_gradient_maximum"])
            score(row) = parse(Float64, row["tuning_log_score"])
            push!(result, (; draw, location, weeks=52, gain=score(linear) - score(harmonic),
                           harmonic_gradient=gradient(harmonic), linear_gradient=gradient(linear),
                           qualified=max(gradient(harmonic), gradient(linear)) <= 1e-4))
        end
    end
    return result
end

control, shifted, output = ARGS
unshifted_design, shifted_design = map(path -> TOML.parsefile(joinpath(path, "scenario", "run.toml")),
                                       (control, shifted))
@assert unshifted_design["scenario"] == "fitted" && shifted_design["scenario"] == "us_pcr_odds_shift"
for key in ("seed", "source_fit", "weeks_per_replicate", "training_observations_sha256",
            "tuning_observations_sha256", "weather_sha256", "demography_sha256")
    @assert unshifted_design[key] == shifted_design[key]
end
scenarios = (("unshifted", paired_scores(control)), ("shifted", paired_scores(shifted)))
open(output, "w") do io
    csv(io, "scenario", keys(first(scenarios[1][2]))...)
    for (scenario, rows) in scenarios
        for row in rows
            csv(io, scenario, values(row)...)
        end
    end
end
for (scenario, rows) in scenarios
    qualified = filter(row -> row.qualified, rows)
    println(scenario, ": qualified draws ", sort!(unique(row.draw for row in qualified)),
            ", linear wins ", count(row -> row.gain > 0, qualified),
            ", gains above 6.14 ", count(row -> row.gain > 6.14, qualified),
            ", maximum gradients ", maximum(row.harmonic_gradient for row in rows),
            ", ", maximum(row.linear_gradient for row in rows))
    for location in IDS
        scores = [row.gain for row in qualified if row.location == location]
        @printf("%s: %d/%d gains above zero, median %+.3f, range %+.3f to %+.3f\n",
                location, count(>(0), scores), length(scores), median(scores), extrema(scores)...)
    end
end
JULIA
```

</details>

The aggregate score table has SHA-256 `815bab23d082ea93ed0a4e4c7c7c2623ca0984cab7a548da7dab38af14229d63`.

Run: 2026-12-17 22:00
