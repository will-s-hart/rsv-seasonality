# Unrestricted continuation of the four-pair calendar fit

Empirical. Releasing both observation dispersions from the constrained four-pair fit raised the 2013–2016 training log likelihood by **8.29** over the saved unrestricted endpoint and by **0.38** over the constrained starting point. The continued fit passed the `1e-4` gradient cutoff. The pinned linear fit still led at every location on the same 52 complete 2017 weeks. This informs the temporal model and score interpretation in the first M4 freeze checklist item. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

## Training continuation

The models use the same 830 complete training weeks, baseline screen, daily renewal dynamics and location-specific nuisance parameters. The only change to the constrained four-pair fit was to estimate both the Japan NB2 shape and US beta-binomial concentration. The continuation used one warm start and the existing L-BFGS, BFGS and trust-region polish with the original 1,000-iteration budget. Acceptance required a finite training objective at least as good as the constrained objective to numerical tolerance and better than the saved unrestricted objective. The recipe wrote the fit before opening the 2017 export. [Original four-pair fit](https://github.com/will-s-hart/rsv-seasonality/pull/493) · [Common-dispersion fits](https://github.com/will-s-hart/rsv-seasonality/pull/496)

| Four-pair endpoint | Training log likelihood | Maximum absolute gradient¹ | Japan NB2 shape | US PCR concentration |
| --- | ---: | ---: | ---: | ---: |
| Saved unrestricted (#493) | −3045.82091 | `8.42e-5` | 9.52 | 163.67 |
| Constrained warm start (#496) | −3037.91370 | `8.51e-5` | 8.70 | 175.47 |
| Continued unrestricted | −3037.53189 | `4.36e-5` | 9.23 | 185.10 |

¹ The constrained gradient covers 48 fitted coordinates. At the same point in the 50-coordinate objective, the gradients in the released coordinates were −27.05 and −24.23. The single continuation reached log likelihood −3037.53189 at a gradient of `5.65e-2` after 268 iterations. After polish it met the cutoff at 318 iterations. The archived unrestricted and constrained searches used 24 seeded starts each. Their best-three objective spreads were 3.95 and 12.45 log units, respectively.

The unrestricted objective at the exact constrained parameters and at the encoded warm start was 3037.9136982448845 in both cases. The recipe used the inverse of the existing logistic map without its seeded-start clamp to preserve the near-bound nuisance parameters. The 50 central finite differences agreed with the automatic derivatives to `8.28e-6` maximum absolute error. Recomputed delay masses differed from the archived values by at most `2.78e-17`, and the training objectives reproduced both archived endpoints within `1e-7`.

## Matched 2017 forecasts

Each column sums the log predictive mass over the same 52 native weeks per location. The pinned linear and two-pair calendar fits are the saved #432 temporal fits. The final column is pinned linear minus continued four-pair calendar. [Saved temporal fits](https://github.com/will-s-hart/rsv-seasonality/pull/432)

| Location | Two-pair calendar | Saved four-pair calendar | Constrained four-pair calendar | Continued four-pair calendar | Pinned linear | Linear gain |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | −528.86 | −575.42 | −513.50 | −527.08 | −396.33 | +130.75 |
| Okinawa | −222.46 | −225.18 | −226.92 | −228.03 | −216.52 | +11.51 |
| HHS Region 1 | −264.11 | −257.92 | −262.86 | −266.88 | −215.35 | +51.53 |
| HHS Region 5 | −291.19 | −272.36 | −289.22 | −291.02 | −269.28 | +21.74 |

| Location | #493 model-specific linear gain | #496 common fixed-forecast linear gain | #496 common refit linear gain |
| --- | ---: | ---: | ---: |
| Hokkaido | +179.10 | +15.17 | −28.76 |
| Okinawa | +8.66 | −0.49 | +2.72 |
| HHS Region 1 | +42.56 | +12.29 | +12.35 |
| HHS Region 5 | +3.08 | −1.31 | +12.68 |

The continuation improved Hokkaido's 2017 calendar score by 48.34 over the saved unrestricted fit and lowered the other three scores by 2.84, 8.96 and 18.66. It scored below the constrained calendar forecast at all four locations. The Hokkaido calendar lead in the refitted comparison remains specific to the common-dispersion comparison. The continuation closes the reported training gap for this warm start. One training origin, starting point and tuning year limit the comparison.

The scorer reproduced all 1,248 archived #496 weekly masses exactly, checked the population balance and matched every complete weekly key. Per-location training log likelihoods and the score comparisons are in the run output.

## Reproduction

Use Julia 1.12.7 from the repository root. Set `RSV_JULIA` to the executable, `DEMOGRAPHY_DIR` and `REGIONAL_WEATHER` to the pinned staged inputs, and `TRAINING_CSV` and `TUNING_CSV` to the isolated all-location exports for 2013–2016 and 2017. Set `SAVED_TEMPORAL` to the #432 temporal directory with `harmonic/` and `linear/`, `SAVED_FOUR_PAIRS` to the retained #493 `m4-four-harmonics/` directory, and `SAVED_COMMON` to the extracted #496 archive containing both constrained fits and `weeks.csv`. Set `OUTPUT` to a new scratch directory. The output includes the continued fit, location and weekly comparisons, and `run.toml` with the start diagnostics.

```sh
recipe="$(mktemp)"
awk '/^```julia$/ {body=1; next} body && /^```$/ {exit} body {print}' \
  reports/2026-12-19_will_four_harmonics_unrestricted_continuation.md > "$recipe"
OPENBLAS_NUM_THREADS=1 "$RSV_JULIA" --startup-file=no --threads=1 \
  --project=environments/pilot-profile "$recipe" \
  "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" \
  "$SAVED_TEMPORAL" "$SAVED_FOUR_PAIRS" "$SAVED_COMMON" "$OUTPUT"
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

function saved_coordinates(parameters, panel)
    locals = map(panel) do row
        p = parameters["locations"][row.id]
        history = p["daily_prehistory_fraction"]
        susceptible = p["opening_susceptible_fraction"] / (1 - history * mean_delay(MODEL.recovery))
        @assert p["weights"] == parameters["weights"][row.weights]
        [p["log_intercept"], susceptible, log(history), log(p["reporting_scale"])]
    end
    (; weights=parameters["weights"], locals, shape=parameters["japan_nb2_shape"],
       concentration=parameters["pcr_concentration"])
end

# Invert the production logistic transform without its seeded-start clamp.
function inverse_bounded(x, lower, upper)
    @assert lower < x < upper
    log(x - lower) - log(upper - x)
end

fit_pin(path) = Dict("run_sha256" => digest(joinpath(path, "run.toml")),
                     "parameters_sha256" => digest(joinpath(path, "parameters.toml")))
score_keys(scores) = [(w.location_id, w.week_start, w.week_end) for row in scores for w in row.tuning]

started = now(UTC)
demography, training, tuning, weather, original, four, common, output = ARGS
@assert !ispath(output)
observations = RetainedObservationFiles(demography, training, tuning)
common_record = TOML.parsefile(joinpath(common, "run.toml"))
paths = Dict("two_native" => joinpath(original, "harmonic"), "linear_native" => joinpath(original, "linear"),
             "four_native" => four, "four_refit" => joinpath(common, "four_pairs"),
             "linear_refit" => joinpath(common, "linear"))
pins = Dict(role => fit_pin(path) for (role, path) in paths)
for (role, key) in (("two_native", "anchor"), ("linear_native", "native_linear"),
                    ("four_native", "native_four_pairs"), ("four_refit", "refit_four_pairs"),
                    ("linear_refit", "refit_linear"))
    @assert all(common_record[key][k] == v for (k, v) in pins[role])
end
models = Dict(role => read_pilot_tuning_fit(path) for (role, path) in paths)
for (role, name) in (("two_native", "harmonic"), ("linear_native", "linear"))
    config = read_training_fit_configuration(joinpath(ROOT, "configs", "frozen", "$name-temporal.toml"))
    model = models[role]
    check_pilot_tuning_fit(paths[role], model.fit_record, model.parameters; expected_config=config)
    @assert model.fit_record["run_configuration_sha256"] == config.sha256
end
saved = models["four_native"]
constrained = models["four_refit"]
base = saved.fit_record
model_keys = ("locations", "screen", "lag_days", "training_bounds", "history_max", "japan_law", "pcr_law",
              "generation_mass", "recovery_mass", "japan_delay_mass", "us_delay_mass", "daily_waning",
              "daily_importation_fraction", "prehistory_days", "local_lower_bounds", "local_upper_bounds",
              "japan_shape_bounds", "pcr_concentration_bounds", "weather_sha256", "demography_sha256")
@assert all(model.fit_record[key] == base[key] for model in values(models) for key in model_keys)
@assert base["variant"] == constrained.fit_record["variant"] == "no_climate"
@assert base["harmonic_pairs"] == constrained.fit_record["harmonic_pairs"] == 4
@assert Tuple(base["locations"]) == IDS && base["lag_days"] == 0 && base["screen"] == "baseline"
@assert base["history_max"] == HISTORY_MAX == 0.02
@assert base["japan_law"] == "nb2_offset" && base["pcr_law"] == "beta_binomial"
@assert base["local_lower_bounds"] == LOCAL_LOWER && base["local_upper_bounds"] == LOCAL_UPPER
@assert base["japan_shape_bounds"] == collect(JAPAN_SHAPE_BOUNDS)
@assert base["pcr_concentration_bounds"] == collect(KAPPA_BOUNDS)
kernels = (("generation_mass", MODEL.generation.mass), ("recovery_mass", MODEL.recovery.mass),
           ("japan_delay_mass", DELAYS.japan.mass), ("us_delay_mass", DELAYS.us.mass))
kernel_error = maximum(maximum(abs, base[key] .- mass) for (key, mass) in kernels)
@assert kernel_error <= 1e-14
@assert base["daily_waning"] == WANING && base["daily_importation_fraction"] == IMPORTATION_FRACTION
@assert base["prehistory_days"] == HISTORY_DAYS
anchor = Dict(key => common_record["anchor"][key] for key in ("japan_nb2_shape", "pcr_concentration"))
@assert all(models[role].parameters[key] == value for role in ("two_native", "four_refit", "linear_refit")
            for (key, value) in anchor)

input = fit_observations(observations, base["screen"], base["locations"])
foreach(model -> check_tuning_training_input(model.fit_record, input.digests), values(models))
measured_weather = Geo.read_weather(weather)
raw, reference = build_pilot_panel(input, measured_weather, base["lag_days"], base["locations"])
panel = four_pairs(training_fit_panel(raw, "no_climate"))
@assert sum(row -> length(row.weeks), panel) == 830
@assert all(row -> all(r -> r["strict_period"] == "train", row.rows), panel)
@assert base["weather_sha256"] == Geo.REGIONAL_SHA
@assert all(row -> row.demography_sha256 == base["demography_sha256"][row.id], panel)
@assert all(vec(reference.centre) == model.fit_record["weather_mean"] &&
            vec(reference.scale) == model.fit_record["weather_sd"] for model in values(models))

seeds = (saved_coordinates(saved.parameters, panel), saved_coordinates(constrained.parameters, panel))
native_objective, nested_objective = map(p -> training_objective(panel, p, true), seeds)
@assert isapprox(native_objective, base["selected_fit"]["objective"]; atol=1e-7, rtol=0)
@assert isapprox(nested_objective, constrained.fit_record["selected_fit"]["objective"]; atol=1e-7, rtol=0)
@assert nested_objective < native_objective

nweights = length(seeds[2].weights)
shape_bounds, concentration_bounds = log.(JAPAN_SHAPE_BOUNDS), log.(KAPPA_BOUNDS)
decode(z) = (; weights=z[1:nweights],
             locals=[decode_local(view(z, nweights + 4i - 3:nweights + 4i)) for i in eachindex(panel)],
             shape=exp(bounded(z[end-1], shape_bounds...)),
             concentration=exp(bounded(z[end], concentration_bounds...)))
objective(z) = training_objective(panel, decode(z), true)
initial = seeds[2]
warm = vcat(initial.weights,
            [inverse_bounded(local_fit[k], LOCAL_LOWER[k], LOCAL_UPPER[k])
             for local_fit in initial.locals for k in eachindex(local_fit)],
            inverse_bounded(log(initial.shape), shape_bounds...),
            inverse_bounded(log(initial.concentration), concentration_bounds...))
encoded_objective = objective(warm)
@assert isapprox(encoded_objective, nested_objective; atol=1e-7, rtol=0)
gradient = ForwardDiff.gradient(objective, warm)
finite_difference_error = maximum(eachindex(warm)) do i
    lo, hi = copy(warm), copy(warm)
    step = 1e-6
    lo[i] -= step
    hi[i] += step
    difference = (objective(hi) - objective(lo)) / (2step)
    @assert isapprox(gradient[i], difference; atol=1e-5, rtol=1e-5)
    abs(gradient[i] - difference)
end
println("Training objectives before continuation: saved=", native_objective, ", nested=", nested_objective,
        ", encoded=", encoded_objective, ". Initial maximum gradient=", maximum(abs, gradient))
flush(stdout)

# Select and write the fit using only the training input and the saved training parameters.
iterations = base["maximum_iterations"]
fit, runs = fit_model(objective, decode, [warm]; iterations)
@assert isfinite(fit.score) && -fit.score <= nested_objective + 1e-7 && -fit.score < native_objective
record = Dict(key => base[key] for key in
    (model_keys..., "variant", "training_only", "synthetic", "harmonic_pairs", "pcr_background",
     "gradient_tolerance", "weather_mean", "weather_sd", "optimizer", "maximum_iterations"))
merge!(record, input.digests, Dict(
    "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
    "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
    "recipe_sha256" => digest(@__FILE__), "julia" => string(VERSION),
    "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
    "threads" => Threads.nthreads(), "blas_threads" => BLAS.get_num_threads(),
    "started_at_utc" => started, "fit_finished_at_utc" => now(UTC),
    "starts" => 1, "seeded_starts" => 0, "start_role" => "four_refit", "saved_fits" => pins,
    "native_objective" => native_objective, "nested_objective" => nested_objective,
    "encoded_objective" => encoded_objective, "initial_gradient_maximum" => maximum(abs, gradient),
    "initial_local_and_harmonic_gradient_maximum" => maximum(abs, gradient[1:end-2]),
    "initial_dispersion_gradients" => gradient[end-1:end],
    "finite_difference_maximum_error" => finite_difference_error, "kernel_maximum_error" => kernel_error,
    "final_dispersion_gradients" => ForwardDiff.gradient(objective, fit.z)[end-1:end],
    "finished_at_utc" => now(UTC),
))
fit_path = joinpath(output, "continued")
mkpath(fit_path)
write_training_fit(fit_path, panel, fit, runs, record)
continued = read_pilot_tuning_fit(fit_path)
println("Continued objective=", -fit.score, ", gradient=", fit.gradient_maximum,
        ", dispersion=", (fit.shape, fit.concentration))
flush(stdout)

# Open the isolated tuning observations after the training-only fit is on disk.
input_2017 = fit_observations(observations, base["screen"], base["locations"]; tuning=true)
for key in ("training_observations_sha256", "tuning_observations_sha256")
    @assert input_2017.digests[key] == common_record[key]
end
full_raw, _ = build_pilot_panel(input_2017, measured_weather, base["lag_days"], base["locations"]; tuning=true)
two_panel = training_fit_panel(full_raw, "no_climate")
linear_panel = training_fit_panel(full_raw, "linear")
rich_panel = four_pairs(two_panel)
for (train, full) in zip(panel, rich_panel)
    @assert train.rows == full.rows[1:length(train.rows)]
    @assert train.days == full.days[1:length(train.days)]
    @assert train.features == full.features[:, 1:length(train.days)]
end
all_models = merge(models, Dict("four_continued" => continued))
arms = ("two_native", "four_native", "linear_native", "four_fixed", "linear_fixed",
        "four_refit", "linear_refit", "four_continued")
scored = map(arms) do arm
    if arm == "four_fixed" || arm == "linear_fixed"
        comparison = all_models[replace(arm, "_fixed" => "_native")]
        parameters = merge(comparison.parameters, anchor)
    else
        comparison = all_models[arm]
        parameters = comparison.parameters
    end
    scoring_panel = arm == "two_native" ? two_panel : startswith(arm, "four_") ? rich_panel : linear_panel
    scores = tuning_score_rows(scoring_panel, parameters, comparison.fit_record)
    if arm != "four_fixed" && arm != "linear_fixed"
        log_likelihood = comparison.fit_record["selected_fit"]["log_likelihood"]
        @assert isapprox(sum(row -> row.training_log_likelihood, scores), log_likelihood; atol=1e-6, rtol=0)
    end
    return scores
end

native_keys = [(id, day, day + Day(6)) for id in base["locations"]
               for day in (Geo.is_japan(id) ? Date(2017, 1, 2) : Date(2017, 1, 1)):Week(1):Date(2017, 12, 25)]
for scores in scored
    @assert score_keys(scores) == native_keys
    @assert all(row -> length(row.tuning) == 52 && all(w -> isfinite(w.log_score), row.tuning), scores)
    @assert [row.training_weeks for row in scores] == [length(row.weeks) for row in panel]
end
common_weeks = joinpath(common, "weeks.csv")
@assert digest(common_weeks) == common_record["weeks_sha256"]
archived = Dict((r["fit"], r["location_id"], Date(r["week_start"]), Date(r["week_end"])) =>
                parse(Float64, r["log_score"]) for r in plain_csv(read(common_weeks, String)))
replay_error = maximum(abs(w.log_score - archived[(arm, w.location_id, w.week_start, w.week_end)])
                       for (arm, scores) in zip(arms[2:7], scored[2:7]) for row in scores for w in row.tuning)
@assert length(archived) == 6 * length(native_keys) && replay_error <= 1e-8

open(joinpath(output, "weeks.csv"), "w") do io
    csv(io, "fit", "location_id", "week_start", "week_end", "log_score")
    for (arm, scores) in zip(arms, scored), row in scores, week in row.tuning
        csv(io, arm, values(week)...)
    end
end
score_path = joinpath(output, "scores.csv")
open(score_path, "w") do io
    csv(io, "location_id", "training_weeks", "tuning_weeks", arms...,
        "continued_minus_saved", "continued_minus_common_refit", "pinned_linear_minus_continued")
    for rows in zip(scored...)
        totals = map(row -> sum(w -> w.log_score, row.tuning), rows)
        csv(io, rows[1].location_id, rows[1].training_weeks, length(rows[1].tuning), totals...,
            totals[8] - totals[2], totals[8] - totals[6], totals[3] - totals[8])
    end
end
open(joinpath(output, "training.csv"), "w") do io
    csv(io, "fit", "location_id", "training_weeks", "log_likelihood")
    for (arm, scores) in zip(arms, scored), row in scores
        csv(io, arm, row.location_id, row.training_weeks, row.training_log_likelihood)
    end
end
merge!(record, input_2017.digests, Dict(
    "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
    "archived_weeks_sha256" => common_record["weeks_sha256"], "archived_weeks_maximum_error" => replay_error,
    "scores_sha256" => digest(score_path), "weeks_sha256" => digest(joinpath(output, "weeks.csv")),
    "training_scores_sha256" => digest(joinpath(output, "training.csv")), "finished_at_utc" => now(UTC),
))
open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
print(read(score_path, String))
```

</details>
