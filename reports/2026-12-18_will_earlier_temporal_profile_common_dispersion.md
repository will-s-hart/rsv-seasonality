# Earlier seasonal-profile forecasts at common observation dispersion

Empirical. With its own fitted dispersion, the refitted seasonal profile led harmonics in six of eight location-years. It led only in Okinawa in 2017 at either common dispersion, by +7.98 log units at the harmonic dispersion and +7.01 at the measured-linear dispersion. Measured versus refitted weather kept all eight ordering signs at both common values. The refitted profile led measured weather in HHS Region 1 in 2016 and Okinawa in 2017. This sensitivity informs the interpretation of paired temporal scores in the first M4 freeze checklist item. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Original forecasts](2026-12-18_will_earlier_temporal_seasonal_profile_refit.md)

## Paired gains

This fixed-forecast sensitivity uses the same proper log score for each resulting predictive distribution, summing the production weekly log predictive masses over 414 matched complete native location-weeks. Each shared setting applies one sentinel-offset NB2 shape in Japan and one reported-test beta-binomial concentration in the US. The NB2 shapes were 11.689 for harmonics and 4.151 for measured linear. The respective PCR concentrations were 283.096 and 117.463. Both pairs come from fits through 2015. Signs use unrounded scores. [Earlier common-dispersion comparison](2026-12-18_will_earlier_temporal_common_dispersion.md)

| Year | Location | Weeks | Refit − harmonic, own | Common harmonic | Common measured | Measured − refit, own | Common harmonic | Common measured |
| ---: | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 2016 | Hokkaido | 51 | +2.41 | −62.98 | −25.08 | +5.85 | +14.00 | +5.50 |
| 2016 | Okinawa | 51 | −14.59 | −33.26 | −16.51 | +1.00 | +3.34 | +0.92 |
| 2016 | HHS Region 1 | 52 | −11.57 | −41.83 | −21.34 | −11.89 | −26.21 | −13.33 |
| 2016 | HHS Region 5 | 52 | +28.16 | −22.00 | −7.88 | +22.17 | +33.60 | +20.38 |
| 2017 | Hokkaido | 52 | +174.20 | −130.64 | −55.41 | +38.56 | +86.48 | +36.56 |
| 2017 | Okinawa | 52 | +18.60 | +7.98 | +7.01 | −8.08 | −18.37 | −8.06 |
| 2017 | HHS Region 1 | 52 | +55.59 | −42.45 | −14.85 | +22.52 | +30.61 | +17.85 |
| 2017 | HHS Region 5 | 52 | +28.07 | −20.08 | −6.96 | +26.26 | +39.04 | +24.61 |

Harmonics led the refitted profile in both years in Hokkaido and HHS Region 5 at either common dispersion. In Region 5, measured linear still led harmonics in both years, as in #461. In Okinawa in 2017, harmonics led measured linear at both common shapes. The forecast-only profile trailed harmonics by 0.05 at the harmonic shape and led by 3.58 at the measured-linear shape. The refitted profile led harmonics at both shapes there. [Measured and harmonic comparison](https://github.com/will-s-hart/rsv-seasonality/pull/461)

The four forecasts come from one origin and one repeated seasonal weather profile. The forecast-only profile replaces weather from 1 January 2016. The refitted profile uses it from the native opening days. All four arms keep their saved means or PCR probabilities, trajectories and carried states while the dispersion changes in the score. The contrasts involving the refit therefore still include the differences in fitted parameters and daily trajectories that arose during training. The interpretation is conditional on these two dispersion anchors and this training origin. [Profile construction and refit](2026-12-18_will_earlier_temporal_seasonal_profile_refit.md) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

<details>
<summary>Four forecast totals at each common dispersion</summary>

| Year | Location | Common dispersion | Harmonics | Measured linear | Forecast-only profile | Refitted profile |
| ---: | --- | --- | ---: | ---: | ---: | ---: |
| 2016 | Hokkaido | Harmonic | −289.26 | −338.24 | −349.68 | −352.25 |
| 2016 | Hokkaido | Measured linear | −261.42 | −281.00 | −285.47 | −286.50 |
| 2016 | Okinawa | Harmonic | −192.89 | −222.80 | −227.07 | −226.14 |
| 2016 | Okinawa | Measured linear | −190.89 | −206.48 | −208.11 | −207.40 |
| 2016 | HHS Region 1 | Harmonic | −167.50 | −235.54 | −233.23 | −209.33 |
| 2016 | HHS Region 1 | Measured linear | −156.30 | −190.96 | −189.44 | −177.63 |
| 2016 | HHS Region 5 | Harmonic | −332.04 | −320.43 | −340.66 | −354.03 |
| 2016 | HHS Region 5 | Measured linear | −294.20 | −281.71 | −293.90 | −302.08 |
| 2017 | Hokkaido | Harmonic | −654.67 | −698.83 | −738.45 | −785.31 |
| 2017 | Hokkaido | Measured linear | −423.06 | −441.91 | −458.10 | −478.47 |
| 2017 | Okinawa | Harmonic | −231.17 | −241.56 | −231.22 | −223.19 |
| 2017 | Okinawa | Measured linear | −219.60 | −220.65 | −216.01 | −212.59 |
| 2017 | HHS Region 1 | Harmonic | −331.17 | −343.02 | −374.83 | −373.63 |
| 2017 | HHS Region 1 | Measured linear | −256.06 | −253.06 | −269.96 | −270.91 |
| 2017 | HHS Region 5 | Harmonic | −336.98 | −318.02 | −347.60 | −357.06 |
| 2017 | HHS Region 5 | Measured linear | −300.31 | −282.65 | −300.40 | −307.26 |

</details>

## Checks

The replay matched all 32 cached #484 totals exactly across 414 matched location-weeks at the original dispersions. Week-start and week-end dates matched both the native schedule and the day ranges integrated for scoring. The measured and harmonic common-dispersion totals matched the 32 scores in #461 for fits through 2015 within `4.55e-12` log units. The maximum relative population-balance error was `2.36e-14`. Measured and forecast-only daily reports matched through 2015. At the unchanged dispersion anchors, the replay reproduced the corresponding own-dispersion totals exactly.

## Reproduction

Run from the repository root with Julia 1.12.7 and the pinned profile environment from #484. Use the same pinned `DEMOGRAPHY_DIR` and `REGIONAL_WEATHER`, and the isolated baseline `TRAINING_CSV` and `TUNING_CSV` exports for 2013–2016 and 2017. Set `SAVED_EARLY` to #461’s through-2015 directory containing the harmonic and measured-linear fits. Set `REFITTED_PROFILE` to #484’s output directory containing `parameters.toml`, `run.toml` and `scores.csv`. Set `OUTPUT` to a fresh scratch path and `RSV_JULIA` to the Julia executable. The replay uses saved parameters for every forecast. [Input references](2026-12-18_will_earlier_temporal_weather_anomalies.md#reproduction) · [Generate the cached profile fit and reference totals](2026-12-18_will_earlier_temporal_seasonal_profile_refit.md#reproduction)

<details>
<summary>Reconstruct and rescore the fixed forecasts</summary>

```sh
set -eu
export OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02
work="$(mktemp -d)"
cat > "$work/score_profiles.jl" <<'JULIA'
include(joinpath(pwd(), "scripts", "pilot_tuning_score.jl"))
BLAS.set_num_threads(1)

demography, training, tuning, weather_path, saved, profile_fit, output = ARGS
@assert !ispath(output)
started = now(UTC)
fit_period = Date(2013, 1, 1):Day(1):Date(2015, 12, 31)
score_years = 2016:2017
models = (:harmonic, :measured, :postfit_swap, :refitted_profile)
variants = ("no_climate", "linear")
weather = Geo.read_weather(weather_path)
measured = reduce(hcat, [Geo.weather_matrix(weather[id], fit_period) for id in IDS])
centre, scale = mean(measured; dims=2), std(measured; dims=2, corrected=false)
files = RetainedObservationFiles(demography, training, tuning)
inputs = fit_observations(files, "baseline", IDS; tuning=true)
base_panel, _ = build_pilot_panel(inputs, weather, 0, IDS; tuning=true)
panel = map(base_panel) do row
    standardised_weather = (Geo.weather_matrix(weather[row.id], row.days) .- centre) ./ scale
    (; row..., standardised_weather)
end

function read_fit(directory, variant)
    run_path, params_path = joinpath.(Ref(directory), ("run.toml", "parameters.toml"))
    record, params = TOML.parsefile.((run_path, params_path))
    @assert record["training_only"] && !record["synthetic"] && record["variant"] == variant
    @assert record["locations"] == collect(IDS)
    @assert record["training_bounds"] == string.([first(fit_period), last(fit_period)])
    @assert record["source_observations_sha256"] == inputs.digests["training_observations_sha256"]
    @assert record["weather_mean"] == vec(centre) && record["weather_sd"] == vec(scale)
    @assert record["weather_sha256"] == Geo.REGIONAL_SHA && record["lag_days"] == 0
    @assert all(row -> record["demography_sha256"][row.id] == row.demography_sha256, panel)
    @assert record["history_max"] == HISTORY_MAX == 0.02 && record["screen"] == "baseline"
    @assert record["japan_law"] == "nb2_offset" && record["pcr_law"] == "beta_binomial"
    @assert record["selected_fit"]["converged"] && record["selected_fit"]["gradient_maximum"] <= 1e-4
    dispersion = (; shape=params["japan_nb2_shape"], concentration=params["pcr_concentration"])
    return (; record, params, dispersion, run_sha256=digest(run_path), parameters_sha256=digest(params_path))
end

harmonic_fit = read_fit(joinpath(saved, "no_climate"), "no_climate")
measured_fit = read_fit(joinpath(saved, "linear"), "linear")
refitted = read_fit(profile_fit, "linear")
@assert refitted.record["parameters_sha256"] == refitted.parameters_sha256
@assert refitted.record["tuning_observations_sha256"] == inputs.digests["tuning_observations_sha256"]
fits = (harmonic_fit, measured_fit, measured_fit, refitted)
own = map(f -> f.dispersion, fits)
common_harmonic = ntuple(_ -> harmonic_fit.dispersion, length(models))
common_measured = ntuple(_ -> measured_fit.dispersion, length(models))
dispersion_sets = (; own, common_harmonic, common_measured)

function calendar_profile(id)
    standardised = (Geo.weather_matrix(weather[id], fit_period) .- centre) ./ scale
    columns = Dict(date => i for (i, date) in enumerate(fit_period))
    profile = Dict((month(date), day(date)) => vec(mean(
        standardised[:, [columns[Date(y, month(date), day(date))] for y in 2013:2015]]; dims=2))
        for date in Date(2015, 1, 1):Day(1):Date(2015, 12, 31))
    profile[(2, 29)] = (profile[(2, 28)] + profile[(3, 1)]) / 2
    return profile
end

function complete_weeks(row, y)
    first_day, last_day = Date(y, 1, 1), Date(y, 12, 31)
    first_start = first_day + Day(mod(Dates.value(Geo.opening(row.id) - first_day), 7))
    keys = [(Date(r["week_start"]), Date(r["week_end"])) for r in row.rows]
    at_year = findall(k -> first_day <= first(k) <= last(k) <= last_day, keys)
    @assert keys[at_year] == [(d, d + Day(6)) for d in first_start:Week(1):(last_day - Day(6))]
    @assert keys[at_year] == [(row.days[first(w)], row.days[last(w)]) for w in row.weeks[at_year]]
    return at_year
end

previous_path = joinpath(profile_fit, "scores.csv")
@assert digest(previous_path) == refitted.record["score_sha256"]
previous = plain_csv(read(previous_path, String))
expected_keys = Set((string(y), id) for y in score_years for id in IDS)
@assert length(previous) == length(expected_keys)
@assert Set((r["year"], r["location"]) for r in previous) == expected_keys

harmonic, measured_linear = map(variant -> training_fit_panel(panel, variant), variants)
locations = map(harmonic, measured_linear) do hrow, lrow
    @assert hrow.id == lrow.id && hrow.rows == lrow.rows && hrow.weeks == lrow.weeks
    profile = calendar_profile(lrow.id)
    repeated_features = reduce(hcat, [profile[(month(d), day(d))] for d in lrow.days])
    last_training = findlast(<=(last(fit_period)), lrow.days)
    forecast_features = hcat(lrow.features[:, 1:last_training], repeated_features[:, last_training+1:end])
    forecast_profile = (; lrow..., features=forecast_features)
    trained_profile = (; lrow..., features=repeated_features)
    arms = (hrow, lrow, forecast_profile, trained_profile)
    predictions = map((r, f) -> fixed_fit_predictions(r, f.params, f.record), arms, fits)
    @assert predictions[2].daily[1:last_training] == predictions[3].daily[1:last_training]
    balance = maximum(population_balance_error(p.trajectory, r.demo) for (p, r) in zip(predictions, arms))
    @assert balance < 1e-10

    results = map(score_years) do y
        at_year = complete_weeks(lrow, y)
        observations = lrow.observations[at_year]
        means = map(p -> p.means[at_year], predictions)
        @assert all(m -> all(isfinite, m), means)
        function score(dispersions)
            return map((m, d) -> sum(exact_training_mass.(observations, m, Ref(d))), means, dispersions)
        end
        own_scores, harmonic_scores, measured_scores = map(score, values(dispersion_sets))
        @assert all(scores -> all(isfinite, scores), (own_scores, harmonic_scores, measured_scores))
        @assert own_scores[1] == harmonic_scores[1] && own_scores[2:3] == measured_scores[2:3]
        baseline = only(r for r in previous if r["year"] == string(y) && r["location"] == lrow.id)
        @assert length(at_year) == parse(Int, baseline["weeks"])
        baseline_error = maximum(abs(s - parse(Float64, baseline[string(model)]))
                                 for (s, model) in zip(own_scores, models))
        @assert baseline_error < 1e-9
        (; year=y, location=lrow.id, weeks=length(at_year), baseline_error,
           scores=(own_scores, harmonic_scores, measured_scores))
    end
    return (; results, balance)
end

results = sort(vcat(getproperty.(locations, :results)...); by=r -> (r.year, r.location))
score_path = joinpath(mkdir(output), "scores.csv")
open(score_path, "w") do io
    csv(io, "year", "location", "weeks", "dispersion", models...,
        "refit_minus_harmonic", "measured_minus_refit")
    for r in results
        for (setting, scores) in zip(keys(dispersion_sets), r.scores)
            csv(io, r.year, r.location, r.weeks, setting, scores...,
                scores[4] - scores[1], scores[2] - scores[4])
        end
    end
end

record = merge(inputs.digests, Dict(
    "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
    "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
    "analysis_sha256" => digest(@__FILE__),
    "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
    "julia" => string(VERSION), "threads" => Threads.nthreads(), "blas_threads" => BLAS.get_num_threads(),
    "started_at_utc" => started, "finished_at_utc" => now(UTC), "synthetic" => false,
    "models" => collect(string.(models)), "score_years" => collect(score_years), "refits" => 0,
    "forecast_only_profile_start" => string(Date(first(score_years), 1, 1)),
    "refitted_profile_start" => "Native opening day in each location",
    "profile_weather" => "Per-location 2013–2015 calendar-day means on measured training scales",
    "leap_day" => "Mean of the February 28 and March 1 profiles",
    "matched_weeks" => sum(r -> r.weeks, results),
    "maximum_own_dispersion_score_error" => maximum(r -> r.baseline_error, results),
    "maximum_population_balance_error" => maximum(l -> l.balance, locations),
    "profile_reference_scores_sha256" => digest(previous_path), "scores_sha256" => digest(score_path),
    "fits" => Dict(label => Dict("record" => fit.record, "run_sha256" => fit.run_sha256,
                                "parameters_sha256" => fit.parameters_sha256,
                                "nb2_shape" => fit.dispersion.shape, "pcr_concentration" => fit.dispersion.concentration)
                   for (label, fit) in zip(("harmonic", "measured", "refitted_profile"), (fits[1], fits[2], fits[4]))),
))
open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
print(read(score_path, String))
JULIA
"$RSV_JULIA" --startup-file=no --threads=1 --project=environments/pilot-profile "$work/score_profiles.jl" \
  "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" \
  "$SAVED_EARLY" "$REFITTED_PROFILE" "$OUTPUT"
```

</details>

The replay writes `scores.csv` and `run.toml`. The score table records each forecast total and paired gain at its own and both common dispersions. The run record includes the fitted dispersion anchors, input and fit digests, settings, and replay checks.
