# 2017 temporal scores after refitting to average seasonal weather

Empirical. A zero-lag linear model trained and scored on a repeated seasonal weather profile led the saved harmonics at all four locations on the same 52 complete 2017 weeks per location. Its gains were +122.09 log units in Hokkaido, +10.81 in Okinawa, +30.27 in HHS Region 1 and +5.71 in Region 5. The saved actual-weather linear fit scored higher than the refitted profile in both US regions and Hokkaido. The refitted profile scored 4.87 log units higher in Okinawa. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Saved fits and matched scores](https://github.com/will-s-hart/rsv-seasonality/pull/432)

The profile averages four 2013–2016 weather observations at each location and calendar date, using the saved linear fit’s temperature and specific-humidity scales. For February 29, use the mean of the February 28 and March 1 profiles. The December 2012 opening days use their matching December profile. The fitted model propagates on this profile continuously from the native opening dates through 2017. Its eight starts use the same seed and initialisation rule as the saved linear fit. Both linear fits use the same observation laws, renewal backbone, opening ceiling and objective. All three scores use the same native weeks, Japan sentinel-site offsets and US PCR denominators. [Candidate configuration and fit pins](https://github.com/will-s-hart/rsv-seasonality/pull/437)

| Location | Training weeks | Harmonic training log likelihood | Actual-weather linear training log likelihood | Repeated-profile linear training log likelihood |
| --- | ---: | ---: | ---: | ---: |
| Hokkaido | 207 | −993.53 | −1064.68 | −1068.58 |
| Okinawa | 207 | −721.34 | −804.31 | −804.47 |
| HHS Region 1 | 208 | −472.43 | −540.57 | −527.07 |
| HHS Region 5 | 208 | −867.28 | −923.92 | −933.30 |

| Location | Tuning weeks | Harmonics | Actual-weather linear | Repeated-profile linear | Profile minus harmonics | Actual minus profile |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | 52 | −528.86 | −396.33 | −406.77 | +122.09 | +10.44 |
| Okinawa | 52 | −222.46 | −216.52 | −211.65 | +10.81 | −4.87 |
| HHS Region 1 | 52 | −264.11 | −215.35 | −233.84 | +30.27 | +18.48 |
| HHS Region 5 | 52 | −291.19 | −269.28 | −285.48 | +5.71 | +16.20 |

The saved actual-weather fit and the refitted profile ranked in the same order by location as in #477, which substituted the profile only in 2017 within the saved linear fit. This comparison also lets the renewal and observation parameters and the state entering 2017 differ. It shows that a recurring seasonal weather profile can support a fitted linear comparator that outscored harmonics at all four locations in this tuning year. The evidence concerns one profile, one training window and one forecast year. It informs interpretation of the temporal comparison in the first M4 checklist item. The freeze proposal uses the original simple fits and their scores for model comparison and promotion. [Fixed-fit substitution](https://github.com/will-s-hart/rsv-seasonality/pull/477) · [Pilot freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

## Reproduction

Run at `1d43d2d` with Julia 1.12.6, one Julia thread and one BLAS thread. Use the isolated baseline-screened `TRAINING_CSV` and `TUNING_CSV`, pinned `DEMOGRAPHY_DIR` and `REGIONAL_WEATHER`, and original `SAVED_TEMPORAL` from #477. Set `RSV_JULIA` to Julia 1.12.6 and `OUTPUT` to a new scratch directory. [Input and fit commands](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [Input digests](2026-12-18_will_temporal_weather_anomalies.md#reproduction)

<details>
<summary>Julia command</summary>

```sh
OPENBLAS_NUM_THREADS=1 "$RSV_JULIA" --startup-file=no --threads=1 --project=environments/pilot-profile - \
    "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" "$SAVED_TEMPORAL" "$OUTPUT" <<'JULIA'
include(joinpath(pwd(), "scripts", "pilot_tuning_score.jl"))
BLAS.set_num_threads(1)

demography, training, tuning, weather, saved, output = ARGS
@assert !ispath(output)
started = now(UTC)
input = RetainedObservationFiles(demography, training, tuning)
fit_config(name) = read_training_fit_configuration(joinpath(ROOT, "configs", "frozen", "$name-temporal.toml"))
linear_config = fit_config("linear")
settings = linear_config.config
@assert settings["variant"] == "linear" && settings["lag_days"] == 0
@assert settings["history_max"] == HISTORY_MAX == 0.02
harmonic = read_pilot_tuning_fit(joinpath(saved, "harmonic"); expected_config=fit_config("harmonic"))
linear = read_pilot_tuning_fit(joinpath(saved, "linear"); expected_config=linear_config)
@assert linear.fit_record["run_configuration_sha256"] == linear_config.sha256

function seasonal_template(series, centre, scale)
    days = Geo.REFERENCE
    standardised = (Geo.weather_matrix(series, days) .- centre) ./ scale
    training_years = year(first(days)):year(last(days))
    @assert length(training_years) == 4
    template = Dict(map(Date(2001, 1, 1):Day(1):Date(2001, 12, 31)) do date
        matching = [Date(y, month(date), day(date)) for y in training_years]
        @assert all(in(days), matching)
        columns = [Dates.value(d - first(days)) + 1 for d in matching]
        return (month(date), day(date)) => vec(mean(view(standardised, :, columns); dims=2))
    end)
    template[(2, 29)] = (template[(2, 28)] + template[(3, 1)]) / 2
    return template
end

function use_profile(row, templates)
    calendar = templates[row.id]
    features = reduce(hcat, [calendar[(month(date), day(date))] for date in row.days])
    return (; row..., features, standardised_weather=features)
end

locations = settings["locations"]
training_inputs = fit_observations(input, settings["screen"], locations)
check_tuning_training_input(linear.fit_record, training_inputs.digests)
pinned_weather = Geo.read_weather(weather)
raw_panel, ref = build_pilot_panel(training_inputs, pinned_weather, settings["lag_days"], locations)
centre, scale = linear.fit_record["weather_mean"], linear.fit_record["weather_sd"]
@assert vec(ref.centre) == centre && vec(ref.scale) == scale
templates = Dict(id => seasonal_template(pinned_weather[id], centre, scale) for id in locations)
train_panel = [use_profile(row, templates) for row in training_fit_panel(raw_panel, "linear")]
@assert all(row -> last(row.days) <= last(Geo.REFERENCE), train_panel)
@assert all(row -> all(r -> r["strict_period"] == "train", row.rows), train_panel)
println("Fitting ", settings["starts"], " starts on ", sum(row -> length(row.weeks), train_panel), " training weeks")
fit, starts = unrestricted_training_fit(train_panel, settings["japan_law"], settings["pcr_law"];
                                        starts=settings["starts"], iterations=settings["maximum_iterations"],
                                        seed=settings["seed"])
println("Training objective = ", -fit.score, ", maximum gradient = ", fit.gradient_maximum)

saved_fits = [Dict("role" => name,
                   "run_sha256" => digest(joinpath(saved, name, "run.toml")),
                   "parameters_sha256" => digest(joinpath(saved, name, "parameters.toml")))
              for name in ("harmonic", "linear")]
record = Dict{String,Any}(
    settings..., training_inputs.digests..., "training_only" => true, "synthetic" => false,
    "commit" => readchomp(`git -C $ROOT rev-parse HEAD`), "julia" => string(VERSION),
    "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
    "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
    "threads" => Threads.nthreads(), "blas_threads" => BLAS.get_num_threads(),
    "weather_sha256" => Geo.REGIONAL_SHA, "weather_mean" => centre, "weather_sd" => scale,
    "demography_sha256" => Dict(row.id => row.demography_sha256 for row in train_panel),
    "training_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
    "gradient_tolerance" => 1e-4,
    "forcing" => "Per-location 2013–2016 mean by month and day at the original training scaling",
    "leap_day" => "Mean of the February 28 and March 1 profiles",
    "opening_days" => "2012 dates use their matching December profile",
    "optimizer" => linear.fit_record["optimizer"],
    "run_configuration" => settings, "run_configuration_sha256" => linear_config.sha256,
    "saved_fits" => saved_fits, "started_at_utc" => started,
)
mkpath(output)
write_training_fit(output, train_panel, fit, starts, record)
profile_parameters = TOML.parsefile(joinpath(output, "parameters.toml"))

# Open the isolated tuning outcomes only after the training fit is fixed.
loaded = map((harmonic, linear)) do candidate
    load_pilot_tuning_fit(input, weather, candidate.fit_record, candidate.parameters)
end
h, l = loaded
@assert h.observation_digests == l.observation_digests
profile_panel = [use_profile(row, templates) for row in l.panel]
for (harmonic_row, actual_row, profile_row, train_row) in zip(h.panel, l.panel, profile_panel, train_panel)
    @assert harmonic_row.rows == actual_row.rows && harmonic_row.weeks == actual_row.weeks
    @assert profile_row.rows === actual_row.rows && profile_row.weeks === actual_row.weeks
    @assert profile_row.demo === actual_row.demo && profile_row.observations === actual_row.observations
    @assert profile_row.days[1:length(train_row.days)] == train_row.days
    @assert profile_row.features[:, 1:length(train_row.days)] == train_row.features
end
scores = (tuning_score_rows(h.panel, h.parameters, h.fit_record),
          tuning_score_rows(l.panel, l.parameters, l.fit_record),
          tuning_score_rows(profile_panel, profile_parameters, record))
for (scored, fit_record) in zip(scores, (h.fit_record, l.fit_record, record))
    @assert isapprox(sum(r -> r.training_log_likelihood, scored), fit_record["selected_fit"]["log_likelihood"];
                     atol=1e-6, rtol=0)
end

published_path = joinpath(saved, "tuning", "weeks.csv")
published = Dict((parse(Int, r["fit"]), r["location_id"], Date(r["week_start"]), Date(r["week_end"])) =>
                 parse(Float64, r["log_score"]) for r in plain_csv(read(published_path, String)))
@assert length(published) == 416
results = map(eachindex(locations)) do i
    harmonic_row, actual_row, profile_row = map(arm -> arm[i], scores)
    region = locations[i]
    first_week = Geo.is_japan(region) ? Date(2017, 1, 2) : Date(2017, 1, 1)
    keys = [(region, start, start + Day(6)) for start in first_week:Week(1):first_week+Week(51)]
    for row in (harmonic_row, actual_row, profile_row)
        @assert [(w.location_id, w.week_start, w.week_end) for w in row.tuning] == keys
        @assert row.training_weeks == length(train_panel[i].weeks)
        @assert all(w -> isfinite(w.log_score), row.tuning)
    end
    baseline_error = maximum(abs(w.log_score - published[(arm, w.location_id, w.week_start, w.week_end)])
                             for arm in 1:2 for w in scores[arm][i].tuning)
    @assert baseline_error <= 1e-9
    harmonic_score, actual_score, profile_score = map(r -> sum(w -> w.log_score, r.tuning),
                                                     (harmonic_row, actual_row, profile_row))
    return (; region, training_weeks=profile_row.training_weeks, tuning_weeks=length(keys),
            training_harmonic=harmonic_row.training_log_likelihood, training_actual=actual_row.training_log_likelihood,
            training_profile=profile_row.training_log_likelihood, harmonic_score, actual_score, profile_score,
            profile_minus_harmonic=profile_score-harmonic_score, actual_minus_profile=actual_score-profile_score,
            baseline_error)
end

score_path = joinpath(output, "scores.csv")
open(score_path, "w") do io
    csv(io, keys(first(results))...)
    foreach(r -> csv(io, values(r)...), results)
end
merge!(record, l.observation_digests)
record["published_weeks_sha256"] = digest(published_path)
record["tuning_bounds"] = string.([first(TUNING_PERIOD), last(TUNING_PERIOD)])
record["score_sha256"] = digest(score_path)
record["finished_at_utc"] = now(UTC)
open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
print(read(score_path, String))
JULIA
```

</details>

The selected profile fit met the `1e-4` gradient cutoff after the standard polish, with maximum absolute gradient `6.12e-8`. The eight starts individually missed the cutoff before that polish. The three best start objectives spanned `2.09e-7` log units. The saved harmonic and actual-weather fits met the cutoff at `5.81e-5` and `2.82e-7`. The two saved arms reproduced all 416 published fit-week masses within `2.28e-12`. The scored trajectories passed the `1e-10` relative population balance check, and the refit’s per-location training log likelihoods reproduced within `2.28e-13` when scoring through 2017. The command opens the isolated tuning export after fitting.

The command writes `locations.csv`, `scores.csv`, `parameters.toml` and `run.toml`. The run record contains the input, environment and saved-fit digests, the profile settings and all start diagnostics. The score CSV SHA-256 is `4324e9378acfc3c78026c8dc52dfc6684d7e5edf6daf95acd9b836e61a0e4abb`. The refitted parameters SHA-256 is `e8b028f0538fad67d5bfca94b2c36690193125ad0dcb5863e2221257b6a3940d`.
