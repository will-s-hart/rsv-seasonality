# 2016 and 2017 temporal scores after refitting to average seasonal weather

Empirical. A linear model trained through 2015 on repeating seasonal weather led harmonics in Hokkaido and HHS Region 5 in 2016 and in all four locations in 2017. That preserves every location-year winner from the measured-weather and fixed-fit profile comparisons. The refit also preserved the ordering of measured and repeated weather in all eight cases. Repeated weather scored higher in Region 1 in 2016 and Okinawa in 2017. These comparisons inform the interpretation of paired temporal scores in the first M4 checklist item. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Fixed-fit profile comparison](2026-12-18_will_earlier_temporal_weather_anomalies.md) · [Through-2016 profile refit](2026-12-18_will_temporal_seasonal_profile_refit.md)

| Year | Location | Weeks | Harmonics | Linear, measured | Linear, forecast-only profile | Linear, refitted profile | Refit minus harmonics | Refit minus forecast-only profile |
| ---: | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 2016 | Hokkaido | 51 | −289.26 | −281.00 | −285.47 | −286.85 | +2.41 | −1.38 |
| 2016 | Okinawa | 51 | −192.89 | −206.48 | −208.11 | −207.48 | −14.59 | +0.63 |
| 2016 | HHS Region 1 | 52 | −167.50 | −190.96 | −189.44 | −179.07 | −11.57 | +10.37 |
| 2016 | HHS Region 5 | 52 | −332.04 | −281.71 | −293.90 | −303.88 | +28.16 | −9.99 |
| 2017 | Hokkaido | 52 | −654.67 | −441.91 | −458.10 | −480.47 | +174.20 | −22.36 |
| 2017 | Okinawa | 52 | −231.17 | −220.65 | −216.01 | −212.57 | +18.60 | +3.45 |
| 2017 | HHS Region 1 | 52 | −331.17 | −253.06 | −269.96 | −275.58 | +55.59 | −5.62 |
| 2017 | HHS Region 5 | 52 | −336.98 | −282.65 | −300.40 | −308.91 | +28.07 | −8.51 |

The score sums weekly log predictive mass on matched complete native weeks. Both profile forecasts use location-specific 2013–2015 calendar-day means at the measured-weather training scales, with February 29 interpolated from February 28 and March 1. The forecast-only profile starts on 1 January 2016 with the saved linear parameters and state. The refit uses the profile from the native opening dates, including the matching December means for the 2012 opening days. It fits all 620 training weeks from 2013 through 2015 with zero weather lag, the baseline screen, a 0.02 daily prehistory ceiling, Japan sentinel-site offset NB2 and US reported-test beta-binomial. It uses each fit’s own estimated dispersion. [Earlier fit recipe](2026-12-17_will_early_temporal_score_sensitivity.md#reproduction) · [Provisional defaults](../notes/decisions.md#provisional-defaults-before-the-freeze)

The refit scored 11.89 log units above measured weather in Region 1 in 2016 and 8.08 above it in Okinawa in 2017. Compared with the forecast-only profile, refitting improved three of eight scores. The contrasts involving the refit combine the change in training weather with changes in fitted renewal and observation parameters and in the state entering each forecast year. The 2017 projections carry forward each arm’s 2016 state. The result covers one training origin, one seasonal profile and two score years. [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

## Checks

The selected refit had training log likelihood −2384.57 and maximum absolute gradient `1.15e-7`, below the `1e-4` cutoff. The eight starts used seed `20261209` and the original 1,000-iteration setting. The individual starts missed the cutoff before final polishing. The three best objective values spanned `6.22e-8`. The saved harmonic and linear gradients were `1.20e-5` and `4.48e-8`.

The replay matched all 16 saved measured and harmonic totals within `4.55e-12` log units and reproduced all eight published forecast-only profile totals to two decimals. The refit’s training likelihoods matched within `6.83e-13` when replayed per location, and the maximum relative population-balance error was `2.37e-14`. The fit used Julia 1.12.7 with the pinned profile environment.

## Reproduction

Run from the repository root using the fitting code at `4539b97`. Set `DEMOGRAPHY_DIR` and `REGIONAL_WEATHER` to the pinned daily inputs, and set `TRAINING_CSV` and `TUNING_CSV` to the isolated baseline observation exports for 2013–2016 and 2017. Set `SAVED_EARLY` to the retained through-2015 directory used in #481 with `no_climate/`, `linear/`, `locations.csv` and `score-2017/locations.csv`. Set `RSV_JULIA` to Julia 1.12.7 and `OUTPUT` to a fresh scratch directory. [Saved fit and input references](2026-12-18_will_earlier_temporal_weather_anomalies.md#reproduction)

<details>
<summary>Fit and score the repeated weather profile</summary>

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
variants = ("no_climate", "linear")
weather = Geo.read_weather(weather_path)
measured = reduce(hcat, [Geo.weather_matrix(weather[id], fit_period) for id in IDS])
centre = mean(measured; dims=2)
scale = std(measured; dims=2, corrected=false)
ref = (; centre, scale, standardised=(measured .- centre) ./ scale)

function complete_weeks(row, from, through)
    selected = findall(r -> from <= Date(r["week_start"]) <= Date(r["week_end"]) <= through, row.rows)
    first_start = from + Day(mod(Dates.value(Geo.opening(row.id) - from), 7))
    keys = [(Date(r["week_start"]), Date(r["week_end"])) for r in row.rows[selected]]
    @assert keys == [(start, start + Day(6)) for start in first_start:Week(1):(through-Day(6))]
    return selected
end

function calendar_profile(series, days, ref)
    values = (Geo.weather_matrix(series, days) .- ref.centre) ./ ref.scale
    columns = Dict(date => i for (i, date) in enumerate(days))
    years = year(first(days)):year(last(days))
    profile = Dict(map(Date(2015, 1, 1):Day(1):Date(2015, 12, 31)) do date
        dates = [Date(y, month(date), day(date)) for y in years]
        return (month(date), day(date)) => vec(mean(values[:, [columns[d] for d in dates]]; dims=2))
    end)
    profile[(2, 29)] = (profile[(2, 28)] + profile[(3, 1)]) / 2
    return profile
end

profiles = Dict(id => calendar_profile(weather[id], fit_period, ref) for id in IDS)
function apply_profile(row, since)
    features = copy(row.features)
    for (i, date) in enumerate(row.days)
        if date >= since
            features[:, i] .= profiles[row.id][(month(date), day(date))]
        end
    end
    return (; row..., features, standardised_weather=features)
end

files = RetainedObservationFiles(demography, training, tuning)
inputs = fit_observations(files, "baseline", IDS)
early_rows = filter(r -> first(fit_period) <= Date(r["week_start"]) <=
                        Date(r["week_end"]) <= last(fit_period), inputs.rows)
early_inputs = (; inputs..., rows=early_rows)
early_panel, _ = build_pilot_panel(early_inputs, weather, 0, IDS)
early_panel = map(early_panel) do row
    days = Geo.opening(row.id):Day(1):last(fit_period)
    predictor = pilot_predictor_row(row.id, days, row.weeks, weather, ref, 0, demography)
    (; row..., predictor...)
end
train_panel = [apply_profile(row, first(row.days)) for row in training_fit_panel(early_panel, "linear")]
@assert all(row -> length(complete_weeks(row, first(fit_period), last(fit_period))) == 155, train_panel)
fits = map(variants) do variant
    run_path, params_path = (joinpath(saved, variant, name) for name in ("run.toml", "parameters.toml"))
    record, params = TOML.parsefile.((run_path, params_path))
    @assert record["source_observations_sha256"] == inputs.digests["training_observations_sha256"]
    @assert record["variant"] == variant && record["training_only"] && !record["synthetic"]
    @assert record["locations"] == collect(IDS) && record["training_bounds"] == string.([first(fit_period), last(fit_period)])
    @assert record["weather_mean"] == vec(centre) && record["weather_sd"] == vec(scale)
    @assert record["weather_sha256"] == Geo.REGIONAL_SHA && record["lag_days"] == 0
    @assert record["japan_law"] == "nb2_offset" && record["pcr_law"] == "beta_binomial"
    @assert record["history_max"] == HISTORY_MAX == 0.02 && record["screen"] == "baseline"
    @assert all(row -> record["demography_sha256"][row.id] == row.demography_sha256, train_panel)
    @assert record["selected_fit"]["converged"] && record["selected_fit"]["gradient_maximum"] <= 1e-4
    (; record, params, run_sha256=digest(run_path), parameters_sha256=digest(params_path))
end

settings = fits[2].record
starts, iterations, seed = (settings[key] for key in ("starts", "maximum_iterations", "seed"))
@assert (starts, iterations, seed) == (8, 1000, 20261209)
println("Fitting ", starts, " starts through 2015")
fit, runs = unrestricted_training_fit(train_panel, settings["japan_law"], settings["pcr_law"];
                                       starts, iterations, seed)
objectives = sort([-r.score for r in runs])
record = copy(settings)
pop!(record, "tuning_bounds")
merge!(record, Dict(
    "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
    "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
    "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
    "julia" => string(VERSION), "threads" => Threads.nthreads(), "blas_threads" => BLAS.get_num_threads(),
    "started_at_utc" => started, "finished_at_utc" => now(UTC),
    "analysis_sha256" => digest(@__FILE__),
    "forcing" => "Per-location 2013–2015 calendar-day mean on the measured training scaling",
    "leap_day" => "Mean of the February 28 and March 1 profiles",
    "opening_days" => "December 2012 dates use their matching December profile",
    "best_three_objective_spread" => objectives[3] - objectives[1],
    "reproduction" => "OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02 julia --startup-file=no --threads=1 --project=environments/pilot-profile compare.jl DEMOGRAPHY_DIR TRAINING_CSV TUNING_CSV REGIONAL_WEATHER SAVED_EARLY OUTPUT",
))
write_training_fit(mkdir(output), train_panel, fit, runs, record)
refit = (; record, params=TOML.parsefile(joinpath(output, "parameters.toml")))
println(record["selected_fit"])

# Read the isolated 2017 outcomes after the fit is fixed.
score_inputs = fit_observations(files, "baseline", IDS; tuning=true)
panel, _ = build_pilot_panel(score_inputs, weather, 0, IDS; tuning=true)
panel = map(panel) do row
    standardised_weather = (Geo.weather_matrix(weather[row.id], row.days) .- centre) ./ scale
    (; row..., standardised_weather)
end
harmonic, measured_linear = map(variant -> training_fit_panel(panel, variant), variants)
saved_scores = (joinpath(saved, "locations.csv"), joinpath(saved, "score-2017", "locations.csv"))
published = map(path -> plain_csv(read(path, String)), saved_scores)
arm_fits = (fits..., fits[2], refit)

locations = map(harmonic, measured_linear, train_panel) do hrow, lrow, train_row
    swap = apply_profile(lrow, Date(2016, 1, 1))
    repeated = apply_profile(lrow, first(lrow.days))
    last_train_day = length(train_row.days)
    @assert hrow.rows == lrow.rows && hrow.weeks == lrow.weeks
    @assert repeated.days[1:last_train_day] == train_row.days
    @assert repeated.features[:, 1:last_train_day] == train_row.features
    @assert swap.features[:, last_train_day+1:end] == repeated.features[:, last_train_day+1:end]
    arms = (hrow, lrow, swap, repeated)
    predictions = map((row, f) -> fixed_fit_predictions(row, f.params, f.record), arms, arm_fits)
    balance = maximum(population_balance_error(p.trajectory, r.demo) for (p, r) in zip(predictions, arms))
    @assert balance < 1e-10
    @assert predictions[2].daily[1:last_train_day] == predictions[3].daily[1:last_train_day]
    masses = map(predictions, arm_fits) do prediction, f
        dispersion = (; shape=f.params["japan_nb2_shape"], concentration=f.params["pcr_concentration"])
        exact_training_mass.(lrow.observations, prediction.means, Ref(dispersion))
    end
    at_training = complete_weeks(lrow, first(fit_period), last(fit_period))
    @assert length(at_training) == 155 && masses[2][at_training] == masses[3][at_training]
    training_ll = map(m -> sum(m[at_training]), masses)
    results = map(score_years, published) do y, prior
        at_year = complete_weeks(lrow, Date(y, 1, 1), Date(y, 12, 31))
        scores = map(m -> sum(m[at_year]), masses)
        @assert all(isfinite, scores)
        errors = map(1:2) do i
            saved_row = only(r for r in prior if r["model"] == variants[i] && r["location"] == lrow.id)
            @assert length(at_year) == parse(Int, saved_row["score_weeks"])
            @assert length(at_training) == parse(Int, saved_row["training_weeks"])
            @assert abs(training_ll[i] - parse(Float64, saved_row["training_ll"])) < 1e-9
            return abs(scores[i] - parse(Float64, saved_row["score"]))
        end
        h, l, s, r = scores
        (; year=y, location=lrow.id, weeks=length(at_year), harmonic=h, measured=l, postfit_swap=s,
           refitted_profile=r, refit_minus_harmonic=r-h, measured_minus_refit=l-r, refit_minus_swap=r-s,
           saved_score_error=maximum(errors))
    end
    return (; training_ll, results, balance)
end

for (i, f) in enumerate(arm_fits)
    @assert abs(sum(l -> l.training_ll[i], locations) - f.record["selected_fit"]["log_likelihood"]) < 1e-6
end
training_path = joinpath(output, "locations.csv")
written = plain_csv(read(training_path, String))
training_error = maximum(abs(l.training_ll[4] - parse(Float64, row["log_likelihood"]))
                         for (l, row) in zip(locations, written))
@assert training_error < 1e-9
results = sort(vcat(getproperty.(locations, :results)...); by=r -> (r.year, r.location))
baseline_error = maximum(r -> r.saved_score_error, results)
@assert baseline_error < 1e-9
@assert round.(getproperty.(results, :postfit_swap); digits=2) ==
    [-285.47, -208.11, -189.44, -293.90, -458.10, -216.01, -269.96, -300.40]

score_path = joinpath(output, "scores.csv")
open(score_path, "w") do io
    csv(io, keys(first(results))...)
    foreach(r -> csv(io, values(r)...), results)
end
merge!(record, score_inputs.digests, Dict(
    "score_years" => collect(score_years), "score_sha256" => digest(score_path),
    "parameters_sha256" => digest(joinpath(output, "parameters.toml")),
    "maximum_saved_score_error" => baseline_error, "maximum_refit_training_score_error" => training_error,
    "maximum_population_balance_error" => maximum(l -> l.balance, locations),
    "saved_fits" => [Dict("training_record" => f.record, "run_sha256" => f.run_sha256,
                          "parameters_sha256" => f.parameters_sha256) for f in fits],
    "saved_scores_sha256" => collect(digest.(saved_scores)),
    "finished_at_utc" => now(UTC),
))
open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
print(read(score_path, String))
JULIA
"$RSV_JULIA" --startup-file=no --threads=1 --project=environments/pilot-profile "$work/compare.jl" \
  "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" "$SAVED_EARLY" "$OUTPUT"
```

</details>

The command writes `parameters.toml`, `locations.csv`, `scores.csv` and `run.toml`. The run record contains the settings, input and fit digests, start diagnostics and score checks.
