# The 2017 temporal rankings under common observation dispersion

Empirical. Linear weather’s 2017 log-score lead of +132.53 in Hokkaido became a harmonic lead with either shared NB2 shape. Okinawa’s +5.94 linear gain reversed at the harmonic fit’s shape and stayed positive at the linear fit’s shape. Linear weather retained a positive gain in both US regions under both tested beta-binomial concentrations. [Configured temporal comparison](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108)

Each fit kept its original weekly forecast means in Japan and PCR positivity probabilities in the US. The comparison crosses those forecasts with both training-estimated dispersion values for their observation stream. Each fit scores the same 52 baseline-screened complete weeks per location using the native Japan or US week. The gain is the difference in total log scores, linear minus harmonic. A positive value favors linear weather.

| Location | Dispersion shared by both fits | Harmonic score | Linear score | Gain | Gain change from own dispersion |
| --- | --- | ---: | ---: | ---: | ---: |
| Hokkaido | Each fit’s own | −528.86 | −396.33 | +132.53 | — |
| Hokkaido | Harmonic shape, 8.698 | −528.86 | −536.99 | −8.13 | −140.66 |
| Hokkaido | Linear shape, 3.719 | −393.06 | −396.33 | −3.27 | −135.80 |
| Okinawa | Each fit’s own | −222.46 | −216.52 | +5.94 | — |
| Okinawa | Harmonic shape, 8.698 | −222.46 | −224.24 | −1.78 | −7.72 |
| Okinawa | Linear shape, 3.719 | −218.20 | −216.52 | +1.68 | −4.26 |
| HHS Region 1 | Each fit’s own | −264.11 | −215.35 | +48.76 | — |
| HHS Region 1 | Harmonic concentration, 175.474 | −264.11 | −250.28 | +13.83 | −34.93 |
| HHS Region 1 | Linear concentration, 84.044 | −230.49 | −215.35 | +15.14 | −33.62 |
| HHS Region 5 | Each fit’s own | −291.19 | −269.28 | +21.91 | — |
| HHS Region 5 | Harmonic concentration, 175.474 | −291.19 | −274.74 | +16.45 | −5.45 |
| HHS Region 5 | Linear concentration, 84.044 | −283.67 | −269.28 | +14.39 | −7.51 |

The model-specific score comparison measures the full predictive distribution, including its fitted variance. The crossed comparison isolates what changes when both models are scored at the same dispersion while the trained means stay fixed. Those means include the jointly fitted reporting and renewal parameters. A refit under a common dispersion constraint would answer a different question. This M4 sensitivity stops at fixed 2017 forecasts. The proposed production score uses each fit’s training-estimated dispersion. [Approved freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411) · [Frozen recipes](../configs/frozen/README.md)

## Reproduction

Run at `6e95e31` with Julia 1.12.6. Set `DEMOGRAPHY` and `WEATHER` to the pinned daily inputs and `TRAINING` and `TUNING` to the exact separate baseline-screened all-location exports from #432. Set `SAVED_TEMPORAL` to its saved `temporal/` directory containing `harmonic/`, `linear/` and `tuning/weeks.csv`. Set `OUTPUT` to a new directory with an existing parent. [Input and fit commands](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [Frozen configuration index](../configs/frozen/README.md)

<details>
<summary>Julia command</summary>

```sh
OPENBLAS_NUM_THREADS=1 julia --startup-file=no --threads=1 --project=environments/pilot-profile - \
    "$DEMOGRAPHY" "$TRAINING" "$TUNING" "$WEATHER" "$SAVED_TEMPORAL" "$OUTPUT" <<'JULIA'
include(joinpath(pwd(), "scripts", "pilot_tuning_score.jl"))
BLAS.set_num_threads(1)

demography, training, tuning, weather, saved, output = ARGS
@assert !ispath(output)
started = now(UTC)
input = RetainedObservationFiles(demography, training, tuning)
names = ("harmonic", "linear")
regions = ("JP-01", "JP-47", "hhs1", "hhs5")
fitdirs = map(name -> joinpath(saved, name), names)
configs = map(name -> joinpath(ROOT, "configs", "frozen", "$name-temporal.toml"), names)
fits = map(fitdirs, configs) do dir, path
    expected_config = read_training_fit_configuration(path)
    load_pilot_tuning_fit(input, weather, dir; expected_config)
end
own_scores_path = joinpath(saved, "tuning", "weeks.csv")
own_scores = plain_csv(read(own_scores_path, String))
results = map(regions) do region
    japan = Geo.is_japan(region)
    dispersion_key = japan ? "japan_nb2_shape" : "pcr_concentration"
    dispersions = map(fit -> fit.parameters[dispersion_key], fits)
    starts = japan ? (Date(2017, 1, 2):Day(7):Date(2017, 12, 25)) :
                     (Date(2017, 1, 1):Day(7):Date(2017, 12, 24))
    scores = map(eachindex(fits)) do index
        fit = fits[index]
        row = only(filter(candidate -> candidate.id == region, fit.panel))
        prediction = fixed_fit_predictions(row, fit.parameters, fit.fit_record)
        @assert population_balance_error(prediction.trajectory, row.demo) < 1e-10
        week_indices = findall(week -> week["strict_period"] == "tune", row.rows)
        keys = [(Date(week["week_start"]), Date(week["week_end"])) for week in row.rows[week_indices]]
        @assert keys == [(start, start + Day(6)) for start in starts]
        observations = row.observations[week_indices]
        means = prediction.means[week_indices]
        masses = map(dispersions) do dispersion
            settings = (; shape=dispersion, concentration=dispersion)
            exact_training_mass.(observations, means, Ref(settings))
        end
        published = filter(r -> r["fit"] == string(index) && r["location_id"] == region, own_scores)
        @assert [(Date(r["week_start"]), Date(r["week_end"])) for r in published] == keys
        @assert all(isfinite, Iterators.flatten(masses))
        baseline_error = maximum(abs, masses[index] .- [parse(Float64, r["log_score"]) for r in published])
        @assert baseline_error <= 1e-9
        (; totals=sum.(masses), baseline_error)
    end
    harmonic, linear = map(r -> r.totals, scores)
    own_gain = linear[2] - harmonic[1]
    common = linear .- harmonic
    (; region, weeks=length(starts), dispersion_key, harmonic_dispersion=dispersions[1],
       linear_dispersion=dispersions[2], harmonic_at_harmonic=harmonic[1], linear_at_harmonic=linear[1],
       harmonic_at_linear=harmonic[2], linear_at_linear=linear[2], own_gain,
       common_harmonic_gain=common[1], common_linear_gain=common[2],
       common_harmonic_delta=common[1]-own_gain, common_linear_delta=common[2]-own_gain,
       max_baseline_weekly_error=maximum(r -> r.baseline_error, scores))
end

mkdir(output)
score_path = joinpath(output, "scores.csv")
open(score_path, "w") do io
    csv(io, keys(first(results))...)
    for result in results
        csv(io, values(result)...)
    end
end
fit_records = map(eachindex(fits)) do i
    record = fits[i].fit_record
    parameters = fits[i].parameters
    Dict("model" => names[i], "pcr_concentration" => parameters["pcr_concentration"],
         "japan_nb2_shape" => parameters["japan_nb2_shape"],
         "run_sha256" => digest(joinpath(fitdirs[i], "run.toml")),
         "parameters_sha256" => digest(joinpath(fitdirs[i], "parameters.toml")),
         "configuration_sha256" => digest(configs[i]),
         "training_record" => record)
end
run = Dict("commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
           "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
           "environment_sha256" => digest(joinpath(ROOT, "environments", "pilot-profile", "Manifest.toml")),
           "julia" => string(VERSION), "blas_threads" => BLAS.get_num_threads(), "synthetic" => false,
           "started_at_utc" => started, "finished_at_utc" => now(UTC),
           "fit_observation_digests" => first(fits).observation_digests,
           "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
           "weekly_reference_sha256" => digest(own_scores_path),
           "fits" => collect(fit_records), "score_sha256" => digest(score_path))
open(io -> TOML.print(io, run; sorted=true), joinpath(output, "run.toml"), "w")
JULIA
```

</details>

The comparison reproduced all 416 saved fit-week log masses exactly when each fit used its own dispersion. Both training fits met the `1e-4` gradient criterion. The command writes `scores.csv` and a run record with the score, input and fit digests, fit settings and diagnostics. The score CSV SHA-256 is `9891d8c960521fab63117f530bbf33597de3b905b2fe1d81449fb54e36ce50e2`. Only the isolated 2013–2016 training and 2017 tuning exports were used.
