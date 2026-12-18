# 2016 and 2017 temporal scores with average seasonal weather from 2013–2015

Empirical. With the through-2015 linear fit fixed, measured weather improved the score in Hokkaido and HHS Region 5 in both years. It improved Okinawa’s 2016 score and HHS Region 1’s 2017 score, with the opposite signs in the other year. In 2017 all four signs matched the comparison trained through 2016. The repeated profile preserved the original linear-versus-harmonic winner in all eight location-years. This sensitivity informs interpretation of the temporal score in the M4 freeze proposal. [2017 weather comparison](2026-12-18_will_temporal_weather_anomalies.md) · [Earlier fit scores](https://github.com/will-s-hart/rsv-seasonality/pull/449) · [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108)

| Year | Location | Weeks | Harmonics | Linear, measured | Linear, repeated | Measured minus repeated | Repeated minus harmonics |
| ---: | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 2016 | Hokkaido | 51 | −289.26 | −281.00 | −285.47 | +4.47 | +3.80 |
| 2016 | Okinawa | 51 | −192.89 | −206.48 | −208.11 | +1.62 | −15.22 |
| 2016 | HHS Region 1 | 52 | −167.50 | −190.96 | −189.44 | −1.52 | −21.94 |
| 2016 | HHS Region 5 | 52 | −332.04 | −281.71 | −293.90 | +12.19 | +38.14 |
| 2017 | Hokkaido | 52 | −654.67 | −441.91 | −458.10 | +16.20 | +196.56 |
| 2017 | Okinawa | 52 | −231.17 | −220.65 | −216.01 | −4.63 | +15.16 |
| 2017 | HHS Region 1 | 52 | −331.17 | −253.06 | −269.96 | +16.90 | +61.21 |
| 2017 | HHS Region 5 | 52 | −336.98 | −282.65 | −300.40 | +17.75 | +36.58 |

The within-fit difference changes only the linear model’s daily weather after 2015. The 2017 contrast includes the effect of propagating the changed renewal state through 2016. The comparison with harmonics uses each model’s fitted renewal, reporting and dispersion parameters. These are conditional score differences for one fit origin and one repeated profile. [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

## Design and checks

Both saved models fit 620 complete native training weeks through 2015. The measured and repeated linear forecasts use the same fitted weather scaling and parameters, with measured weather through 31 December 2015. Starting 1 January 2016, the repeated forecast averages temperature and specific humidity for each location and calendar date across 2013–2015, then uses that profile through 2017. On 29 February 2016 it uses the mean of the 28 February and 1 March profiles. Daily renewal advances through the boundary weeks. The score sums weekly log predictive mass on complete, common native weeks, with the recorded sentinel-site exposure and PCR test denominators. [Earlier fit reproduction](2026-12-17_will_early_temporal_score_sensitivity.md#reproduction) · [Saved-fit replay and baseline scores](2026-12-18_will_earlier_temporal_common_dispersion.md)

All 16 original location-year scores agreed with the saved totals within `4.55e-12` on the expected native keys. The two linear arms had identical training likelihoods, daily report histories through 2015 and infection history and renewal pools entering 1 January 2016. The maximum relative population-balance error across the three forecast arms was `2.36e-14`. The fitted harmonic and linear gradients passed the `1e-4` cutoff.

## Reproduction

Use Julia 1.12.6 and the pinned profile environment at `1d43d2d`. Set `DEMOGRAPHY_DIR` and `REGIONAL_WEATHER` to the pinned daily inputs and `TRAINING_CSV` and `TUNING_CSV` to the separate all-location baseline observation exports for 2013–2016 and 2017. Set `SAVED_EARLY` to the retained through-2015 directory from #461 containing `no_climate/`, `linear/`, `locations.csv` and `score-2017/locations.csv`. Set `OUTPUT` to a fresh scratch directory and `RSV_JULIA` to the Julia executable. [Fit inputs and settings](2026-12-18_will_earlier_temporal_common_dispersion.md#reproduction)

<details>
<summary>Replay the fixed fits and score the two years</summary>

```sh
set -eu
export OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02
work="$(mktemp -d)"
cat > "$work/compare.jl" <<'JULIA'
include(joinpath(pwd(), "scripts", "pilot_tuning_score.jl"))
BLAS.set_num_threads(1)

demography, training, tuning, weather_path, saved, output = ARGS
@assert !ispath(output)
started = now(UTC)
fit_period = Date(2013, 1, 1):Day(1):Date(2015, 12, 31)
score_years = 2016:2017
switch_day = Date(first(score_years), 1, 1)
variants = ("no_climate", "linear")
inputs = fit_observations(RetainedObservationFiles(demography, training, tuning),
                          "baseline", IDS; tuning=true)
weather = Geo.read_weather(weather_path)
base_panel, _ = build_pilot_panel(inputs, weather, 0, IDS; tuning=true)
reference = reduce(hcat, [Geo.weather_matrix(weather[id], fit_period) for id in IDS])
centre, scale = mean(reference; dims=2), std(reference; dims=2, corrected=false)
panel = map(base_panel) do row
    standardised_weather = (Geo.weather_matrix(weather[row.id], row.days) .- centre) ./ scale
    (; row..., standardised_weather)
end
fits = map(variants) do variant
    run_path = joinpath(saved, variant, "run.toml")
    params_path = joinpath(saved, variant, "parameters.toml")
    record, params = TOML.parsefile.((run_path, params_path))
    @assert record["source_observations_sha256"] == inputs.digests["training_observations_sha256"]
    @assert record["variant"] == variant && record["training_only"] && !record["synthetic"]
    @assert record["locations"] == collect(IDS)
    @assert record["training_bounds"] == string.([first(fit_period), last(fit_period)])
    @assert record["weather_mean"] == vec(centre) && record["weather_sd"] == vec(scale)
    @assert record["weather_sha256"] == Geo.REGIONAL_SHA && record["lag_days"] == 0
    @assert record["japan_law"] == "nb2_offset" && record["pcr_law"] == "beta_binomial"
    @assert record["history_max"] == HISTORY_MAX && record["screen"] == "baseline"
    @assert all(row -> record["demography_sha256"][row.id] == row.demography_sha256, panel)
    @assert record["selected_fit"]["converged"] && record["selected_fit"]["gradient_maximum"] <= 1e-4
    dispersion = (; shape=params["japan_nb2_shape"], concentration=params["pcr_concentration"])
    (; record, params, dispersion, run_sha256=digest(run_path), parameters_sha256=digest(params_path))
end
harmonic, linear = map(variant -> training_fit_panel(panel, variant), variants)

function repeated_profile(row, fit_period, switch_day)
    date_columns = Dict(date => i for (i, date) in enumerate(row.days))
    training_years = year(first(fit_period)):year(last(fit_period))
    calendar = Dict((month(d), day(d)) =>
        vec(mean(row.features[:, [date_columns[Date(y, month(d), day(d))] for y in training_years]]; dims=2))
        for d in Date(last(training_years), 1, 1):Day(1):last(fit_period))
    calendar[(2, 29)] = (calendar[(2, 28)] .+ calendar[(3, 1)]) ./ 2
    features = copy(row.features)
    for i in date_columns[switch_day]:length(row.days)
        date = row.days[i]
        features[:, i] .= calendar[(month(date), day(date))]
    end
    return (; row..., features, standardised_weather=features)
end

function state_before(trajectory, switch)
    pools = (trajectory.susceptible, trajectory.infected, trajectory.recovered)
    return (trajectory.infection_history[1:trajectory.prehistory_days+switch-1],
            map(pool -> pool[1:switch], pools))
end

function complete_weeks(row, from, through)
    indices = findall(r -> from <= Date(r["week_start"]) <= Date(r["week_end"]) <= through, row.rows)
    first_start = from + Day(mod(Dates.value(Geo.opening(row.id) - from), 7))
    keys = [(Date(r["week_start"]), Date(r["week_end"])) for r in row.rows[indices]]
    @assert keys == [(start, start + Day(6)) for start in first_start:Week(1):(through-Day(6))]
    return indices
end

source_paths = (joinpath(saved, "locations.csv"), joinpath(saved, "score-2017", "locations.csv"))
source_rows = map(path -> plain_csv(read(path, String)), source_paths)
@assert all(rows -> length(rows) == 8, source_rows)

locations = map(harmonic, linear) do hrow, lrow
    prow = repeated_profile(lrow, fit_period, switch_day)
    @assert hrow.id == lrow.id == prow.id && hrow.rows == lrow.rows && hrow.weeks == lrow.weeks
    @assert prow.rows === lrow.rows && prow.weeks === lrow.weeks
    @assert prow.observations === lrow.observations && prow.demo === lrow.demo
    switch = findfirst(==(switch_day), lrow.days)
    @assert prow.features[:, 1:switch-1] == lrow.features[:, 1:switch-1]
    rows, arm_fits = (hrow, lrow, prow), (fits[1], fits[2], fits[2])
    predictions = map(rows, arm_fits) do row, fit
        fixed_fit_predictions(row, fit.params, fit.record)
    end
    actual, repeated = predictions[2:3]
    @assert actual.daily[1:switch-1] == repeated.daily[1:switch-1]
    @assert state_before(actual.trajectory, switch) == state_before(repeated.trajectory, switch)
    balance = maximum(population_balance_error(p.trajectory, r.demo) for (p, r) in zip(predictions, rows))
    @assert balance < 1e-10
    masses = map(predictions, arm_fits) do pred, fit
        exact_training_mass.(lrow.observations, pred.means, Ref(fit.dispersion))
    end
    at_training = complete_weeks(lrow, first(fit_period), last(fit_period))
    @assert length(at_training) == 155 && masses[2][at_training] == masses[3][at_training]
    training_scores = map(m -> sum(m[at_training]), masses[1:2])
    results = map(score_years, source_rows) do year, source
        at_year = complete_weeks(lrow, Date(year, 1, 1), Date(year, 12, 31))
        scores = map(m -> sum(m[at_year]), masses)
        @assert all(isfinite, scores)
        score_error = maximum(1:2) do i
            ref = only(r for r in source if r["model"] == variants[i] && r["location"] == lrow.id)
            @assert length(at_year) == parse(Int, ref["score_weeks"])
            @assert length(at_training) == parse(Int, ref["training_weeks"])
            @assert isapprox(training_scores[i], parse(Float64, ref["training_ll"]); atol=1e-9, rtol=0)
            abs(scores[i] - parse(Float64, ref["score"]))
        end
        @assert score_error < 1e-9
        h, l, p = scores
        (; year, location=lrow.id, weeks=length(at_year), harmonic=h, actual=l, profile=p,
           actual_minus_profile=l-p, profile_minus_harmonic=p-h, actual_minus_harmonic=l-h, score_error)
    end
    (; results, training_scores, balance)
end
for i in 1:2
    @assert isapprox(sum(l -> l.training_scores[i], locations),
                     fits[i].record["selected_fit"]["log_likelihood"]; atol=1e-6, rtol=0)
end

mkpath(output)
path = joinpath(output, "scores.csv")
results = sort(vcat(getproperty.(locations, :results)...); by=row -> (row.year, row.location))
open(path, "w") do io
    csv(io, keys(first(results))...)
    foreach(row -> csv(io, values(row)...), results)
end
record = Dict("synthetic" => false, "profile_start" => switch_day,
    "profile" => "2013–2015 location-specific calendar-day means, Feb 29 averages Feb 28 and Mar 1",
    "training_bounds" => string.([first(fit_period), last(fit_period)]), "score_years" => collect(score_years),
    "observation_digests" => inputs.digests, "weather_sha256" => Geo.REGIONAL_SHA,
    "demography_sha256" => fits[2].record["demography_sha256"],
    "fits" => [Dict("training_record" => f.record, "run_sha256" => f.run_sha256,
                    "parameters_sha256" => f.parameters_sha256) for f in fits],
    "prior_scores_sha256" => collect(digest.(source_paths)), "scores_sha256" => digest(path),
    "maximum_original_score_error" => maximum(r -> r.score_error, results),
    "maximum_balance_error" => maximum(l -> l.balance, locations),
    "analysis_sha256" => digest(@__FILE__),
    "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
    "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
    "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
    "julia" => string(VERSION), "threads" => Threads.nthreads(), "blas_threads" => BLAS.get_num_threads(),
    "started_at_utc" => started, "finished_at_utc" => now(UTC))
open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
print(read(path, String))
JULIA
"$RSV_JULIA" --startup-file=no --threads=1 --project=environments/pilot-profile "$work/compare.jl" \
  "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" "$SAVED_EARLY" "$OUTPUT"
```

</details>

The command writes `scores.csv` and a `run.toml` containing the saved fit records and the input, environment and score digests.
