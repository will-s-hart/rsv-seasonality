# Late 2017 weeks drive the US linear-weather tuning lead

Empirical. Linear weather beat harmonics on the full 52 weeks in HHS Regions 1 and 5 at each fit’s own PCR concentration and at both common concentrations. Every comparison reversed after at least one late-year block was omitted. At each fit’s own concentration, dropping 1 October–30 December changed the gains from +48.76 to −5.70 in Region 1 and from +21.91 to −14.80 in Region 5. This sensitivity informs interpretation of the paired temporal score in the first M4 freeze checklist item. [M4 tracking issue](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Approved freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

The two saved temporal fits were trained jointly on 2013–2016. Their daily trajectories, predicted positivity and weekly PCR test counts stay fixed. The common-concentration runs apply either the harmonic fit’s 175.474 or the linear fit’s 84.044 to both models, using the full-training anchors from #451. The gain is the sum of paired linear-minus-harmonic beta-binomial log masses across the same weeks. Each region has 52 complete Sunday–Saturday weeks from 1 January through 30 December 2017. We omit each of the 40 consecutive 13-week blocks, from 1 January–1 April to 1 October–30 December, and score the 39 remaining weeks. [Configured temporal fits](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [Common concentrations](2026-12-17_will_temporal_common_dispersion.md)

| Region | PCR concentration rule | Full gain | Retained gain range | Omission yielding smallest gain | Harmonic wins / 40 | Retained gains above 6.14 / 40 |
| --- | --- | ---: | ---: | --- | ---: | ---: |
| 1 | Each fit’s own | +48.76 | −5.70 to +58.30 | 1 Oct–30 Dec | 1 | 38 |
| 1 | Common harmonic | +13.83 | −10.05 to +25.25 | 17 Sep–16 Dec | 10 | 27 |
| 1 | Common linear | +15.14 | −1.90 to +22.13 | 3 Sep–2 Dec | 9 | 26 |
| 5 | Each fit’s own | +21.91 | −14.80 to +36.82 | 1 Oct–30 Dec | 4 | 34 |
| 5 | Common harmonic | +16.45 | −14.01 to +33.33 | 1 Oct–30 Dec | 6 | 32 |
| 5 | Common linear | +14.39 | −3.02 to +24.92 | 1 Oct–30 Dec | 5 | 29 |

In Region 1, both common concentrations reversed the ranking for every omission starting from 30 July through 24 September. A block starting 1 October also reversed the ranking at the common harmonic concentration. At the common linear concentration, that final omission left a +1.27 linear gain. In Region 5, all three comparisons reversed for every omission starting from 10 September through 1 October. The common harmonic and common linear comparisons also reversed on omissions starting as early as 27 August and 3 September, respectively. All six comparisons retained their largest gain after omitting a block that started in January.

All full-year gains exceeded 6.14 log units, the descriptive synthetic benchmark for 52 weeks. The last column shows how often the shorter scores still exceeded that number. The 39-week scores and the counts over overlapping omissions describe sensitivity within one tuning year. This analysis stops at the fixed 2017 forecasts. [Benchmark and score interpretation](https://github.com/will-s-hart/rsv-seasonality/pull/411)

## Reproduction

Run from the repository root at `0763311` using Julia 1.12.7 and the pinned pilot-profile environment. Supply the pinned daily `DEMOGRAPHY` directory and `WEATHER` CSV, the exact separate `TRAINING` and `TUNING` exports from #432, and `SAVED_TEMPORAL` containing its `harmonic/`, `linear/` and `tuning/` records. Set `OUTPUT` to a new directory with an existing parent. The command uses the saved own-concentration weekly scores after checking them against the replayed forecasts and writes the 240 omissions and their run record. [Input and fit reproduction](https://github.com/will-s-hart/rsv-seasonality/pull/432)

<details>
<summary>Julia command</summary>

```sh
OPENBLAS_NUM_THREADS=1 julia --startup-file=no --threads=1 --project=environments/pilot-profile - \
    "$DEMOGRAPHY" "$TRAINING" "$TUNING" "$WEATHER" "$SAVED_TEMPORAL" "$OUTPUT" <<'JULIA'
include(joinpath(pwd(), "scripts", "pilot_tuning_score.jl"))
using Printf
BLAS.set_num_threads(1)

demography, training, tuning, weather, saved, output = ARGS
started = now(UTC)
input = RetainedObservationFiles(demography, training, tuning)
models = ("harmonic", "linear")
fitdirs = map(model -> joinpath(saved, model), models)
fits = map(models, fitdirs) do model, directory
    config = read_training_fit_configuration(joinpath(ROOT, "configs", "frozen", "$model-temporal.toml"))
    load_pilot_tuning_fit(input, weather, directory; expected_config=config)
end
@assert all(fit -> fit.fit_record["selected_fit"]["gradient_maximum"] <= 1e-4, fits)
own_path = joinpath(saved, "tuning", "weeks.csv")
own = plain_csv(read(own_path, String))
concentrations = map(fit -> fit.parameters["pcr_concentration"], fits)
weeks = [(start, start + Day(6)) for start in Date(2017, 1, 1):Day(7):Date(2017, 12, 24)]
block_width = 13
benchmark = 6.14
regions = ("hhs1", "hhs5")

mkdir(output)
omissions_path = joinpath(output, "omissions.csv")
full_scores = Dict{String,Any}()
open(omissions_path, "w") do io
    csv(io, "location", "rule", "omitted_start", "omitted_end", "omitted_gain", "retained_gain")
    for region in regions
        harmonic, linear = map(eachindex(fits)) do index
            fit = fits[index]
            row = only(filter(candidate -> candidate.id == region, fit.panel))
            indices = findall(week -> week["strict_period"] == "tune", row.rows)
            @assert [(Date(row.rows[i]["week_start"]), Date(row.rows[i]["week_end"])) for i in indices] == weeks
            prediction = fixed_fit_predictions(row, fit.parameters, fit.fit_record)
            published = filter(line -> line["fit"] == string(index) && line["location_id"] == region, own)
            @assert [(Date(line["week_start"]), Date(line["week_end"])) for line in published] == weeks
            saved_masses = [parse(Float64, line["log_score"]) for line in published]
            rescored = map(concentrations) do concentration
                exact_training_mass.(row.observations[indices], prediction.means[indices],
                                     Ref((; concentration)))
            end
            @assert maximum(abs, rescored[index] .- saved_masses) <= 1e-9
            @assert all(isfinite, Iterators.flatten(rescored))
            return Base.setindex(rescored, saved_masses, index)
        end
        full_scores[region] = Dict{String,Float64}()
        for (rule, gains) in (("own", linear[2] .- harmonic[1]),
                              ("common_harmonic", linear[1] .- harmonic[1]),
                              ("common_linear", linear[2] .- harmonic[2]))
            total = sum(gains)
            full_scores[region][rule] = total
            starts = 1:(length(weeks) - block_width + 1)
            omitted = [sum(@view gains[i:i+block_width-1]) for i in starts]
            retained = total .- omitted
            for i in starts
                csv(io, region, rule, weeks[i][1], weeks[i+block_width-1][2], omitted[i], retained[i])
            end
            min_i, max_i = argmin(retained), argmax(retained)
            @printf("%s %s full=%+.5f min=%+.5f (%s–%s) max=%+.5f (%s–%s) positive=%d above_6.14=%d\n",
                    region, rule, total, retained[min_i], weeks[min_i][1], weeks[min_i+block_width-1][2],
                    retained[max_i], weeks[max_i][1], weeks[max_i+block_width-1][2],
                    count(>(0), retained), count(>(benchmark), retained))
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
        "regions" => collect(regions), "tuning_bounds" => ["2017-01-01", "2017-12-31"],
        "weeks_per_region" => length(weeks), "omitted_weeks" => block_width,
        "omission_count_per_region_and_rule" => length(weeks) - block_width + 1,
        "descriptive_full_year_benchmark" => benchmark, "full_scores" => full_scores,
        "common_anchors" => Dict(zip(models, concentrations)), "observation_digests" => first(fits).observation_digests,
        "source_weeks_sha256" => digest(own_path), "omissions_sha256" => digest(omissions_path),
        "source_scoring" => TOML.parsefile(joinpath(saved, "tuning", "run.toml")),
        "fits" => [Dict("run_sha256" => digest(joinpath(dir, "run.toml")),
                        "parameters_sha256" => digest(joinpath(dir, "parameters.toml")),
                        "training" => fit.fit_record) for (dir, fit) in zip(fitdirs, fits)],
    ); sorted=true)
end
JULIA
```

</details>

Both saved fits passed the `1e-4` gradient cutoff. The replay checks the same 52 native keys and agrees with all 208 saved US own-concentration log masses within `1e-9`. The six full-year gains agree with #451 within `1e-9`. The SHA-256 of `omissions.csv` is `c814e02b3c154a64d9aa2752c87ca07032caec0d615e8db211f80ea7961733f7`. The only outcomes used were the separate 2013–2016 and 2017 exports.
