# Four-pair calendar and linear-weather scores at the linear fit’s dispersion

Empirical. After refitting the four-pair calendar at the linear fit’s dispersions, the calendar led in Hokkaido by 11.63 log units. Linear weather led in the other three locations. These were also the winners at the original two-pair calendar’s dispersions. [Previous common-dispersion comparison](2026-12-19_will_four_harmonics_common_dispersion.md)

The sensitivity informs the interpretation of temporal scores in the first M4 freeze checklist item. The experiment uses one alternate pair of training-derived dispersions, Japan NB2 shape `3.7188401909273883` and US beta-binomial PCR concentration `84.04402311493487`, both from the certified zero-lag linear fit. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Configured temporal fits](https://github.com/will-s-hart/rsv-seasonality/pull/432)

## Matched 2017 scores

Log predictive masses are summed over the same 52 complete native weeks per location. Gains are the linear score minus the corresponding calendar score, calculated before rounding.

| Location | Calendar fixed | Calendar refit | Linear | Fixed gain | Refit gain | Refit gain at two-pair dispersion |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | −404.63 | −384.70 | −396.33 | +8.31 | −11.63 | −28.76 |
| Okinawa | −218.64 | −219.89 | −216.52 | +2.12 | +3.37 | +2.72 |
| HHS Region 1 | −229.15 | −225.50 | −215.35 | +13.80 | +10.15 | +12.35 |
| HHS Region 5 | −270.75 | −276.52 | −269.28 | +1.47 | +7.24 | +12.68 |

At the linear fit’s dispersions, linear leads on all four location scores when only the original calendar forecast’s dispersion changes. Updating the calendar’s expected reports increases its Hokkaido score by 19.94 log units. The published free-dispersion continuation from the #496 calendar endpoint gives linear gains of +130.75, +11.51, +51.53 and +21.74 when the fits use their own dispersions. Each experiment covers one forecast origin and one tuning year. The current experiment stops at one alternate shared dispersion pair. [Published two-pair dispersion comparison](https://github.com/will-s-hart/rsv-seasonality/pull/496) · [Free-dispersion continuation](https://github.com/will-s-hart/rsv-seasonality/pull/497)

## Training and checks

Both models use 830 complete weeks in 2013–2016, zero weather lag, the baseline screen, the existing opening-state bounds and the same observation exposures. The calendar uses the original 32 location-specific harmonic coefficients. Its refit also updates the location intercepts, opening susceptible fractions, prehistory and reporting scales. The fixed comparison carries forward the original #493 calendar forecast means and applies the linear fit’s dispersions. The #432 linear fit already uses those dispersions, so its parameters and forecast means serve in both comparisons.

The calendar fit uses the #496 optimiser, seed `20261209`, 24 seeded starts and two warm starts, from the archived #493 and #496 calendar endpoints. The optimiser selects by training likelihood and polishes the best endpoint to the `1e-4` maximum absolute gradient cutoff. The fit is saved before the isolated 2017 outcomes enter scoring. [Original four-pair fit](2026-12-19_will_temporal_four_harmonics.md) · [Common-dispersion refit](2026-12-19_will_four_harmonics_common_dispersion.md)

The refitted calendar’s training log likelihood was −3114.98, up 7.73 from the original fixed forecast at the same dispersions. The #496 warm start attained the best likelihood. Its polished maximum absolute gradient was `2.22e-9`. The best seeded objective was 3.95 log units worse, the best three seeded objectives were within `2.72e-8` of one another, and four of 24 seeded endpoints passed P8 before final polish. The retained linear fit’s training log likelihood was −3333.47 and its replayed maximum absolute gradient with dispersions fixed was `2.82e-7`.

All 48 calendar and 18 linear coordinates passed central finite differences, with maximum absolute discrepancies of `2.54e-6` and `6.20e-6`. The three source objectives and the scored training likelihoods replayed within `1.78e-11` log units. The 208 published linear weekly masses replayed within `6.83e-13`. The end-to-end run finished in about ten minutes and reproduced the selected calendar parameters and all 624 scored weekly masses byte-for-byte. `make check`, `make test-profile`, `make docs`, and `git diff --check` passed.

## Reproduction

Run from the repository root with Julia 1.12.7 and one BLAS thread. Set `RSV_JULIA`, `DEMOGRAPHY_DIR`, `TRAINING_CSV`, `TUNING_CSV` and `REGIONAL_WEATHER` as in the [common-dispersion recipe](2026-12-19_will_four_harmonics_common_dispersion.md#reproduction). Use `SAVED_TEMPORAL` for the #432 temporal directory, including `linear/` and `tuning/weeks.csv`. Use `SAVED_FOUR_PAIRS` for the original #493 four-pair fit and `SAVED_COMMON` for the #496 directory containing `four_pairs/`. Use a fresh scratch directory for `OUTPUT`. The run writes the refitted calendar parameters and start record, paired weekly log masses, and location totals.

```sh
recipe="$(mktemp)"
awk '/^```julia$/ {body=1; next} body && /^function fixed_dispersion_fit\(/ {exit} body {print}' \
  reports/2026-12-19_will_four_harmonics_common_dispersion.md > "$recipe"
awk '/^```julia$/ {body=1; next} body && /^```$/ {exit} body {print}' \
  reports/2026-12-19_will_four_harmonics_linear_dispersion.md >> "$recipe"
OPENBLAS_NUM_THREADS=1 "$RSV_JULIA" --startup-file=no --threads=1 \
  --project=environments/pilot-profile "$recipe" \
  "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" \
  "$SAVED_TEMPORAL" "$SAVED_FOUR_PAIRS" "$SAVED_COMMON" "$OUTPUT"
```

<details>
<summary>Julia recipe</summary>

```julia
dispersion_at(parameters) = (; shape=parameters["japan_nb2_shape"],
                              concentration=parameters["pcr_concentration"])

function coordinates(panel, parameters)
    locals = map(panel) do row
        p = parameters["locations"][row.id]
        history = p["daily_prehistory_fraction"]
        susceptible = p["opening_susceptible_fraction"] / (1 - history * mean_delay(MODEL.recovery))
        [p["log_intercept"], susceptible, log(history), log(p["reporting_scale"])]
    end
    return (; weights=parameters["weights"], locals)
end

function fixed_decoder(panel, dispersion)
    nweights = maximum(row -> maximum(row.weights), panel)
    return z -> (; weights=z[1:nweights],
                   locals=[decode_local(view(z, nweights+4i-3:nweights+4i)) for i in eachindex(panel)],
                   dispersion...)
end

encode_fit(p) = vcat(p.weights, reduce(vcat, encode_local.(p.locals)))

function gradient_check(objective, start)
    gradient = ForwardDiff.gradient(objective, start)
    error = maximum(eachindex(start)) do i
        lo, hi = copy(start), copy(start)
        step = 1e-6
        lo[i] -= step
        hi[i] += step
        finite_difference = (objective(hi) - objective(lo)) / (2step)
        @assert isapprox(gradient[i], finite_difference; atol=1e-5, rtol=1e-5)
        abs(gradient[i] - finite_difference)
    end
    return (; maximum_gradient=maximum(abs, gradient), error)
end

started = now(UTC)
demography, training, tuning, weather, temporal, four, common, output = ARGS
@assert !ispath(output)
linear_path, common_path = joinpath(temporal, "linear"), joinpath(common, "four_pairs")
paths = (four, common_path, linear_path)
calendar, warm_calendar, linear = map(read_pilot_tuning_fit, paths)
linear_config = read_training_fit_configuration(joinpath(ROOT, "configs", "frozen", "linear-temporal.toml"))
check_pilot_tuning_fit(linear_path, linear.fit_record, linear.parameters; expected_config=linear_config)
@assert linear.fit_record["run_configuration_sha256"] == linear_config.sha256
@assert only(pin for pin in calendar.fit_record["saved_fits"] if pin["role"] == "linear") ==
        merge(fit_pin(linear_path), Dict("role" => "linear"))
@assert all(saved -> saved.fit_record["selected_fit"]["converged"], (calendar, warm_calendar, linear))
@assert calendar.fit_record["harmonic_pairs"] == warm_calendar.fit_record["harmonic_pairs"] == 4
dispersion = dispersion_at(linear.parameters)
@assert (dispersion.shape, dispersion.concentration) == (3.7188401909273883, 84.04402311493487)
@assert dispersion_at(warm_calendar.parameters) == (; shape=8.697809862578271, concentration=175.47405256654557)

source_record = calendar.fit_record
config = source_record["run_configuration"]
locations = config["locations"]
@assert config["starts"] == 24 && config["lag_days"] == 0 && config["screen"] == "baseline"
@assert config["japan_law"] == "nb2_offset" && config["pcr_law"] == "beta_binomial"
@assert config["history_max"] == HISTORY_MAX == 0.02
for key in ("locations", "screen", "lag_days", "training_bounds", "demography_sha256", "weather_sha256",
            "weather_mean", "weather_sd", "history_max", "japan_law", "pcr_law", "pcr_background",
            "generation_mass", "recovery_mass", "japan_delay_mass", "us_delay_mass", "daily_waning",
            "daily_importation_fraction", "prehistory_days", "local_lower_bounds", "local_upper_bounds")
    @assert source_record[key] == warm_calendar.fit_record[key] == linear.fit_record[key]
end

training_input = fit_observations(RetainedObservationFiles(demography, training, nothing), "baseline", locations)
raw, reference = build_pilot_panel(training_input, Geo.read_weather(weather), 0, locations)
@assert vec(reference.centre) == source_record["weather_mean"]
@assert vec(reference.scale) == source_record["weather_sd"]
calendar_panel = four_pairs(training_fit_panel(raw, "no_climate"))
linear_panel = training_fit_panel(raw, "linear")
@assert sum(row -> length(row.weeks), calendar_panel) == 830
@assert all(row -> all(obs -> obs["strict_period"] == "train", row.rows), calendar_panel)

endpoint_errors = map((calendar, warm_calendar, linear), (calendar_panel, calendar_panel, linear_panel)) do saved, panel
    check_tuning_training_input(saved.fit_record, training_input.digests)
    p = coordinates(panel, saved.parameters)
    objective = training_objective(panel, (; p..., dispersion_at(saved.parameters)...), true)
    gap = abs(objective - saved.fit_record["selected_fit"]["objective"])
    @assert gap < 1e-6
    gap
end
decode = fixed_decoder(calendar_panel, dispersion)
objective(z) = training_objective(calendar_panel, decode(z), true)
calendar_parameters = coordinates(calendar_panel, calendar.parameters)
fixed_objective = training_objective(calendar_panel, (; calendar_parameters..., dispersion...), true)
constrained_start = encode_fit(coordinates(calendar_panel, warm_calendar.parameters))
calendar_gradient = gradient_check(objective, constrained_start)
linear_decode = fixed_decoder(linear_panel, dispersion)
linear_objective(z) = training_objective(linear_panel, linear_decode(z), true)
linear_start = encode_fit(coordinates(linear_panel, linear.parameters))
linear_gradient = gradient_check(linear_objective, linear_start)
@assert linear_gradient.maximum_gradient <= 1e-4
@assert abs(linear_objective(linear_start) - linear.fit_record["selected_fit"]["objective"]) < 1e-6

rng = Xoshiro(config["seed"])
starts = map(1:config["starts"]) do i
    weights = i == 1 ? zeros(length(calendar_parameters.weights)) : 0.2 .* randn(rng, length(calendar_parameters.weights))
    susceptible = (0.3, 0.6, 0.8)[mod1(i, 3)]
    history = (1e-5, 1e-4, 1e-3)[mod1(i, 3)]
    locals = map(calendar_panel) do row
        nuisance = [log(1.8), susceptible, log(history), -5.0]
        means, _ = fit_expected_reports(row, weights, nuisance, true)
        observed = sum(Geo.is_japan(row.id) ? obs.cases : obs.positives for obs in row.observations)
        nuisance[4] = clamp(nuisance[4] + log(observed / sum(means)), -18, -0.1)
        nuisance
    end
    encode_fit((; weights, locals))
end
append!(starts, (encode_fit(calendar_parameters), constrained_start))
println("Fitting ", length(starts), " starts on 830 training weeks")
flush(stdout)
iterations = config["maximum_iterations"]
best, runs = fit_model(objective, decode, starts; iterations)
@assert best.gradient_maximum <= 1e-4
@assert -best.score <= fixed_objective + 1e-6
selected_start = argmax(run -> runs[run].score, eachindex(runs))
println("Selected start ", selected_start, ", objective ", -best.score, ", maximum gradient ", best.gradient_maximum)

record = copy(source_record)
for key in ("nested_training_objective", "warm_start_used", "published_weeks_maximum_error",
            "published_weeks_sha256", "saved_fits", "scores_sha256", "weeks_sha256",
            "tuning_bounds", "tuning_observations_sha256")
    delete!(record, key)
end
merge!(record, Dict(
    "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
    "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain`)),
    "recipe_sha256" => digest(@__FILE__),
    "julia" => string(VERSION), "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
    "threads" => Threads.nthreads(), "blas_threads" => BLAS.get_num_threads(),
    "started_at_utc" => started, "finished_at_utc" => now(UTC),
    "run_configuration" => merge(config, Dict("fixed_japan_nb2_shape" => dispersion.shape,
                                               "fixed_pcr_concentration" => dispersion.concentration,
                                               "warm_start_used" => true)),
    "seeded_starts" => config["starts"], "starts" => length(runs), "selected_start" => selected_start,
    "fixed_forecast_training_objective" => fixed_objective,
    "calendar_gradient_check" => Dict(string(k) => v for (k, v) in pairs(calendar_gradient)),
    "linear_gradient_check" => Dict(string(k) => v for (k, v) in pairs(linear_gradient)),
    "source_training_objective_maximum_error" => maximum(endpoint_errors),
    "saved_native_calendar" => fit_pin(four), "saved_constrained_calendar" => fit_pin(common_path),
    "saved_linear_anchor" => fit_pin(linear_path),
))
refit_path = joinpath(output, "four_pairs")
mkpath(refit_path)
write_training_fit(refit_path, calendar_panel, best, runs, record)
refit = read_pilot_tuning_fit(refit_path)
@assert dispersion_at(refit.parameters) == dispersion

# Only scoring opens the 2017 outcomes.
files = RetainedObservationFiles(demography, training, tuning)
calendar_tuning, linear_tuning = map((calendar, linear)) do saved
    load_pilot_tuning_fit(files, weather, saved.fit_record, saved.parameters)
end
@assert calendar_tuning.observation_digests == linear_tuning.observation_digests
calendar_full, linear_full = four_pairs(calendar_tuning.panel), linear_tuning.panel
for (train_panel, full_panel) in ((calendar_panel, calendar_full), (linear_panel, linear_full))
    for (train, full) in zip(train_panel, full_panel)
        @assert train.rows == full.rows[1:length(train.rows)]
        @assert train.days == full.days[1:length(train.days)]
        @assert train.features == full.features[:, 1:length(train.days)]
    end
end
for (cal, lin) in zip(calendar_full, linear_full)
    @assert cal.rows == lin.rows && cal.weeks == lin.weeks
end
fixed_parameters = merge(calendar.parameters, Dict("japan_nb2_shape" => dispersion.shape,
                                                   "pcr_concentration" => dispersion.concentration))
scores = (
    tuning_score_rows(calendar_full, fixed_parameters, calendar.fit_record),
    tuning_score_rows(calendar_full, refit.parameters, refit.fit_record),
    tuning_score_rows(linear_full, linear.parameters, linear.fit_record),
)
objectives = (fixed_objective, -best.score, linear.fit_record["selected_fit"]["objective"])
score_error = maximum(check_scores(variant, panel, objective) for (variant, panel, objective) in
                      zip(scores, (calendar_panel, calendar_panel, linear_panel), objectives))
prior_path = joinpath(temporal, "tuning", "weeks.csv")
prior = Dict((r["location_id"], Date(r["week_start"]), Date(r["week_end"])) => parse(Float64, r["log_score"])
             for r in plain_csv(read(prior_path, String)) if r["fit"] == "2")
linear_replay_error = maximum(abs(w.log_score - prior[(w.location_id, w.week_start, w.week_end)])
                              for row in last(scores) for w in row.tuning)
@assert linear_replay_error <= 1e-8
columns = ("calendar_fixed", "calendar_refit", "linear")
weeks_path, scores_path = joinpath(output, "weeks.csv"), joinpath(output, "scores.csv")
open(weeks_path, "w") do io
    csv(io, "fit", "location_id", "week_start", "week_end", "log_score")
    for (role, variants) in zip(columns, scores), row in variants, week in row.tuning
        csv(io, role, values(week)...)
    end
end
open(scores_path, "w") do io
    csv(io, "location_id", "training_weeks", "tuning_weeks", columns..., "fixed_linear_gain", "refit_linear_gain")
    for (fixed, refitted, pinned) in zip(scores...)
        totals = map(row -> sum(w -> w.log_score, row.tuning), (fixed, refitted, pinned))
        csv(io, fixed.location_id, fixed.training_weeks, length(fixed.tuning), totals...,
            totals[3] - totals[1], totals[3] - totals[2])
    end
end
merge!(record, calendar_tuning.observation_digests, Dict(
    "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
    "finished_at_utc" => now(UTC), "four_pair_refit" => fit_pin(refit_path),
    "published_linear_weeks_sha256" => digest(prior_path), "linear_replay_maximum_error" => linear_replay_error,
    "score_training_objective_maximum_error" => score_error,
    "weeks_sha256" => digest(weeks_path), "scores_sha256" => digest(scores_path),
))
open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
print(read(scores_path, String))
```

</details>
