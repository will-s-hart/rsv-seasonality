# Paired synthetic recovery for the country-mixed comparator

All three scenarios have ten paired draws. Country-mixed won five of eight convergence-qualified Hokkaido comparisons under the reporting shift, where the generating weather contribution was zero. It recorded zero qualifying location wins under the harmonic null. In the shared-truth scenario, country-mixed won 12 of 28 location scores and shared neural recovered the generating response more closely in 24 of 28 comparisons.

This advances M3’s per-location tuning win counts and recovery comparison for the country-mixed model. It ends with that secondary model’s synthetic evidence for the freeze decision. The design pairs harmonics, linear weather, a shared four-unit neural model with L2 0.1, and the country-mixed model with the same width and common penalty plus a deviation penalty of 0.4. [M3 plan](../notes/analysis-plan.md#m3-recovery-on-the-pilot-weather) · [Secondary model specification](https://github.com/will-s-hart/rsv-seasonality/pull/410)

## Synthetic results

Each win is the highest log predictive mass summed over 52 common complete 2017-equivalent native weeks in one location. The primary comparison requires all four selected training fits to satisfy the maximum absolute gradient threshold of `1e-4`. Score changes are paired within draw and location.

All four fits qualified on 7 shared-truth, 9 harmonic-null and 8 reporting-shift draws. In total, 114 of 120 selected fits passed. The excluded harmonic-null draw was 10 (harmonics, `2.79e-4`). The excluded reporting-shift draws were 4 (shared neural, `1.13e-3`) and 5 (country-mixed, `3.89e-4`). Shared-truth exclusions were draws 5 and 7 (country-mixed, `7.28e-4` and `1.10e-4`) and draw 9 (shared neural, `1.35e-4`). The largest passing country-mixed gradient was `9.86e-5`. The spread between the best and third-best start objectives ranged from below `1e-7` to 39.74 log units for passing mixed fits and reached 73.76 on shared-truth draw 5. Each score change in the table is country-mixed minus shared neural. The recovery error columns give the median for shared and country-mixed.

| Scenario | Location | Wins, harmonics / linear / shared / mixed | Paired log-score change, median [range] | Shared / mixed error |
| --- | --- | ---: | ---: | ---: |
| Shared truth | Hokkaido | 1 / 0 / 5 / 1 | −1.24 [−22.28, +14.53] | 0.0410 / 0.0492 |
| Shared truth | Okinawa | 0 / 0 / 3 / 4 | +0.38 [−14.10, +17.13] | 0.0415 / 0.0510 |
| Shared truth | HHS Region 1 | 0 / 0 / 4 / 3 | −0.14 [−1.55, +4.64] | 0.0490 / 0.0779 |
| Shared truth | HHS Region 5 | 1 / 0 / 2 / 4 | +0.22 [−1.93, +3.43] | 0.0393 / 0.0661 |
| Harmonic null | Hokkaido | 9 / 0 / 0 / 0 | +28.67 [+16.89, +34.41] | 0.1197 / 0.1581 |
| Harmonic null | Okinawa | 9 / 0 / 0 / 0 | −19.27 [−56.50, +0.13] | 0.2193 / 0.1216 |
| Harmonic null | HHS Region 1 | 7 / 0 / 2 / 0 | −17.93 [−41.35, +3.49] | 0.1932 / 0.2961 |
| Harmonic null | HHS Region 5 | 9 / 0 / 0 / 0 | −2.38 [−14.37, +9.50] | 0.1545 / 0.2200 |
| Reporting shift | Hokkaido | 2 / 1 / 0 / 5 | +15.38 [+6.67, +28.28] | 0.1137 / 0.1647 |
| Reporting shift | Okinawa | 8 / 0 / 0 / 0 | −13.49 [−95.79, −2.35] | 0.2054 / 0.1303 |
| Reporting shift | HHS Region 1 | 8 / 0 / 0 / 0 | −13.48 [−37.64, −1.01] | 0.1981 / 0.2689 |
| Reporting shift | HHS Region 5 | 8 / 0 / 0 / 0 | −1.64 [−21.39, +4.09] | 0.1576 / 0.1966 |

The positive control has a shared generating response. It shows the behavior of a country-mixed fit when a shared response is sufficient. Recovery error is the RMSE between fitted and generating contributions after each is centered within location on 1,461 supported training days. The harmonic null and reporting-shift scenarios have zero generating weather contribution, so the same error is the standard deviation of the fitted contribution. [Scenario construction](https://github.com/will-s-hart/rsv-seasonality/pull/406) · [Shared four-unit positive control](https://github.com/will-s-hart/rsv-seasonality/pull/416)

Country-mixed recovered the response more closely in all four locations on the second shared-truth draw, where it also led all four location scores. Shared neural recovered the response more closely in all four locations on the other six converged draws. Mixed led the Region 5 score on draws 6 and 8 while shared recovered the response more closely there.

Under the harmonic null, country-mixed scored below the stronger simple model in every qualifying location comparison. Under the reporting shift, its five Hokkaido wins exceeded the stronger simple model by 0.20 to 16.84 log units. Mixed scored below the stronger simple model in every qualifying comparison in Okinawa and the US. Including flagged fits preserves these null results. The reporting shift let a more flexible fit improve the tuning score where the generating weather contribution was zero. In the positive control, a shared response generated every draw and shared neural had lower median recovery error at every location. These results support the proposed secondary status for the country-mixed readout. [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

Including the three flagged draws gives country-mixed 20 of 40 shared-truth location wins and lower recovery error in 14 of 40 comparisons. Mixed led all four scores and had lower error at all four locations on draw 9, where the shared comparator missed the gradient criterion.

### Draw 5 numerical guard sensitivity

Widening the numerical weight guard from 10 to 12 with the same eight seeded starts brought the maximum gradient from `7.28e-4` to `2.91e-9`. The selected maximum absolute weight was 7.38, where both objective definitions coincide locally. The selected penalized objectives agreed within `8e-12`, and each 2017-equivalent location score changed by at most `1.4e-6` log units. Adding the converged sensitivity fit to the primary sample gives country-mixed 16 of 32 wins and lower error in eight of 32 comparisons. The primary table uses the guard of 10.

## Reproduction

Use the pinned Julia 1.12.6 environment at [the producing revision](https://github.com/will-s-hart/rsv-seasonality/commit/bd86a00d13fc05151900dcda39ee3ed828726b9f), with the staged panel and regional weather. Use the same command at [the main-based revision](https://github.com/will-s-hart/rsv-seasonality/commit/b80c983b89d36ebbd2d213c2071613eec0125a5f) for harmonic-null draw 10. The mixed refits use eight seeded starts, the Japan NB2 sentinel-site offset, US beta-binomial PCR and zero weather lag. Set `SCENARIOS` to a directory containing the two null scenarios from #406 and the shared four-unit teacher scenario. For the positive control use the fit with width 4 and L2 0.1 and generate the ten draws with seed `202612144`. The producing command checks matching exposures, population balance and the training objective after penalty for each refit. [Shared teacher and scenario reproduction](https://github.com/will-s-hart/rsv-seasonality/blob/9ce81b295b16ca7017b567ca4c17e19e8c803264/Reports/2026-12-15_will_pilot_four_unit_recovery.md#reproduction)

```sh
# SCENARIO is harmonic-null, japan-reporting-shift, or shared-teacher.
# For shared-teacher, also append --teacher "$FOUR_UNIT_TEACHER".
julia --startup-file=no --threads=1 --project=environments/pilot-profile \
  scripts/pilot_recovery_null_refit.jl "$PILOT_BUNDLE" "$REGIONAL_WEATHER" \
  "$SCENARIOS/$SCENARIO" "$OUT/$SCENARIO/$REPLICATE" "$REPLICATE" \
  --country-mixed 4 0.1 0.4
```

The matched simple null fits come from #407. Use the width-4, L2-0.1 shard for the shared neural null comparator, with the same draws. The positive control’s three baseline models come from the shared-teacher run above. [Simple null refits](https://github.com/will-s-hart/rsv-seasonality/pull/407) · [Shared neural null grid](https://github.com/will-s-hart/rsv-seasonality/pull/413)

For the draw 5 guard sensitivity, make these edits in a disposable checkout of the producing revision. Run the same command with `SCENARIO=shared-teacher`, `REPLICATE=5`, `--teacher "$FOUR_UNIT_TEACHER"` and a separate output directory. The output records the guard and the selected maximum absolute weight.

```sh
sed -i 's/^const CLIMATE_GUARD = 10\.0$/const CLIMATE_GUARD = 12.0/' scripts/pilot_training_profile.jl
sed -i '/"iterations" => fit.iterations,/a\                        "maximum_absolute_weight" => maximum(abs, fit.weights),' scripts/pilot_recovery_null_refit.jl
sed -i '/"gradient_tolerance" => NULL_REFIT_GRADIENT,/s/$/ "climate_guard" => CLIMATE_GUARD,/' scripts/pilot_recovery_null_refit.jl
```

For the table, make `$PAIRS/<scenario>/<replicate>/{simple,shared,mixed}` point to the complete refit directories. If the simple and shared results are in one directory, give both links the same destination. Run this calculation from the repository root. The four win counts follow the order in `models`. The error columns give the shared and mixed medians and the count of lower mixed errors. The last two fields give the count and range of mixed score gains above the stronger simple comparator. Append `all` after `"$PAIRS"` to include every returned fit. To calculate the wider-guard sensitivity, point `$PAIRS/shared-teacher/5/mixed` to its separate refit directory and use the default convergence filter.

```sh
julia --startup-file=no --project=environments/pilot-profile - "$PAIRS" <<'JULIA'
include(joinpath(pwd(), "scripts", "pilot_training_profile.jl"))
using Statistics
models = ("no_climate", "linear", "shared_neural", "country_mixed_neural")
keep_all = length(ARGS) == 2 && ARGS[2] == "all"
pins = ("scenario_seed", "scenario_weeks_sha256", "weekly_sha256", "weather_sha256",
        "demography_sha256", "japan_law", "pcr_law", "screen", "lag_days", "training_bounds", "tuning_bounds")
for scenario in readdir(first(ARGS); join=true)
    metric = basename(scenario) == "shared-teacher" ? "weather_response_rmse" : "null_response_sd"
    draws = map(readdir(scenario; join=true)) do draw
        directories = unique(realpath(joinpath(draw, role)) for role in ("simple", "shared", "mixed"))
        records = [TOML.parsefile(joinpath(d, "run.toml")) for d in directories]
        @assert all(r -> r["synthetic"] && all(pin -> r[pin] == first(records)[pin], pins), records)
        rows = [r for d in directories for r in plain_csv(read(joinpath(d, "locations.csv"), String))
                if r["replicate"] == basename(draw)]
        keys = Set((r["location_id"], r["variant"]) for r in rows)
        @assert length(rows) == length(keys) && keys == Set((id, model) for id in IDS for model in models)
        @assert all(r -> r["tuning_weeks"] == "52" && r["training_weather_days"] == "1461", rows)
        failed = unique((r["variant"], parse(Float64, r["training_gradient_maximum"])) for r in rows
                        if !parse(Bool, r["training_converged"]) ||
                           parse(Float64, r["training_gradient_maximum"]) > 1e-4)
        if !isempty(failed)
            println((basename(scenario), basename(draw), "gradient flags", failed))
            keep_all || return nothing
        end
        return Dict((r["location_id"], r["variant"]) => r for r in rows)
    end
    eligible = filter(!isnothing, draws)
    for id in IDS
        scores = [parse(Float64, d[(id, model)]["tuning_log_score"]) for d in eligible, model in models]
        winners = [findall(==(maximum(row)), row) for row in eachrow(scores)]
        gain = scores[:, 4] .- scores[:, 3]
        over_simple = scores[:, 4] .- max.(scores[:, 1], scores[:, 2])
        errors = [parse(Float64, d[(id, model)][metric]) for d in eligible, model in models[3:4]]
        positive_gain = filter(>(0), over_simple)
        println((basename(scenario), id, length(eligible), [count(==([m]), winners) for m in 1:4],
                 median(gain), extrema(gain), median.(eachcol(errors)), count(errors[:, 2] .< errors[:, 1]),
                 length(positive_gain), isempty(positive_gain) ? nothing : extrema(positive_gain)))
    end
end
JULIA
```

The pairing also matched the run records’ scenario seeds, observation laws, training and tuning bounds, and regional weather and demography inputs. The producing refits matched the fixed replay and adjusted training objective within `1e-6` and checked population balance. Julia 1.12.6 reproduced the paired table, the analysis including flagged fits and the wider-guard sensitivity.
