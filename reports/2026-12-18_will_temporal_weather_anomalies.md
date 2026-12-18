# 2017 temporal scores with measured and average seasonal weather

Empirical. On 52 complete 2017 weeks per location, measured weather raised the saved linear model’s log score by 8.93 in HHS Region 1, 7.16 in Region 5 and 0.99 in Hokkaido compared with its training-average seasonal profile. In Okinawa, measured weather lowered the score by 1.51. The linear fit with the repeated profile still led the original harmonics in all four locations. [Configured temporal fits and matched scores](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108)

For each location, average temperature and specific humidity on each matching month and day across 2013–2016. Each 2017 date has four training observations. The mean uses the original fitted scaling with no smoothing. From 1 January 2017 onward, feed the profile into the saved zero-lag linear model and propagate the daily renewal state. The fit keeps actual weather through 2016, the fitted opening state and prehistory, and its fitted transmission, reporting and observation parameters. All three arms use the same pinned demography and the same native weeks, sentinel-site offsets and PCR denominators. Japan uses NB2 and the US uses beta-binomial PCR. [Candidate fit pins](https://github.com/will-s-hart/rsv-seasonality/pull/437)

| Location | Weeks | Harmonics | Linear, actual weather | Linear, repeated profile | Actual minus profile | Profile minus harmonics | Actual minus harmonics |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | 52 | −528.86 | −396.33 | −397.32 | +0.99 | +131.54 | +132.53 |
| Okinawa | 52 | −222.46 | −216.52 | −215.02 | −1.51 | +7.44 | +5.94 |
| HHS Region 1 | 52 | −264.11 | −215.35 | −224.28 | +8.93 | +39.83 | +48.76 |
| HHS Region 5 | 52 | −291.19 | −269.28 | −276.45 | +7.16 | +14.74 | +21.91 |

Actual minus profile changes only the 2017 weather inputs to the fitted linear model. The profile-versus-harmonics comparison also changes the trained renewal, reporting and dispersion parameters. Hokkaido’s +131.54 therefore reflects the complete predictive distributions of the two saved fits. The experiment measures a conditional score difference for one tuning year and one profile. It supports interpretation of the temporal comparison for the freeze proposal in M4’s first checklist item. The 6.14 benchmark describes full linear-versus-harmonic gains under the synthetic nulls, and the proposed neural promotion rule uses the original simple-model scores. [Pilot freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

## Reproduction

Run at `9fb3d86` with Julia 1.12.6 and one Julia thread and one BLAS thread. Set `DEMOGRAPHY_DIR` and `REGIONAL_WEATHER` to the pinned inputs and `TRAINING_CSV` and `TUNING_CSV` to the separate baseline-screened all-location exports. Set `SAVED_TEMPORAL` to the #432 candidate directory containing `harmonic/`, `linear/`, `tuning/weeks.csv` and `tuning/locations.csv`. Set `OUTPUT` to a new scratch directory and `RSV_JULIA` to Julia 1.12.6. [Input and fit commands](https://github.com/will-s-hart/rsv-seasonality/pull/432)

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
names = ("harmonic", "linear")
configs = map(names) do name
    read_training_fit_configuration(joinpath(ROOT, "configs", "frozen", "$name-temporal.toml"))
end
fits = map(names, configs) do name, expected_config
    load_pilot_tuning_fit(input, weather, joinpath(saved, name); expected_config)
end
harmonic, linear = fits
@assert harmonic.observation_digests == linear.observation_digests
@assert all(fit -> fit.fit_record["lag_days"] == 0, fits)

function repeated_profile(row)
    features = copy(row.features)
    training_years = year(first(Geo.REFERENCE)):year(last(Geo.REFERENCE))
    @assert length(training_years) == 4 && size(features, 1) == 2
    tuning_columns = findall(in(TUNING_PERIOD), row.days)
    @assert row.days[tuning_columns] == TUNING_PERIOD
    for i in tuning_columns
        date = row.days[i]
        matching = [Date(y, month(date), day(date)) for y in training_years]
        @assert all(in(Geo.REFERENCE), matching)
        columns = [Dates.value(d - first(row.days)) + 1 for d in matching]
        @assert row.days[columns] == matching
        features[:, i] .= vec(mean(view(row.features, :, columns); dims=2))
    end
    return (; row..., features)
end

profile = map(repeated_profile, linear.panel)
panels = (harmonic.panel, linear.panel, profile)
arm_fits = (harmonic, linear, linear)
scores = map(panels, arm_fits) do panel, fit
    tuning_score_rows(panel, fit.parameters, fit.fit_record)
end

saved_weeks_path = joinpath(saved, "tuning", "weeks.csv")
saved_totals_path = joinpath(saved, "tuning", "locations.csv")
saved_weeks = plain_csv(read(saved_weeks_path, String))
saved_totals = plain_csv(read(saved_totals_path, String))
@assert length(saved_weeks) == 416 && length(saved_totals) == 8

for (fit, fit_scores) in zip(fits, scores)
    selected = fit.fit_record["selected_fit"]
    @assert selected["converged"] && selected["gradient_maximum"] <= 1e-4
    @assert isapprox(sum(row.training_log_likelihood for row in fit_scores),
                     selected["log_likelihood"]; atol=1e-6, rtol=0)
end

function state_before(trajectory, switch)
    pools = (trajectory.susceptible, trajectory.infected, trajectory.recovered)
    return (trajectory.infection_history[1:trajectory.prehistory_days+switch-1],
            map(pool -> pool[1:switch], pools))
end

results = map(eachindex(linear.panel)) do i
    hrow, lrow, prow = map(panel -> panel[i], panels)
    @assert hrow.id == lrow.id == prow.id
    @assert hrow.rows == lrow.rows && hrow.weeks == lrow.weeks
    @assert prow.rows === lrow.rows && prow.weeks === lrow.weeks
    @assert prow.observations === lrow.observations && prow.demo === lrow.demo
    switch = findfirst(==(first(TUNING_PERIOD)), lrow.days)
    @assert prow.features[:, 1:switch-1] == lrow.features[:, 1:switch-1]
    predictions = map((hrow, lrow, prow), arm_fits) do row, fit
        fixed_fit_predictions(row, fit.parameters, fit.fit_record)
    end
    actual, repeated = predictions[2:3]
    @assert actual.daily[1:switch-1] == repeated.daily[1:switch-1]
    @assert state_before(actual.trajectory, switch) == state_before(repeated.trajectory, switch)
    balance = maximum(population_balance_error(prediction.trajectory, row.demo)
                      for (prediction, row) in zip(predictions, (hrow, lrow, prow)))
    @assert balance < 1e-10

    first_week = Geo.is_japan(lrow.id) ? Date(2017, 1, 2) : Date(2017, 1, 1)
    keys = [(start, start + Day(6)) for start in first_week:Week(1):first_week+Week(51)]
    location_scores = map(rows -> rows[i], scores)
    @assert all(row -> [(w.week_start, w.week_end) for w in row.tuning] == keys, location_scores)
    h, l, p = location_scores
    @assert l.training_weeks == p.training_weeks && l.training_log_likelihood == p.training_log_likelihood

    baseline_error = maximum(1:2) do arm
        row = location_scores[arm]
        archived = filter(w -> w["fit"] == string(arm) && w["location_id"] == row.location_id, saved_weeks)
        @assert [(Date(w["week_start"]), Date(w["week_end"])) for w in archived] == keys
        ref = only(filter(r -> r["fit"] == string(arm) && r["location_id"] == row.location_id, saved_totals))
        @assert parse(Int, ref["training_weeks"]) == row.training_weeks
        @assert isapprox(parse(Float64, ref["training_log_likelihood"]), row.training_log_likelihood;
                         atol=1e-9, rtol=0)
        @assert isapprox(parse(Float64, ref["tuning_log_score"]), sum(w -> w.log_score, row.tuning);
                         atol=1e-9, rtol=0)
        return maximum(abs(w.log_score - parse(Float64, fixed["log_score"])) for (w, fixed) in zip(row.tuning, archived))
    end
    @assert baseline_error <= 1e-9
    @assert all(row -> all(w -> isfinite(w.log_score), row.tuning), location_scores)
    harmonic_score, actual_score, profile_score = map(r -> sum(w -> w.log_score, r.tuning), location_scores)
    return (; location_id=lrow.id, weeks=length(keys), harmonic_score, actual_score, profile_score,
            actual_minus_profile=actual_score-profile_score, profile_minus_harmonic=profile_score-harmonic_score,
            actual_minus_harmonic=actual_score-harmonic_score, baseline_error, balance)
end

mkpath(output)
score_path = joinpath(output, "scores.csv")
open(score_path, "w") do io
    csv(io, keys(first(results))...)
    foreach(row -> csv(io, values(row)...), results)
end

fit_records = map(names, configs, fits) do name, config, fit
    directory = joinpath(saved, name)
    record = fit.fit_record
    @assert record["run_configuration_sha256"] == config.sha256
    Dict("name" => name, "producing_commit" => record["commit"], "settings" => config.config,
         "configuration_sha256" => config.sha256, "run_sha256" => digest(joinpath(directory, "run.toml")),
         "parameters_sha256" => digest(joinpath(directory, "parameters.toml")),
         "weather_mean" => record["weather_mean"], "weather_sd" => record["weather_sd"],
         "selected_fit" => record["selected_fit"], "start_diagnostics" => record["start_diagnostics"])
end
record = Dict("commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
              "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
              "julia" => string(VERSION), "julia_threads" => Threads.nthreads(), "blas_threads" => BLAS.get_num_threads(),
              "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
              "synthetic" => false, "started_at_utc" => started, "finished_at_utc" => now(UTC),
              "diagnostic" => "Per-location unsmoothed mean of four training dates sharing month and day",
              "profile_start" => first(TUNING_PERIOD),
              "training_bounds" => linear.fit_record["training_bounds"],
              "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
              "weather_sha256" => linear.fit_record["weather_sha256"],
              "demography_sha256" => linear.fit_record["demography_sha256"],
              "observation_digests" => linear.observation_digests,
              "saved_weeks_sha256" => digest(saved_weeks_path), "saved_totals_sha256" => digest(saved_totals_path),
              "fits" => collect(fit_records), "score_sha256" => digest(score_path))
open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
print(read(score_path, String))
JULIA
```

</details>

The two original arms reproduced all 416 published fit-week log masses within `2.28e-12`. Replacing the weather preserved each location’s exact training log likelihood and the history and renewal pools entering 1 January 2017. The maximum relative population balance error across all trajectories was `1.82e-14`. The candidate harmonic and linear fits met the `1e-4` gradient criterion at `5.81e-5` and `2.82e-7`. Only the isolated training and tuning outcome exports entered these comparisons.

The command writes `scores.csv` and `run.toml`, which records the observation, weather, demography, environment, fit and score digests along with the saved fit settings and seeded-start diagnostics. The score CSV SHA-256 is `983407ef15f875c83b8b24f6125d27a4b0d7e8a11feeda4115ad67893a2c4ddb`.

| Input | SHA-256 |
| --- | --- |
| Isolated training observations | `5492a9dfd3a95920f1c30e285c700fe51eb44b30e9d5b6d6aa5638540ecabdae` |
| Isolated tuning observations | `582eff6c2df2f93f0093fad6c29592219becc75138f24b5763725aca6c3407e9` |
| Pinned regional weather | `5db82de8f5196456b5637268e15afbfd7759804475458ec26b5754a5a81093c3` |
| Harmonic fit run record | `a746091ac8ac5f7a9638fc25c4a013cacbfde2851b7186386d4823cb96099adc` |
| Harmonic fit parameters | `9da07a3a05105c14a56d8f14a0789e9aba3c8bf6fa6a5deace181d374dabc3a2` |
| Linear fit run record | `62b47a0487a01424f3b0e05eb99fae4dfdca8c1ed6abe520361b19781ffda28d` |
| Linear fit parameters | `9224e28d1494da122950a0fb9b546323d288bed4114ffb7a9856461c9ca19821` |
