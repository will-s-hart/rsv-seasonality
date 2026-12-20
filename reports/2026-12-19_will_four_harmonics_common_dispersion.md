# Four-pair calendar and linear-weather scores at common dispersion

Empirical. At the shared training-derived dispersion, four-pair harmonics led in Okinawa and HHS Region 5 when the saved forecast means were held fixed. After both refits, four-pair harmonics led in Hokkaido by 28.76 log units, and linear weather led in the other three locations. Each comparison used the same 52 complete 2017 weeks per location.

This sensitivity informs the interpretation of the temporal scores in the first M4 freeze checklist item. It uses one common pair of observation dispersions chosen before scoring. The anchor is the training-estimated Japan NB2 shape of `8.697809862578271` and US beta-binomial PCR concentration of `175.47405256654557` from the original two-pair harmonic fit. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Original temporal fits](https://github.com/will-s-hart/rsv-seasonality/pull/432)

## Matched 2017 scores

The model-specific scores use each fit’s training-estimated dispersion. The common fixed-forecast scores apply the anchor to the original expected reports. The common refit scores use newly estimated expected reports with both dispersions held at the anchor. Each gain is linear weather minus four-pair harmonics in summed log predictive mass on complete native weeks.

| Location | Weeks | Four-pair model-specific | Linear model-specific | Four-pair common fixed | Linear common fixed | Four-pair common refit | Linear common refit |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | 52 | -575.42 | -396.33 | -552.16 | -536.99 | -513.50 | -542.27 |
| Okinawa | 52 | -225.18 | -216.52 | -223.76 | -224.24 | -226.92 | -224.20 |
| HHS Region 1 | 52 | -257.92 | -215.35 | -262.57 | -250.28 | -262.86 | -250.51 |
| HHS Region 5 | 52 | -272.36 | -269.28 | -273.43 | -274.74 | -289.22 | -276.54 |

| Location | Model-specific gain | Common fixed-forecast gain | Common refit gain |
| --- | ---: | ---: | ---: |
| Hokkaido | +179.10 | +15.17 | -28.76 |
| Okinawa | +8.66 | -0.49 | +2.72 |
| HHS Region 1 | +42.56 | +12.29 | +12.35 |
| HHS Region 5 | +3.08 | -1.31 | +12.68 |

The earlier two-pair calendar analysis held one observation family’s dispersion fixed at a time. [Four-pair comparison](2026-12-19_will_temporal_four_harmonics.md) · [Earlier common-dispersion comparison](2026-12-18_will_temporal_constrained_dispersion.md)

## Training and checks

The refits use the same 830 complete 2013–2016 training weeks, baseline screens, zero-day weather lag, training scaling, Japan sentinel-site offsets, US reported-test conditioning and daily renewal dynamics as the saved fits. Four-pair harmonics estimate 32 coefficients, eight per location. Linear weather estimates two shared coefficients from observed temperature and specific humidity. Both estimate the four location-specific parameters for the intercept, opening susceptible fraction, prehistory and reporting scale. The Japan and US observation dispersions stay fixed in both refits. The 2017 observations enter the score calculations.

The optimiser uses seed `20261209`, 24 starts for four-pair harmonics and eight for linear weather, with the original 1,000-iteration initial budget and P8 gradient cutoff of `1e-4`. If the selected seeded endpoint misses the cutoff or does worse on training than the saved forecast at common dispersion, the recipe also optimises from that saved endpoint. Selection depends on the training objective and a gradient check among numerically tied fits.

| Constrained model | Training log likelihood | Selected maximum absolute gradient | Seeded endpoints at or below cutoff | Best three objective spread |
| --- | ---: | ---: | ---: | ---: |
| Four-pair harmonics | −3037.91 | `8.51e-5` | 5 of 24 | 12.45 |
| Linear weather | −3437.49 | `1.15e-8` | 0 of 8 | `3.69e-7` |

Both selected fits pass P8. The fitter's final polish qualified the selected linear endpoint after the eight initial endpoints missed the cutoff. The refits used the seeded starts.

The constrained four-pair fit reached a training log likelihood 7.91 log units higher than the saved unrestricted four-pair fit. Both fits use the same training weeks and the constrained parameter space is a subset of the unrestricted one. The improvement therefore identifies a difference in the attained optimiser endpoints. The fixed-forecast comparison isolates the effect of changing the dispersion of the saved forecasts. The refit comparison also reflects the changes in the fitted trajectories and the selected endpoints.

The saved and refitted training objectives replayed within `1.8e-11` log units. All 416 saved native weekly scores replayed exactly. Reaggregating all 1,248 weekly scores reproduced the location totals and gains exactly. The finite-difference checks met the `1e-5` absolute or relative tolerance in all free coordinates. The run records include the objective at the exact saved parameters and at the encoded warm start. The bounded transform moves the four-pair Region 1 intercept by `1.74e-8`, changing the warm-start objective by `1.17e-6`.

The comparison covers one forecast origin, one anchor and two constrained refits. The scores describe model rankings on these 2017 weeks and inform the interpretation of the model-specific scores in the M4 proposal. [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

## Reproduction

Run from the repository root with Julia 1.12.7 and one BLAS thread. Set `RSV_JULIA` to the executable and `DEMOGRAPHY_DIR`, `TRAINING_CSV`, `TUNING_CSV` and `REGIONAL_WEATHER` to the staged all-location inputs with separate 2013–2016 and 2017 observation exports. `SAVED_TEMPORAL` is the #432 temporal fit directory containing `harmonic/` and `linear/`. `SAVED_FOUR_PAIRS` is the output directory from the four-pair recipe, including its `weeks.csv`. Set `OUTPUT` to a new scratch directory. The recipe writes both refits, their run records, the paired per-week masses and the location totals. [Four-pair recipe](2026-12-19_will_temporal_four_harmonics.md#reproduction)

```sh
recipe="$(mktemp)"
awk '/^```julia$/ {body=1; next} body && /^```$/ {exit} body {print}' \
  reports/2026-12-19_will_four_harmonics_common_dispersion.md > "$recipe"
OPENBLAS_NUM_THREADS=1 "$RSV_JULIA" --startup-file=no --threads=1 \
  --project=environments/pilot-profile "$recipe" \
  "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" \
  "$SAVED_TEMPORAL" "$SAVED_FOUR_PAIRS" "$OUTPUT"
```

<details>
<summary>Julia recipe</summary>

```julia
include(joinpath(pwd(), "scripts", "pilot_tuning_score.jl"))
BLAS.set_num_threads(1)

function four_pairs(panel)
    map(enumerate(panel)) do (i, row)
        phase = [2π * Dates.value(day - SEASONAL_ORIGIN) / 365.25 for day in row.days]
        extra = permutedims(hcat(sin.(3 .* phase), cos.(3 .* phase), sin.(4 .* phase), cos.(4 .* phase)))
        (; row..., features=vcat(row.features, extra), weights=(8i - 7):8i)
    end
end

fit_pin(path) = Dict("run_sha256" => digest(joinpath(path, "run.toml")),
                     "parameters_sha256" => digest(joinpath(path, "parameters.toml")))

function native_week_keys(id)
    first_week = Geo.is_japan(id) ? Date(2017, 1, 2) : Date(2017, 1, 1)
    return [(id, start, start + Day(6)) for start in first_week:Week(1):first_week+Week(51)]
end

function check_scores(scores, panel, objective)
    for (row, train) in zip(scores, panel)
        @assert [(w.location_id, w.week_start, w.week_end) for w in row.tuning] == native_week_keys(train.id)
        @assert row.training_weeks == length(train.weeks)
        @assert all(w -> isfinite(w.log_score), row.tuning)
    end
    error = abs(sum(row -> row.training_log_likelihood, scores) + objective)
    @assert error <= 1e-6
    return error
end

function fixed_dispersion_fit(panel, saved, dispersion, fixed_training_likelihood)
    started = now(UTC)
    (; parameters, fit_record) = saved
    config = fit_record["run_configuration"]
    nweights = maximum(row -> maximum(row.weights), panel)
    nlocations = length(panel)
    decode(z) = (; weights=z[1:nweights],
                 locals=[decode_local(view(z, nweights+4i-3:nweights+4i)) for i in 1:nlocations],
                 dispersion...)
    objective(z) = training_objective(panel, decode(z), true)

    # Match the primary seeded free coordinates, omitting the two dispersion coordinates.
    rng = Xoshiro(config["seed"])
    starts = map(1:config["starts"]) do i
        weights = i == 1 ? zeros(nweights) : 0.2 .* randn(rng, nweights)
        susceptible = (0.3, 0.6, 0.8)[mod1(i, 3)]
        history = (1e-5, 1e-4, 1e-3)[mod1(i, 3)]
        locals = map(panel) do row
            nuisance = [log(1.8), susceptible, log(history), -5.0]
            means, _ = fit_expected_reports(row, weights, nuisance, true)
            observed = sum(Geo.is_japan(row.id) ? obs.cases : obs.positives for obs in row.observations)
            nuisance[4] = clamp(nuisance[4] + log(observed / sum(means)), -18, -0.1)
            encode_local(nuisance)
        end
        vcat(weights, reduce(vcat, locals))
    end

    saved_locals = map(panel) do row
        local_fit = parameters["locations"][row.id]
        history = local_fit["daily_prehistory_fraction"]
        susceptible = local_fit["opening_susceptible_fraction"] / (1 - history * mean_delay(MODEL.recovery))
        [local_fit["log_intercept"], susceptible, log(history), log(local_fit["reporting_scale"])]
    end
    saved_objective = training_objective(panel, (; weights=parameters["weights"], locals=saved_locals, dispersion...), true)
    @assert abs(saved_objective + fixed_training_likelihood) <= 1e-6
    warm = vcat(parameters["weights"], reduce(vcat, encode_local.(saved_locals)))
    warm_objective = objective(warm)
    gradient = ForwardDiff.gradient(objective, warm)
    max_gradient_error = maximum(eachindex(warm)) do i
        lo, hi = copy(warm), copy(warm)
        step = 1e-6
        lo[i] -= step
        hi[i] += step
        finite_difference = (objective(hi) - objective(lo)) / (2step)
        @assert isapprox(gradient[i], finite_difference; atol=1e-5, rtol=1e-5)
        abs(gradient[i] - finite_difference)
    end

    iterations = config["maximum_iterations"]
    println("Fitting ", fit_record["variant"], " at common dispersion, ", length(starts), " seeded starts")
    best, runs = fit_model(objective, decode, starts; iterations)
    if best.gradient_maximum > 1e-4 || -best.score > saved_objective + 1e-6
        continued, warm_runs = fit_model(objective, decode, [warm]; iterations)
        append!(runs, warm_runs)
        if continued.score > best.score ||
           (continued.gradient_maximum <= 1e-4 && best.gradient_maximum > 1e-4 &&
            continued.score >= best.score - 1e-8)
            best = continued
        end
    end
    @assert length(runs) in (config["starts"], config["starts"] + 1)
    record = copy(fit_record)
    for key in ("run_configuration_sha256", "nested_training_objective", "warm_start_used",
                "published_weeks_maximum_error", "published_weeks_sha256", "saved_fits", "scores_sha256",
                "weeks_sha256", "tuning_bounds", "tuning_observations_sha256")
        pop!(record, key, nothing)
    end
    merge!(record, Dict(
        "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
        "julia" => string(VERSION),
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        "threads" => Threads.nthreads(), "blas_threads" => BLAS.get_num_threads(),
        "started_at_utc" => started, "finished_at_utc" => now(UTC),
        "run_configuration" => merge(copy(config), Dict("fixed_japan_nb2_shape" => dispersion.shape,
                                                        "fixed_pcr_concentration" => dispersion.concentration,
                                                        "warm_start_used" => length(runs) > length(starts))),
        "fixed_japan_nb2_shape" => dispersion.shape, "fixed_pcr_concentration" => dispersion.concentration,
        "seeded_starts" => length(starts), "starts" => length(runs),
        "saved_endpoint_objective" => saved_objective, "encoded_start_objective" => warm_objective,
        "finite_difference_maximum_error" => max_gradient_error,
    ))
    println("Training objective ", -best.score, ", maximum gradient ", best.gradient_maximum)
    return (; fit=best, runs, record)
end

started = now(UTC)
demography, training, tuning, weather, original, four, output = ARGS
@assert !ispath(output)
observations = RetainedObservationFiles(demography, training, tuning)

anchor, linear = map(("harmonic", "linear")) do role
    config = read_training_fit_configuration(joinpath(ROOT, "configs", "frozen", "$role-temporal.toml"))
    saved = read_pilot_tuning_fit(joinpath(original, role); expected_config=config)
    @assert saved.fit_record["run_configuration_sha256"] == config.sha256
    saved
end
calendar = read_pilot_tuning_fit(four)
@assert calendar.fit_record["harmonic_pairs"] == 4
@assert calendar.fit_record["selected_fit"]["converged"] && linear.fit_record["selected_fit"]["converged"]
for pin in calendar.fit_record["saved_fits"]
    @assert fit_pin(joinpath(original, pin["role"])) == Dict(key => pin[key] for key in
                                                           ("run_sha256", "parameters_sha256"))
end
dispersion = (; shape=anchor.parameters["japan_nb2_shape"], concentration=anchor.parameters["pcr_concentration"])
@assert (dispersion.shape, dispersion.concentration) == (8.697809862578271, 175.47405256654557)

models = (calendar, linear)
locations = anchor.fit_record["locations"]
@assert map(model -> model.fit_record["run_configuration"]["starts"], models) == (24, 8)
for key in ("locations", "screen", "lag_days", "history_max", "japan_law", "pcr_law",
            "generation_mass", "recovery_mass", "japan_delay_mass", "us_delay_mass", "daily_waning",
            "daily_importation_fraction", "prehistory_days", "local_lower_bounds", "local_upper_bounds")
    @assert all(model -> model.fit_record[key] == anchor.fit_record[key], models)
end
@assert anchor.fit_record["history_max"] == HISTORY_MAX == 0.02
@assert anchor.fit_record["lag_days"] == 0
@assert anchor.fit_record["japan_law"] == "nb2_offset" && anchor.fit_record["pcr_law"] == "beta_binomial"

train_input = fit_observations(observations, "baseline", locations)
raw, reference = build_pilot_panel(train_input, Geo.read_weather(weather), 0, locations)
train_panels = (four_pairs(training_fit_panel(raw, "no_climate")), training_fit_panel(raw, "linear"))
@assert sum(row -> length(row.weeks), first(train_panels)) == 830

loaded = map(models) do model
    load_pilot_tuning_fit(observations, weather, model.fit_record, model.parameters)
end
tune_panels = (four_pairs(loaded[1].panel), loaded[2].panel)
@assert loaded[1].observation_digests == loaded[2].observation_digests
for (train_panel, tune_panel) in zip(train_panels, tune_panels), (train, full) in zip(train_panel, tune_panel)
    @assert all(row -> row["strict_period"] == "train", train.rows)
    @assert train.rows == full.rows[1:length(train.rows)]
    @assert train.days == full.days[1:length(train.days)]
    @assert train.features == full.features[:, 1:length(train.days)]
    @assert train.demography_sha256 == full.demography_sha256
end
for (calendar_row, linear_row) in zip(tune_panels...)
    @assert calendar_row.rows == linear_row.rows && calendar_row.weeks == linear_row.weeks
end

native = map(models, tune_panels) do model, panel
    tuning_score_rows(panel, model.parameters, model.fit_record)
end
# Re-score exactly the saved expected reports, changing only the observation dispersions.
fixed = map(models, tune_panels) do model, panel
    parameters = merge(model.parameters, Dict("japan_nb2_shape" => dispersion.shape,
                                              "pcr_concentration" => dispersion.concentration))
    tuning_score_rows(panel, parameters, model.fit_record)
end
published = Dict((r["fit"], r["location_id"], Date(r["week_start"]), Date(r["week_end"])) =>
                 parse(Float64, r["log_score"]) for r in plain_csv(read(joinpath(four, "weeks.csv"), String)))
replay_error = maximum(abs(w.log_score - published[(role, w.location_id, w.week_start, w.week_end)])
                       for (role, scores) in zip(("four_pairs", "actual_linear"), native)
                       for row in scores for w in row.tuning)
@assert replay_error <= 1e-8
native_errors = [check_scores(scores, panel, model.fit_record["selected_fit"]["objective"])
                 for (scores, panel, model) in zip(native, train_panels, models)]
println("Fixed forecast scores at the original harmonic dispersion")
for (calendar_row, linear_row) in zip(fixed...)
    println(calendar_row.location_id, ": ", sum(w -> w.log_score, linear_row.tuning) -
                                           sum(w -> w.log_score, calendar_row.tuning))
end
flush(stdout)

# The optimization below receives the isolated training panels and archived training fits.
fit_directories = (joinpath(output, "four_pairs"), joinpath(output, "linear"))
fit_records = map(models, train_panels, fixed, fit_directories, tune_panels) do model, train_panel, scores, path, tune_panel
    fixed_training_likelihood = sum(row -> row.training_log_likelihood, scores)
    result = fixed_dispersion_fit(train_panel, model, dispersion, fixed_training_likelihood)
    mkpath(path)
    write_training_fit(path, train_panel, result.fit, result.runs, result.record)
    parameters = TOML.parsefile(joinpath(path, "parameters.toml"))
    @assert parameters["japan_nb2_shape"] == dispersion.shape && parameters["pcr_concentration"] == dispersion.concentration
    scored = tuning_score_rows(tune_panel, parameters, result.record)
    training_error = check_scores(scored, train_panel, result.record["selected_fit"]["objective"])
    (; scored, training_error)
end

comparison = (native..., fixed..., map(result -> result.scored, fit_records)...)
columns = ("four_native", "linear_native", "four_fixed", "linear_fixed", "four_refit", "linear_refit")
open(joinpath(output, "weeks.csv"), "w") do io
    csv(io, "fit", "location_id", "week_start", "week_end", "log_score")
    for (role, scores) in zip(columns, comparison), row in scores, week in row.tuning
        csv(io, role, values(week)...)
    end
end
open(joinpath(output, "scores.csv"), "w") do io
    csv(io, "location_id", "training_weeks", "tuning_weeks", columns...,
        "native_linear_gain", "fixed_linear_gain", "refit_linear_gain")
    for rows in zip(comparison...)
        totals = map(row -> sum(w -> w.log_score, row.tuning), rows)
        gains = (totals[2] - totals[1], totals[4] - totals[3], totals[6] - totals[5])
        csv(io, rows[1].location_id, rows[1].training_weeks, length(rows[1].tuning), totals..., gains...)
    end
end

record = merge(loaded[1].observation_digests, Dict(
    "synthetic" => false, "started_at_utc" => started, "finished_at_utc" => now(UTC),
    "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
    "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
    "julia" => string(VERSION), "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
    "threads" => Threads.nthreads(), "blas_threads" => BLAS.get_num_threads(),
    "locations" => locations, "screen" => "baseline", "lag_days" => 0,
    "training_bounds" => anchor.fit_record["training_bounds"],
    "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
    "weather_sha256" => anchor.fit_record["weather_sha256"], "demography_sha256" => anchor.fit_record["demography_sha256"],
    "anchor" => merge(fit_pin(joinpath(original, "harmonic")), Dict(
        "japan_nb2_shape" => dispersion.shape, "pcr_concentration" => dispersion.concentration)),
    "native_four_pairs" => fit_pin(four), "native_linear" => fit_pin(joinpath(original, "linear")),
    "native_weeks_sha256" => digest(joinpath(four, "weeks.csv")),
    "refit_four_pairs" => fit_pin(fit_directories[1]), "refit_linear" => fit_pin(fit_directories[2]),
    "native_week_maximum_error" => replay_error,
    "training_objective_maximum_error" => maximum((native_errors..., map(result -> result.training_error, fit_records)...)),
    "scores_sha256" => digest(joinpath(output, "scores.csv")), "weeks_sha256" => digest(joinpath(output, "weeks.csv")),
))
open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
print(read(joinpath(output, "scores.csv"), String))
```

</details>
