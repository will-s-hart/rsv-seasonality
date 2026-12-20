# Japan’s 2017 tuning scores after 13-week omissions

Empirical. In Hokkaido, linear weather led after every 13-week omission with either saved harmonic fit. In Okinawa, eight late-year omissions reversed the full-year linear lead with both harmonic fits. One earlier omission, 7 August–5 November, reversed the ranking with the configured harmonics (−0.10 log units) and left a small linear lead with the warm start (+0.32). This sensitivity informs interpretation of the temporal comparison in the M4 proposal and the pending choice of saved fits. [M4 checklist](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

Each location has 52 complete Monday–Sunday weeks, from 2 January through 31 December 2017. For each of the 40 consecutive 13-week omissions, sum the paired linear-minus-harmonic weekly log scores over the 39 remaining weeks. Both comparisons use the same saved linear fit and each fit’s training-estimated NB2 shape. The selected alternate harmonic warm start improved the harmonic training log likelihood by 4.72 log units and met the `1e-4` gradient cutoff. [Configured scores](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [Warm-start fit and scores](https://github.com/will-s-hart/rsv-seasonality/blob/b9a7077d879a557a253e262f0f5d1fa973067d21/reports/2026-12-16_will_pilot_harmonic_warm_start.md) · [Optimizer review](https://github.com/will-s-hart/rsv-seasonality/pull/443)

| Location | Harmonic fit | Full 52-week gain | 39-week gain range | Omission yielding smallest gain | Harmonic wins / 40 |
| --- | --- | ---: | ---: | --- | ---: |
| Hokkaido | Configured | +132.53 | +18.66 to +143.03 | 8 May–6 August | 0 |
| Hokkaido | Warm start | +156.29 | +31.60 to +165.22 | 8 May–6 August | 0 |
| Okinawa | Configured | +5.94 | −6.99 to +10.78 | 2 October–31 December | 9 |
| Okinawa | Warm start | +6.43 | −6.68 to +11.22 | 2 October–31 December | 8 |

In Hokkaido, the smallest lead under either fit came from omitting the same block from May through early August. Omitting the last block still left gains of +116.11 and +140.53 log units, respectively. This complements the full-year common-dispersion comparison, where the harmonic fit choice changed Hokkaido’s winner at both anchors. The windows here use the saved scores at their fit-specific dispersions. [Common-dispersion comparison](https://github.com/will-s-hart/rsv-seasonality/pull/506)

In Okinawa, all eight omissions that start from 14 August through 2 October reversed the ranking under both fits. The latest omission reproduces the fixed-quarter result, and moving the omission back by one week at a time shows the reversal extends to windows ending as early as 12 November. The analogous US analysis found late-year reversals in both regions. [Okinawa fixed quarters](https://github.com/will-s-hart/rsv-seasonality/pull/446) · [US sliding windows](https://github.com/will-s-hart/rsv-seasonality/pull/499)

The omissions overlap within one tuning year. Their signs describe sensitivity to the weeks included. The 6.14-log-unit descriptive null benchmark applies to the 52-week comparison. The analysis stops at regrouping the saved 2017 scores. [Benchmark](https://github.com/will-s-hart/rsv-seasonality/pull/411)

## Reproduction

From the repository root, set `CONFIGURED_TEMPORAL` to the `temporal/` directory from `m4-configured-empirical-20261216-0100` and `WARM_TEMPORAL` to `m4-primary-harmonic-warm-start-20261216-1000`. Both contain `tuning/weeks.csv` and `tuning/run.toml`, and the warm-start artifact also contains `selected/run.toml`. Set `OUTPUT` to a fresh run directory, for example `results/japan_tuning_windows/20261220-0700`. The recipe uses Julia 1.12.7 with the pinned pilot-profile environment. It reads only those weekly score files and run records. [Configured score production](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [Warm-start score production](https://github.com/will-s-hart/rsv-seasonality/blob/b9a7077d879a557a253e262f0f5d1fa973067d21/reports/2026-12-16_will_pilot_harmonic_warm_start.md#reproduction)

```sh
recipe="$(mktemp)"
trap 'rm -f "$recipe"' EXIT
awk '/^```julia$/ {body=1; next} body && /^```$/ {exit} body {print}' \
    reports/2026-12-20_will_japan_tuning_windows.md > "$recipe"
"${RSV_JULIA:-julia}" --startup-file=no --project=environments/pilot-profile "$recipe" \
    "$CONFIGURED_TEMPORAL" "$WARM_TEMPORAL" "$OUTPUT"
```

<details>
<summary>Julia aggregation recipe</summary>

```julia
using Dates, Printf, SHA, TOML

configured, warm, output = ARGS
started = now(UTC)
score_paths = [joinpath(directory, "tuning", "weeks.csv") for directory in (configured, warm)]
record_paths = [joinpath(directory, "tuning", "run.toml") for directory in (configured, warm)]
digest(path) = open(io -> bytes2hex(sha256(io)), path)
score_digests = digest.(score_paths)
@assert score_digests == [
    "50ea51375dc83007ef924e4ac7bea468f00dd60fd70936125146f76cc026ee27",
    "12d5796213a58ca5fe8b05ae947efe82b71d30204005b5d30b33d42b068a6641",
]
configured_run, warm_run = TOML.parsefile.(record_paths)
@assert all(run -> !run["synthetic"] && string.(run["tuning_bounds"]) ==
    ["2017-01-01", "2017-12-31"], (configured_run, warm_run))
@assert configured_run["tuning_observations_sha256"] == warm_run["tuning_observations_sha256"]

configured_harmonic, linear = configured_run["fits"]
warm_harmonic = warm_run["fits"][5]
for (i, fit) in enumerate((configured_harmonic, linear))
    @assert fit["parameters_sha256"] == warm_run["fits"][i]["parameters_sha256"]
end
warm_record_path = joinpath(warm, "selected", "run.toml")
warm_record = TOML.parsefile(warm_record_path)
@assert digest(warm_record_path) == warm_harmonic["run_sha256"]
@assert warm_record["warm_start"]["phase"] == "selected"
@assert all(field -> all(fit -> fit[field] == warm_record[field], (configured_harmonic, linear)),
    ("japan_law", "pcr_law", "lag_days", "locations", "screen"))
for fit in (configured_harmonic, linear, warm_harmonic)
    @assert fit["selected_fit"]["converged"] && fit["selected_fit"]["gradient_maximum"] <= 1e-4
end

function scores(path, location, fit)
    result = Dict{Tuple{Date,Date},Float64}()
    open(path) do io
        @assert readline(io) == "fit,location_id,week_start,week_end,log_score"
        for line in eachline(io)
            index, id, first_day, last_day, log_score = split(line, ',')
            index == fit && id == location || continue
            key = (Date(first_day), Date(last_day))
            @assert !haskey(result, key)
            result[key] = parse(Float64, log_score)
            @assert isfinite(result[key])
        end
    end
    return result
end

weeks = [(start, start + Day(6)) for start in Date(2017, 1, 2):Week(1):Date(2017, 12, 25)]
locations = ["JP-01", "JP-47"]
block_width = 13
starts = 1:(length(weeks) - block_width + 1)
@assert length(weeks) == 52 && length(starts) == 40

mkpath(dirname(output))
mkdir(output)
omissions_path = joinpath(output, "omissions.csv")
open(omissions_path, "w") do io
    println(io, "location,omitted_start,omitted_end,configured_retained_gain,warm_retained_gain")
    for location in locations
        harmonic = scores(score_paths[1], location, "1")
        linear_scores = scores(score_paths[1], location, "2")
        alternate = scores(score_paths[2], location, "5")
        @assert harmonic == scores(score_paths[2], location, "1")
        @assert linear_scores == scores(score_paths[2], location, "2")
        @assert all(s -> Set(keys(s)) == Set(weeks), (harmonic, linear_scores, alternate))

        gains = map((harmonic, alternate)) do baseline
            [linear_scores[week] - baseline[week] for week in weeks]
        end
        totals = sum.(gains)
        retained = map(gains) do differences
            [sum(@view(differences[1:i-1])) + sum(@view(differences[i+block_width:end])) for i in starts]
        end
        for i in starts
            println(io, join((location, weeks[i][1], weeks[i+block_width-1][2],
                retained[1][i], retained[2][i]), ','))
        end
        for (name, full, remaining) in zip(("configured", "warm"), totals, retained)
            low, high = argmin(remaining), argmax(remaining)
            @printf("%s %s full=%+.5f range=[%+.5f, %+.5f] min_start=%s max_start=%s harmonic_wins=%d ties=%d\n",
                location, name, full, remaining[low], remaining[high], weeks[low][1], weeks[high][1],
                count(<(0), remaining), count(iszero, remaining))
            println("Harmonic-win omission starts ", join(first.(weeks[findall(<(0), remaining)]), ", "))
            @printf("Final omission retained gain %+.5f\n", last(remaining))
        end
        maximum_shift, shift_index = findmax(abs.(retained[2] .- retained[1]))
        @printf("Maximum absolute paired gain shift %.5f from omission starting %s\n",
            maximum_shift, weeks[shift_index][1])
        for i in findall(sign.(retained[1]) .!= sign.(retained[2]))
            @printf("Ranking differs for %s–%s, configured %+.5f, warm %+.5f\n",
                weeks[i][1], weeks[i+block_width-1][2], retained[1][i], retained[2][i])
        end
    end
end

open(joinpath(output, "run.toml"), "w") do io
    TOML.print(io, Dict(
        "commit" => readchomp(`git rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git status --porcelain --untracked-files=no`)),
        "julia" => string(VERSION),
        "environment_sha256" => digest("environments/pilot-profile/Manifest.toml"),
        "started_at_utc" => started, "finished_at_utc" => now(UTC), "synthetic" => false,
        "locations" => locations, "week_count" => length(weeks), "omitted_weeks" => block_width,
        "omission_count" => length(starts), "dispersion" => "fit-specific NB2 shape",
        "configured_fit_indices" => [1, 2], "warm_harmonic_fit_index" => 5,
        "scoring_weeks_sha256" => score_digests, "scoring_records_sha256" => digest.(record_paths),
        "configured_scoring" => configured_run, "warm_scoring" => warm_run,
        "warm_selected_record" => warm_record, "omissions_sha256" => digest(omissions_path),
    ); sorted=true)
end
```

</details>

The recipe checks the alternate fit’s recorded digest and convergence, identical linear and configured harmonic weekly scores in both files, and the same 52 native weeks for all three fits. The output `omissions.csv` contains the two retained gains for each location and omission. Its SHA-256 is `b3b8a0e40f0806ae7d79b11b86ebd8f7bb87497091b50f3186527c6047eccbab`. The empirical `run.toml` records input digests, upstream settings and fit diagnostics.
