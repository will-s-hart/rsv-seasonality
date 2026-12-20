# Same-country transfer rankings across 2017 score windows

The empirical blind-to-calibrated reversal in [#448](https://github.com/will-s-hart/rsv-seasonality/pull/448) survived 22 of 40 overlapping 13-week omissions in Okinawa and 39 of 40 in HHS Region 1. Okinawa kept a calibrated linear-weather lead in every window. HHS Region 1 lost its calibrated linear lead when the last 13 weeks were omitted, and both of its models scored lower after calibration in every window.

This advances the first [M4 freeze item](https://github.com/will-s-hart/rsv-seasonality/issues/108) by showing how the two rankings depend on which 2017 tuning weeks are scored. Move the 13-week omission one native week at a time and score the other 39 weeks in both modes. Japan weeks run Monday–Sunday and US weeks run Sunday–Saturday. Each model uses its saved [#437](https://github.com/will-s-hart/rsv-seasonality/pull/437) fit, donor dynamics, opening state, fitted dispersion, measured weather, and reporting multiplier from the full 2013–2016 target calibration. The omissions affect only the score sums.

| Target | Full blind gap | Full calibrated gap | Blind gap after omission | Calibrated gap after omission | Harmonics blind to linear calibrated |
| --- | ---: | ---: | ---: | ---: | ---: |
| Okinawa | −109.59 | +141.26 | −579.24 to +413.69 | +24.49 to +192.68 | 22/40 |
| HHS Region 1 | −18.72 | +15.26 | −19.67 to −3.34 | −0.43 to +19.81 | 39/40 |

Gaps are the linear-weather log score minus the harmonic log score. In Okinawa, omitting any 13-week window starting from 1 May to 28 August put linear weather ahead in both modes. Calibration improved both models in every omission. In HHS Region 1, the sole exception was 1 October–30 December, leaving gaps of −19.67 blind and −0.43 calibrated. Across all HHS Region 1 omissions, calibration reduced the harmonic log score by 27.06–73.89 and the linear score by 7.82–49.20. The reversal there reflects the larger loss for harmonics on the windows where linear took the lead.

The 40 windows overlap and describe one tuning year. The sensitivity uses the original fit-specific dispersions, whose effects were examined separately in [#456](https://github.com/will-s-hart/rsv-seasonality/pull/456). Only the isolated 2013–2016 and 2017 outcome exports were used.

## Reproduce the scores

Run from the repository root with Julia 1.12.7. Set `DEMOGRAPHY`, `TRAINING`, `TUNING`, `WEATHER`, and `FITS` to the staged inputs in the [full-year replay](2026-12-17_will_same_country_calibration_tuning.md#reproduce-the-comparison). `WEATHER` is the indexed regional CSV checked by the existing `Geo.read_weather` loader. Set `REFERENCE` to the indexed `run.toml` from the [earlier four-block comparison](https://github.com/will-s-hart/rsv-seasonality/blob/2affc50fb35497f0cd4a56da56ef96b410a8bce9/reports/2026-12-18_will_transfer_tuning_blocks.md), which records the exact fit pins and multipliers. Set `OUTPUT` to a fresh scratch directory. The command writes `windows.csv` with all 80 omissions, `scores.csv` with the two full-year comparisons, and a `run.toml` with the model, fit and input records. The full-year scores match the saved run within `1e-8` log units, as do the blind and calibrated gaps for the eight omissions shared with the earlier comparison. `windows.csv` had SHA-256 `0b9d6e94f688e173f6841b2c012cfffbb0c42d35ee2155cee399f0e8a908b234`.

<details>
<summary>Julia command</summary>

```sh
OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02 julia --startup-file=no --threads=1 \
    --project=environments/pilot-profile - \
    "$DEMOGRAPHY" "$TRAINING" "$TUNING" "$WEATHER" "$FITS" "$OUTPUT" "$REFERENCE" <<'JULIA'
using Dates, SHA, TOML

reference_bytes = read(pop!(ARGS))
reference_pin = bytes2hex(sha256(reference_bytes))
@assert reference_pin == "c236a5ca43b3481b47ad3f162b600a86d489cb17a3ee7edc39d98a823fc58e0e"
reference_run = TOML.parse(String(reference_bytes))
const reference_folds = Dict(fold["target"] => fold for fold in reference_run["folds"])
const weekly_scores = Dict{Tuple{String,String},Vector{NTuple{2,Float64}}}()
reference_role(target, role) =
    only(row for row in reference_folds[target]["roles"] if row["scores"]["role"] == role)

function capture_scores!(rows, target, role, observations, models, adjusted, tuning,
                         table, fit_pins)
    previous = reference_role(target, role)
    @assert fit_pins == previous["fit"]
    @assert table.dispersion == previous["scores"]["dispersion"] && !table.at_bound
    first_day = Date(2017, 1, target == "JP-47" ? 2 : 1)
    starts = first_day .+ Day.(7 .* (0:51))
    @assert [Date(rows[i]["week_start"]) for i in tuning] == starts
    @assert [Date(rows[i]["week_end"]) for i in tuning] == starts .+ Day(6)
    weekly = [(observation_loglikelihood(observations[i], models[i]),
               observation_loglikelihood(observations[i], adjusted[i])) for i in tuning]
    @assert all(pair -> all(isfinite, pair), weekly)
    for (column, mode) in enumerate(("blind", "calibrated"))
        @assert isapprox(sum(pair -> pair[column], weekly), previous["scores"][mode];
                         atol=1e-8, rtol=0)
    end
    weekly_scores[(target, role)] = weekly
end

source = "reports/2026-12-17_will_same_country_calibration_tuning.md"
recipe = split(split(read(source, String), "<<'JULIA'\n"; limit=2)[2], "\nJULIA\n"; limit=2)[1]
folds_line = "folds = ((\"JP-01\", \"hokkaido\"), (\"JP-47\", \"okinawa\"), (\"hhs1\", \"hhs1\"), (\"hhs5\", \"hhs5\"))"
scale_line = "    fit = Cal.fit_multiplier(observations[training], models[training]; log_bounds=bounds, score_atol=tolerance)"
return_line = "    return (; table, fit_pins, calibration_fit=fit)"
weather_line = "weather = Geo.read_weather(weather_csv)"
for line in (folds_line, scale_line, return_line, weather_line)
    @assert count(line, recipe) == 1
end
recipe = replace(recipe,
    folds_line => "folds = ((\"JP-47\", \"okinawa\"), (\"hhs1\", \"hhs1\"))",
    scale_line => "    fit = (; (Symbol(k) => v for (k, v) in reference_role(target, role)[\"calibration_fit\"])...)",
    return_line => "    capture_scores!(rows, target, role, observations, models, adjusted, tuning, table, fit_pins)\n$return_line",
    weather_line => """
        @assert all(obs.digests[key] == reference_run[key] for key in keys(obs.digests))
        @assert Geo.REGIONAL_SHA == reference_run["weather_sha256"]
        $weather_line
        """)
include_string(Main, recipe, "same_country_tuning_windows")

windows_path = joinpath(output, "windows.csv")
open(windows_path, "w") do io
    csv(io, "target", "omitted_week_start", "omitted_week_end", "retained_weeks",
        "blind_gap", "calibrated_gap", "harmonic_change", "linear_change")
    for (target, _) in folds
        harmonic = weekly_scores[(target, "baseline")]
        linear = weekly_scores[(target, "comparison")]
        first_day = Date(2017, 1, target == "JP-47" ? 2 : 1)
        for left in 1:(length(harmonic) - 13 + 1)
            retained = vcat(1:(left-1), (left+13):length(harmonic))
            harmonic_blind, harmonic_calibrated = (sum(pair -> pair[i], harmonic[retained]) for i in 1:2)
            linear_blind, linear_calibrated = (sum(pair -> pair[i], linear[retained]) for i in 1:2)
            start = first_day + Day(7 * (left-1))
            csv(io, target, start, start+Day(90), length(retained),
                linear_blind-harmonic_blind, linear_calibrated-harmonic_calibrated,
                harmonic_calibrated-harmonic_blind, linear_calibrated-linear_blind)
        end
    end
end
run["omitted_weeks"] = 13
run["calibration_reference_sha256"] = reference_pin
run["source_recipe_sha256"] = digest(source)
run["windows_sha256"] = digest(windows_path)
run["finished_at_utc"] = now(UTC)
open(io -> TOML.print(io, run; sorted=true), joinpath(output, "run.toml"), "w")
JULIA
```

</details>

Run: 2026-12-20 10:00
