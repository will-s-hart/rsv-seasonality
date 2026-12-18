# Earlier temporal forecasts at common observation dispersion

Empirical. Linear weather led 16 of 20 location-year comparisons with each fit’s own dispersion. It led six at the common harmonic dispersion and seven at the common linear dispersion. Both Japanese locations changed from a linear lead to a harmonic lead in 2017 at both common NB2 shapes and both earlier fitting cutoffs. This sensitivity advances the score interpretation item of the M4 freeze proposal and extends the common-dispersion comparison to earlier forecasts. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411) · [2017 refit comparison](https://github.com/will-s-hart/rsv-seasonality/pull/455)

On the same 52 complete Region 1 weeks in 2016, the model-specific gain was +26.90 after fitting through 2014 and −23.46 after fitting through 2015. Harmonics led at both common PCR concentrations from each fit pair. Region 5 kept its 2017 linear lead under both common concentrations for both earlier cutoffs, consistent with the full-origin fixed-fit and constrained-refit comparisons. [Through-2014 scores](https://github.com/will-s-hart/rsv-seasonality/pull/454) · [Through-2015 scores](https://github.com/will-s-hart/rsv-seasonality/pull/449) · [Full-origin fixed-fit scores](https://github.com/will-s-hart/rsv-seasonality/pull/451)

## Paired gains

Each entry is linear minus harmonic weekly log predictive mass summed over matched complete native weeks. The common-dispersion columns score the saved Japan means and PCR probabilities for both models at one training-estimated NB2 shape or PCR concentration per stream.

| Fitted through | Score year | Location | Weeks | Own dispersion | Common harmonic dispersion | Common linear dispersion |
| ---: | ---: | --- | ---: | ---: | ---: | ---: |
| 2014 | 2015 | Hokkaido | 51 | +107.55 | +54.42 | +16.46 |
| 2014 | 2015 | Okinawa | 51 | -20.36 | -80.04 | -29.67 |
| 2014 | 2015 | HHS Region 1 | 51 | +2.11 | -32.55 | -7.29 |
| 2014 | 2015 | HHS Region 5 | 51 | +63.99 | -94.30 | -10.19 |
| 2014 | 2016 | Hokkaido | 51 | +180.67 | +3.82 | +0.63 |
| 2014 | 2016 | Okinawa | 51 | -19.79 | -88.40 | -33.12 |
| 2014 | 2016 | HHS Region 1 | 52 | +26.90 | -145.46 | -39.22 |
| 2014 | 2016 | HHS Region 5 | 52 | +411.25 | +66.31 | +25.03 |
| 2014 | 2017 | Hokkaido | 52 | +406.00 | -329.26 | -108.95 |
| 2014 | 2017 | Okinawa | 52 | +25.59 | -88.90 | -21.92 |
| 2014 | 2017 | HHS Region 1 | 52 | +350.89 | -93.75 | -5.56 |
| 2014 | 2017 | HHS Region 5 | 52 | +435.65 | +136.79 | +38.93 |
| 2015 | 2016 | Hokkaido | 51 | +8.26 | -48.98 | -19.58 |
| 2015 | 2016 | Okinawa | 51 | -13.59 | -29.92 | -15.59 |
| 2015 | 2016 | HHS Region 1 | 52 | -23.46 | -68.04 | -34.67 |
| 2015 | 2016 | HHS Region 5 | 52 | +50.33 | +11.61 | +12.49 |
| 2015 | 2017 | Hokkaido | 52 | +212.76 | -44.16 | -18.85 |
| 2015 | 2017 | Okinawa | 52 | +10.52 | -10.39 | -1.05 |
| 2015 | 2017 | HHS Region 1 | 52 | +78.11 | -11.85 | +3.00 |
| 2015 | 2017 | HHS Region 5 | 52 | +54.33 | +18.96 | +17.65 |

| Fitted through | Harmonic NB2 shape | Linear NB2 shape | Harmonic PCR concentration | Linear PCR concentration |
| ---: | ---: | ---: | ---: | ---: |
| 2014 | 19.428 | 4.430 | 1,164.453 | 147.102 |
| 2015 | 11.689 | 4.151 | 283.096 | 117.463 |

The calculation covers 1,032 combinations of location, native week and training cutoff. All four selected fits passed the `1e-4` training gradient criterion. The regenerated through-2015 pair reproduced the eight gains reported in #449 to two decimals and their selected gradients to three significant figures. Scoring at each fit’s own dispersion reproduced all 40 saved or regenerated location-year totals within `1.14e-13` log units. The calculation also reproduced the saved training likelihoods and checked each location-year against its complete native calendar.

The two earlier origins each use the observation dispersions they estimated on their own training window as anchors. The shared-dispersion calculation tests sensitivity of the existing predictive distributions. The trajectories, reporting scales and weather reference reflect how each model was originally fitted. The constrained fits in #455 illustrate how the ranking can move when the trajectories are fitted again at the common dispersion. The freeze proposal uses model-specific dispersion for its full predictive comparison. [Constrained refits](https://github.com/will-s-hart/rsv-seasonality/pull/455) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

## Reproduction

Use Julia 1.12.6 and the pinned fitting environment at `2ee79597d10a3901b53b09f2c3a7ca3cd588ff4e`. Set `DEMOGRAPHY` and `WEATHER` to the staged daily inputs, and `TRAINING` and `TUNING` to the isolated 2013–2016 and 2017 all-location baseline exports. Use the through-2014 `no_climate/`, `linear/` and `scores/` outputs from #454 as `FIT_2014`. Set `WORK` to a new directory. The next command reproduces the through-2015 fits from #449. [Input setup](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [Through-2014 fit and score command](2026-12-17_will_temporal_scores_through_2014.md#reproduction) · [Through-2015 recipe](2026-12-17_will_early_temporal_score_sensitivity.md#reproduction)

<details>
<summary>Fit through 2015 and rescore both origins</summary>

```sh
set -eu
mkdir "$WORK"
export OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02
unset RSV_EARLY_TEMPORAL_SMOKE
awk '/^cat > .*<<.JULIA./ { body=1; next } body && /^JULIA$/ { exit } body { print }' \
  reports/2026-12-17_will_early_temporal_score_sensitivity.md > "$WORK/fit-2015.jl"
julia --startup-file=no --threads=1 --project=environments/pilot-profile "$WORK/fit-2015.jl" \
  "$DEMOGRAPHY" "$TRAINING" "$WEATHER" "$WORK/fit-2015"
julia --startup-file=no --threads=1 --project=environments/pilot-profile "$WORK/fit-2015.jl" \
  "$DEMOGRAPHY" "$TRAINING" "$WEATHER" "$WORK/fit-2015" "$TUNING"
julia --startup-file=no --threads=1 --project=environments/pilot-profile - \
  "$DEMOGRAPHY" "$TRAINING" "$TUNING" "$WEATHER" "$FIT_2014" \
  "$WORK/fit-2015" "$WORK/scores" <<'JULIA'
include(joinpath(pwd(), "scripts", "pilot_tuning_score.jl"))
BLAS.set_num_threads(1)
started = now(UTC)

demography, training, tuning, weather_path, fit_2014, fit_2015, output = ARGS
@assert !ispath(output)
variants = ("no_climate", "linear")
inputs = fit_observations(RetainedObservationFiles(demography, training, tuning),
                          "baseline", IDS; tuning=true)
weather = Geo.read_weather(weather_path)
base_panel, _ = build_pilot_panel(inputs, weather, 0, IDS; tuning=true)

function score_origin(origin, fit_dir)
    cutoff = Date(origin, 12, 31)
    train_days = Date(2013, 1, 1):Day(1):cutoff
    reference = reduce(hcat, [Geo.weather_matrix(weather[id], train_days) for id in IDS])
    centre = mean(reference; dims=2)
    scale = std(reference; dims=2, corrected=false)
    panel = map(base_panel) do row
        standardised_weather = (Geo.weather_matrix(weather[row.id], row.days) .- centre) ./ scale
        (; row..., standardised_weather)
    end
    fits = map(variants) do variant
        run_path = joinpath(fit_dir, variant, "run.toml")
        params_path = joinpath(fit_dir, variant, "parameters.toml")
        record, params = TOML.parsefile.((run_path, params_path))
        training_pin = haskey(record, "source_observations_sha256") ?
            record["source_observations_sha256"] : record["training_observations_sha256"]
        @assert training_pin == inputs.digests["training_observations_sha256"]
        @assert record["variant"] == variant && record["training_only"] && !record["synthetic"]
        @assert record["training_bounds"] == string.([first(train_days), cutoff])
        @assert record["weather_mean"] == vec(centre) && record["weather_sd"] == vec(scale)
        @assert record["weather_sha256"] == Geo.REGIONAL_SHA
        @assert record["japan_law"] == "nb2_offset" && record["pcr_law"] == "beta_binomial"
        @assert record["history_max"] == HISTORY_MAX && record["screen"] == "baseline" && record["lag_days"] == 0
        @assert all(row -> record["demography_sha256"][row.id] == row.demography_sha256, panel)
        @assert record["selected_fit"]["gradient_maximum"] <= 1e-4
        dispersion = (; shape=params["japan_nb2_shape"], concentration=params["pcr_concentration"])
        (; record, params, dispersion, run_sha256=digest(run_path), parameters_sha256=digest(params_path))
    end
    fit_panels = map(variant -> training_fit_panel(panel, variant), variants)
    masses = map(fit_panels, fits) do model_panel, fit
        map(model_panel) do row
            prediction = fixed_fit_predictions(row, fit.params, fit.record)
            @assert population_balance_error(prediction.trajectory, row.demo) < 1e-10
            map(fits) do anchor
                exact_training_mass.(row.observations, prediction.means, Ref(anchor.dispersion))
            end
        end
    end
    for i in eachindex(fits)
        actual_training_ll = sum(zip(panel, masses[i])) do (row, dispersion_masses)
            sum(m for (r, m) in zip(row.rows, dispersion_masses[i]) if Date(r["week_end"]) <= cutoff)
        end
        @assert abs(actual_training_ll - fits[i].record["selected_fit"]["log_likelihood"]) < 1e-6
    end
    results = map(Iterators.product(eachindex(panel), origin+1:2017)) do (i, year)
        row = panel[i]
        from, through = Date(year, 1, 1), Date(year, 12, 31)
        indices = findall(r -> from <= Date(r["week_start"]) <= Date(r["week_end"]) <= through, row.rows)
        keys = [(Date(r["week_start"]), Date(r["week_end"])) for r in row.rows[indices]]
        first_start = from + Day(mod(Dates.value(Geo.opening(row.id) - from), 7))
        @assert keys == [(start, start + Day(6)) for start in first_start:Week(1):(through-Day(6))]
        harmonic = map(m -> sum(m[indices]), masses[1][i])
        linear = map(m -> sum(m[indices]), masses[2][i])
        @assert all(isfinite, (harmonic..., linear...))
        (; origin, year, region=row.id, weeks=length(keys),
           harmonic_at_harmonic=harmonic[1], linear_at_harmonic=linear[1],
           harmonic_at_linear=harmonic[2], linear_at_linear=linear[2],
           own_gain=linear[2]-harmonic[1], common_harmonic_gain=linear[1]-harmonic[1],
           common_linear_gain=linear[2]-harmonic[2])
    end
    fit_records = [Dict("model" => fit.record["variant"], "run_sha256" => fit.run_sha256,
                        "parameters_sha256" => fit.parameters_sha256,
                        "japan_nb2_shape" => fit.dispersion.shape,
                        "pcr_concentration" => fit.dispersion.concentration,
                        "training_record" => fit.record) for fit in fits]
    return (; results, fit_records)
end

origin_2014 = score_origin(2014, fit_2014)
origin_2015 = score_origin(2015, fit_2015)
reference_2014 = joinpath(fit_2014, "scores", "locations.csv")
references_2015 = [joinpath(fit_2015, "locations.csv"), joinpath(fit_2015, "score-2017", "locations.csv")]
maximum_score_error = 0.0
for prior in plain_csv(read(reference_2014, String))
    row = only(r for r in origin_2014.results if r.region == prior["location"] && r.year == parse(Int, prior["year"]))
    @assert row.weeks == parse(Int, prior["score_weeks"])
    global maximum_score_error = max(maximum_score_error,
        abs(row.harmonic_at_harmonic - parse(Float64, prior["harmonic_score"])),
        abs(row.linear_at_linear - parse(Float64, prior["linear_score"])))
end
for (year, path) in zip(2016:2017, references_2015), prior in plain_csv(read(path, String))
    row = only(r for r in origin_2015.results if r.region == prior["location"] && r.year == year)
    @assert row.weeks == parse(Int, prior["score_weeks"])
    own_score = prior["model"] == "linear" ? row.linear_at_linear : row.harmonic_at_harmonic
    global maximum_score_error = max(maximum_score_error, abs(own_score - parse(Float64, prior["score"])))
end
@assert maximum_score_error < 1e-9

mkdir(output)
score_path = joinpath(output, "scores.csv")
results = vcat(vec(origin_2014.results), vec(origin_2015.results))
open(score_path, "w") do io
    csv(io, keys(first(results))...)
    for row in results
        csv(io, values(row)...)
    end
end
run = Dict("commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
           "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
           "environment_sha256" => digest(joinpath(ROOT, "environments", "pilot-profile", "Manifest.toml")),
           "julia" => string(VERSION), "blas_threads" => BLAS.get_num_threads(), "synthetic" => false,
           "started_at_utc" => started, "finished_at_utc" => now(UTC),
           "observation_exports" => inputs.digests, "weather_sha256" => Geo.REGIONAL_SHA,
           "fits_through_2014" => origin_2014.fit_records, "fits_through_2015" => origin_2015.fit_records,
           "prior_score_sha256" => digest.([reference_2014; references_2015]),
           "maximum_prior_score_error" => maximum_score_error, "score_sha256" => digest(score_path))
open(io -> TOML.print(io, run; sorted=true), joinpath(output, "run.toml"), "w")
JULIA
```

</details>

The command writes `scores.csv` and `run.toml` with input and fit digests, the seeded fit diagnostics and the score digest. The score CSV SHA-256 is `6a93b6cbfeb0d160c826280df529266bfa99a13219b6884eee0877d3bfe5c562`. The comparison uses separate pre-freeze training and tuning observation exports and ends at 2017.
