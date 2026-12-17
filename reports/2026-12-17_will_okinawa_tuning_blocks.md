# Okinawa’s 2017 score advantage came from the final 13 weeks

Empirical. Linear weather gained 5.94 log units over the configured harmonic fit and 6.43 over the alternate harmonic warm start across all 52 complete 2017 weeks. Harmonics scored higher in each of the first three 13-week blocks under both comparisons. From 2 October through 31 December, linear weather gained 12.93 and 13.12 log units, respectively. Removing that block reversed the ranking in both comparisons. [Configured fits and scores](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [Alternate harmonic candidate](https://github.com/will-s-hart/rsv-seasonality/blob/b9a7077d879a557a253e262f0f5d1fa973067d21/reports/2026-12-16_will_pilot_harmonic_warm_start.md)

Each block contains 13 consecutive complete Monday–Sunday weeks ordered by native week start. Gains are the sum of the paired weekly log score of linear weather minus that of harmonics. The 39-week columns sum the other three blocks using the same fitted parameters.

| Okinawa block | Configured harmonic comparison | Alternate harmonic comparison | Configured comparison, block omitted | Alternate comparison, block omitted |
| --- | ---: | ---: | ---: | ---: |
| 2 Jan–2 Apr | −1.25 | −1.25 | +7.19 | +7.69 |
| 3 Apr–2 Jul | −1.66 | −1.39 | +7.60 | +7.82 |
| 3 Jul–1 Oct | −4.08 | −4.04 | +10.02 | +10.48 |
| 2 Oct–31 Dec | +12.93 | +13.12 | −6.99 | −6.68 |

Linear weather led in eight of the final block’s thirteen weeks under each comparison.

The 6.14 null benchmark applies to the full 52-week score. These block omissions describe when the tuning gain accumulated. Both harmonic candidates give the same block-level conclusion despite falling on opposite sides of the full-year benchmark. This sensitivity informs selection of the saved fit pins for M4 and stops at the fixed 2017 scores. Both owners select the production fits. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Optimizer review](https://github.com/will-s-hart/rsv-seasonality/pull/443)

## Reproduction

Use Julia 1.12.6 from the repository root. Set `CONFIGURED_TUNING` to the configured temporal tuning output and `WARM_TUNING` to the alternate harmonic candidate’s five-fit tuning output. Each contains `weeks.csv` and `run.toml`. The two weekly score files have SHA-256 digests `50ea51375dc83007ef924e4ac7bea468f00dd60fd70936125146f76cc026ee27` and `12d5796213a58ca5fe8b05ae947efe82b71d30204005b5d30b33d42b068a6641`, respectively. Set `OUTPUT` to a fresh directory under `results/pilot_tuning_blocks/` and create its parent first. [Configured temporal scores](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [Alternate harmonic scores](https://github.com/will-s-hart/rsv-seasonality/blob/b9a7077d879a557a253e262f0f5d1fa973067d21/reports/2026-12-16_will_pilot_harmonic_warm_start.md#reproduction)

```sh
julia --startup-file=no --project=environments/pilot-profile \
  - "$CONFIGURED_TUNING" "$WARM_TUNING" "$OUTPUT" <<'JULIA'
using Dates, Printf, SHA, TOML

configured, warm, output = ARGS
started = now(UTC)
function weekly_scores(directory, fit)
    scores = Dict{Tuple{Date,Date},Float64}()
    for line in Iterators.drop(eachline(joinpath(directory, "weeks.csv")), 1)
        index, location, first_day, last_day, score = split(line, ',')
        index == fit && location == "JP-47" || continue
        key = (Date(first_day), Date(last_day))
        @assert !haskey(scores, key)
        scores[key] = parse(Float64, score)
    end
    return scores
end

harmonic = weekly_scores(configured, "1")
linear = weekly_scores(configured, "2")
@assert harmonic == weekly_scores(warm, "1")
@assert linear == weekly_scores(warm, "2")
alternate = weekly_scores(warm, "5")
starts = Date(2017, 1, 2):Day(7):Date(2017, 12, 25)
weeks = [(start, start + Day(6)) for start in starts]
@assert all(scores -> Set(keys(scores)) == Set(weeks), (harmonic, linear, alternate))
gains = ([linear[week] - baseline[week] for week in weeks] for baseline in (harmonic, alternate))
configured_gains, warm_gains = gains
@assert all(isfinite, configured_gains) && all(isfinite, warm_gains)
totals = sum.((configured_gains, warm_gains))
@printf("Full 52 weeks: %+.5f %+.5f\n", totals...)
for first in 1:13:52
    block = first:first+12
    sums = (sum(configured_gains[block]), sum(warm_gains[block]))
    remaining = totals .- sums
    wins = (count(>(0), configured_gains[block]), count(>(0), warm_gains[block]))
    @printf("%s %s  %+.5f %+.5f  %+.5f %+.5f  %d %d\n", weeks[first][1],
            weeks[last(block)][2], sums..., remaining..., wins...)
end
digest(path) = open(io -> bytes2hex(sha256(io)), path)
mkdir(output)
open(joinpath(output, "run.toml"), "w") do io
    TOML.print(io, Dict(
        "commit" => readchomp(`git rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git status --porcelain --untracked-files=no`)),
        "julia" => string(VERSION),
        "environment_sha256" => digest("environments/pilot-profile/Manifest.toml"),
        "started_at_utc" => started, "finished_at_utc" => now(UTC), "synthetic" => false,
        "location" => "JP-47", "weeks_per_block" => 13, "week_count" => length(weeks),
        "tuning_bounds" => ["2017-01-01", "2017-12-31"],
        "configured_weekly_sha256" => digest(joinpath(configured, "weeks.csv")),
        "warm_weekly_sha256" => digest(joinpath(warm, "weeks.csv")),
        "configured_scoring" => TOML.parsefile(joinpath(configured, "run.toml")),
        "warm_scoring" => TOML.parsefile(joinpath(warm, "run.toml")),
    ); sorted=true)
end
JULIA
```

The aggregation checks the identical configured harmonic and linear inputs across both score runs and the same 52 native keys for all three fits. Its new run record embeds the upstream settings, input digests and convergence diagnostics. The only observations used to produce these scores were the isolated 2013–2016 training and 2017 tuning exports.
