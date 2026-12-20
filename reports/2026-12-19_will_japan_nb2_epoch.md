# 2017 Japan scores after a July 2016 NB2 shape split

Empirical. On the saved mean trajectories, the 2017 Hokkaido comparison changed from a 132.53-log-unit linear weather lead at the original shapes to a 3.10–4.67-log-unit harmonic lead at either common late-training shape. Linear weather led by 0.96–1.74 log units in Okinawa at the common shapes. This informs the observation laws and score interpretation in the first M4 freeze checklist item. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

## Training estimates

Japan's NB2 shape is shared by Hokkaido and Okinawa within each epoch. The late epoch starts at the first native week beginning on or after 1 July 2016. Both prefectures switch on 4 July, with 182 early and 25 late complete training weeks each. Conditional estimates maximise the mass of the observed counts at each saved mean trajectory, including the sentinel-site offset. The joint refits estimate the trajectories and both shapes together on all 830 complete 2013–2016 weeks from the four locations. They use two-pair harmonics or zero-lag linear weather, the baseline screen and a 0.02 opening prehistory cap. Each model uses one US beta-binomial concentration throughout, estimated jointly with the other parameters in the refit. The optimiser uses the original 24 harmonic and eight linear seeded starts plus one start per model at the saved mean and conditional shapes. The seeded starts begin with equal early and late shapes. [Configured temporal fits](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [US split analysis](2026-12-19_will_pcr_epoch_joint_refit.md)

| Fixed mean trajectory | Saved shape | Early shape | Late shape | Late / early | Training log-likelihood gain |
| --- | ---: | ---: | ---: | ---: | ---: |
| Harmonics | 8.698 | 9.483 | 5.174 | 0.546 | +2.864 |
| Linear weather | 3.719 | 3.741 | 3.536 | 0.945 | +0.025 |

The synthetic shift in #457 lowered shape from 8.698 to 3.719, a late-to-early ratio of 0.428. The observed training decrease was smaller at either saved trajectory. At the harmonic mean the conditional shape fell by about 45%, compared with about 5% at the linear mean. The estimates describe residual dispersion at the specified cutoff and can reflect mean error or serial dependence. [Synthetic Japan shift](2026-12-18_will_japan_nb2_dispersion_benchmark.md)

| Joint refit | Early shape | Late shape | Late / early | Training objective (negative log likelihood) | Training gain over saved | Training gain over fixed split | Maximum absolute gradient |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Harmonics | 10.802 | 3.529 | 0.327 | 3042.621 | +11.965 | +9.101 | `8.90e-5` |
| Linear weather | 3.752 | 3.457 | 0.921 | 3333.433 | +0.036 | +0.011 | `1.86e-7` |

The joint harmonic decrease exceeded the synthetic shift, while the joint linear decrease was smaller. Harmonic start 18 and linear start 4 gave the lowest objectives before the selected-fit polish. At the per-start endpoints, 12 of 25 harmonic starts and zero of nine linear starts met the `1e-4` gradient cutoff. The best three objectives spanned 19.65 log units for harmonics and `1.75e-7` for linear weather. Both selected fits met the gradient cutoff after the fitter's convergence checks and polish.

Equal early and late shapes reproduced the original objectives exactly. The recurrence likelihood matched the joint objectives within `3.64e-12` log units. At the encoded starts from the saved means and conditional shapes, the largest coordinate difference between ForwardDiff and centered finite differences with step `1e-6` was `7.10e-6`. Scoring checked population balance and matched native intervals, reported counts and site counts across the two models in each prefecture.

## Matched 2017 scores

Each score sums weekly log predictive mass over the same 52 complete 2017 native weeks within each prefecture. Gain is linear weather minus harmonics. The common rows apply one named model's late conditional shape to both saved mean trajectories. The joint row uses each refitted trajectory and its own jointly estimated late shape.

| Observation shape rule | Hokkaido harmonic | Hokkaido linear | Hokkaido gain | Okinawa harmonic | Okinawa linear | Okinawa gain |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Saved model-specific | −528.86 | −396.33 | +132.53 | −222.46 | −216.52 | +5.94 |
| Late model-specific, saved means | −433.02 | −391.22 | +41.80 | −218.27 | −216.62 | +1.66 |
| Common late harmonic, saved means | −433.02 | −437.68 | −4.67 | −218.27 | −217.31 | +0.96 |
| Common late linear, saved means | −388.12 | −391.22 | −3.10 | −218.36 | −216.62 | +1.74 |
| Joint model-specific late | −411.48 | −390.52 | +20.95 | −218.05 | −216.76 | +1.29 |

Hokkaido favoured linear weather when each model carried its own late shape and favoured harmonics when the saved forecasts shared a shape. Joint refitting reduced the model-specific late linear lead from +41.80 to +20.95. Okinawa's gains were below the 6.14-log-unit descriptive benchmark throughout. These comparisons use one prespecified cutoff and one tuning year. Training data alone determine all shape and trajectory estimates. [Descriptive benchmark](https://github.com/will-s-hart/rsv-seasonality/pull/411)

## Reproduction

Use Julia 1.12.7 and the pinned profile environment from the repository root. Set `DEMOGRAPHY_DIR` and `REGIONAL_WEATHER` to the staged inputs, `TRAINING_CSV` and `TUNING_CSV` to the isolated 2013–2016 and 2017 temporal outcome exports, `HARMONIC_FIT` and `LINEAR_FIT` to the saved #432 temporal fits, and `OUTPUT` to a new directory. The recipe writes `scores.csv` and `run.toml` with the input and fit digests, training likelihoods and per-start diagnostics. Pass `--fixed-only` before `--retained-observations` to run the saved-trajectory comparison separately. [Fit reproduction and input pins](https://github.com/will-s-hart/rsv-seasonality/pull/432)

<details>
<summary>Fit Japan NB2 shapes and score the matched 2017 weeks</summary>

```sh
set -eu
export OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02
recipe=$(mktemp)
trap 'rm -f "$recipe"' EXIT
cat > "$recipe" <<'JULIA'
include(joinpath(pwd(), "scripts", "pilot_tuning_score.jl"))

const CUTOFF = Date(2016, 7, 1)
const LOG_SHAPE_BOUNDS = log.(JAPAN_SHAPE_BOUNDS)
const LOG_KAPPA_BOUNDS = log.(KAPPA_BOUNDS)
const GRADIENT_LIMIT = 1e-4
const GRID_POINTS = 121

epoch(row) = Date(row["week_start"]) < CUTOFF ? 1 : 2
encode_shape(shape) = unbound(log(shape), LOG_SHAPE_BOUNDS...)

function conditional_shape(rows)
    loss(log_shape) = -sum(exact_training_mass(obs, mean, (; shape=exp(log_shape)))
                           for (obs, mean) in rows)
    grid = range(LOG_SHAPE_BOUNDS...; length=GRID_POINTS)
    index = argmin(loss.(grid))
    @assert 1 < index < length(grid)
    result = Optim.optimize(loss, grid[index - 1], grid[index + 1], Optim.Brent();
                            rel_tol=1e-9, abs_tol=1e-9)
    @assert Optim.converged(result)
    log_shape = Optim.minimizer(result)
    gradient = abs(ForwardDiff.derivative(loss, log_shape))
    @assert gradient <= GRADIENT_LIMIT
    return (; shape=exp(log_shape), mass=-Optim.minimum(result), gradient)
end

function split_training_mass(panel, phases, fit; exact=false)
    score = zero(first(fit.weights))
    for (row, epochs, nuisance) in zip(panel, phases, fit.locals)
        means, trajectory = fit_expected_reports(row, fit.weights, nuisance, true)
        if exact
            @assert population_balance_error(trajectory, row.demo) < 1e-10
            score += sum(exact_training_mass(obs, mean, (; shape=fit.shapes[e], fit.concentration))
                         for (obs, mean, e) in zip(row.observations, means, epochs))
        else
            score += sum(training_logmass(obs, mean, constant, fit.shapes[e], fit.concentration)
                         for (obs, mean, constant, e) in zip(row.observations, means, row.constants, epochs))
        end
    end
    return score
end

function fit_joint(panel, phases, saved, fixed_shapes, fixed_mass, settings)
    nweights = length(saved.weights)
    function decode(z)
        locals = [decode_local(view(z, nweights + 4i - 3:nweights + 4i)) for i in eachindex(panel)]
        shapes = (exp(bounded(z[end-2], LOG_SHAPE_BOUNDS...)),
                  exp(bounded(z[end-1], LOG_SHAPE_BOUNDS...)))
        concentration = exp(bounded(z[end], LOG_KAPPA_BOUNDS...))
        return (; weights=z[1:nweights], locals, shapes, concentration)
    end
    function objective(z)
        fit = decode(z)
        maximum(abs, fit.weights) > CLIMATE_GUARD && return 1e12 + sum(abs2, fit.weights)
        return -split_training_mass(panel, phases, fit)
    end

    warm = vcat(saved.weights, reduce(vcat, encode_local.(saved.locals)),
                encode_shape.(collect(fixed_shapes)),
                unbound(log(saved.concentration), LOG_KAPPA_BOUNDS...))
    encoding_error = abs(objective(warm) + fixed_mass)
    @assert encoding_error <= 1e-4
    step = 1e-6
    finite_difference = map(eachindex(warm)) do i
        plus, minus = copy(warm), copy(warm)
        plus[i] += step
        minus[i] -= step
        (objective(plus) - objective(minus)) / (2step)
    end
    gradient_error = maximum(abs, ForwardDiff.gradient(objective, warm) - finite_difference)
    @assert gradient_error <= 2e-5
    println(settings["variant"], ": finite-difference error ", gradient_error)
    flush(stdout)

    # The ordinary fitter's starts have equal shapes in both epochs.
    starts, iterations, seed = (settings[key] for key in ("starts", "maximum_iterations", "seed"))
    rng = Xoshiro(seed)
    initial = map(1:starts) do i
        weights = i == 1 ? zeros(nweights) : 0.2 .* randn(rng, nweights)
        susceptible = (0.3, 0.6, 0.8)[mod1(i, 3)]
        history = (1e-5, 1e-4, 1e-3)[mod1(i, 3)]
        z = copy(weights)
        for row in panel
            nuisance = [log(1.8), susceptible, log(history), -5.0]
            means, _ = fit_expected_reports(row, weights, nuisance, true)
            observed = sum(Geo.is_japan(row.id) ? obs.cases : obs.positives for obs in row.observations)
            nuisance[4] = clamp(nuisance[4] + log(observed / sum(means)), -18, -0.1)
            append!(z, encode_local(nuisance))
        end
        shape = encode_shape((15.0, 5.0, 40.0)[mod1(i, 3)])
        concentration = unbound(log((350.0, 20.0, 5000.0)[mod1(i, 3)]), LOG_KAPPA_BOUNDS...)
        push!(z, shape, shape, concentration)
    end
    push!(initial, warm)
    best, runs = fit_model(objective, decode, initial; iterations)
    @assert best.gradient_maximum <= GRADIENT_LIMIT
    exact_mass = split_training_mass(panel, phases, best; exact=true)
    @assert isapprox(exact_mass, best.score; atol=1e-6, rtol=0)
    @assert exact_mass >= fixed_mass - 1e-7
    record = Dict(
        "seed" => seed, "seeded_starts" => starts, "initial_iteration_budget" => iterations,
        "warm_encoding_error" => encoding_error, "finite_difference_step" => step,
        "forwarddiff_maximum_error" => gradient_error,
        "shapes" => collect(best.shapes), "late_to_early_ratio" => best.shapes[2] / best.shapes[1],
        "pcr_concentration" => best.concentration, "training_mass" => exact_mass,
        "optimizer_objective" => -best.score, "exact_likelihood_discrepancy" => abs(exact_mass - best.score),
        "selected_start" => argmax([run.score for run in runs]),
        "gradient_maximum" => best.gradient_maximum, "iterations" => best.iterations,
        "encoded_endpoint" => best.z,
        "start_diagnostics" => [Dict("start" => i, "objective" => -run.score,
                                     "gradient_maximum" => run.gradient_maximum, "iterations" => run.iterations)
                                for (i, run) in enumerate(runs)])
    println(settings["variant"], ": joint training mass ", exact_mass, ", gradient ", best.gradient_maximum)
    flush(stdout)
    return (; best, record)
end

function fit_epochs(raw_panel, ref, directory, variant, input_digests; fixed_only)
    (; fit_record, parameters) = read_pilot_tuning_fit(directory)
    @assert fit_record["variant"] == variant && fit_record["locations"] == collect(IDS)
    @assert fit_record["japan_law"] == "nb2_offset" && fit_record["pcr_law"] == "beta_binomial"
    @assert fit_record["lag_days"] == 0 && fit_record["screen"] == "baseline"
    @assert fit_record["history_max"] == HISTORY_MAX == 0.02
    @assert fit_record["selected_fit"]["gradient_maximum"] <= GRADIENT_LIMIT
    @assert vec(ref.centre) ≈ fit_record["weather_mean"] && vec(ref.scale) ≈ fit_record["weather_sd"]
    @assert fit_record["weather_sha256"] == Geo.REGIONAL_SHA
    @assert all(row -> fit_record["demography_sha256"][row.id] == row.demography_sha256, raw_panel)
    check_tuning_training_input(fit_record, input_digests)

    panel = training_fit_panel(raw_panel, variant)
    phases = [epoch.(row.rows) for row in panel]
    japan = [Tuple{JapanObservation,Float64}[] for _ in 1:2]
    @assert sum(row -> length(row.rows), panel) == 830
    cutoff_starts = Dict{String,String}()
    for (row, epochs) in zip(panel, phases)
        Geo.is_japan(row.id) || continue
        @assert count(==(1), epochs) == 182 && count(==(2), epochs) == 25
        cutoff_starts[row.id] = row.rows[findfirst(==(2), epochs)]["week_start"]
        prediction = fixed_fit_predictions(row, parameters, fit_record)
        @assert population_balance_error(prediction.trajectory, row.demo) < 1e-10
        for (obs, mean, e) in zip(row.observations, prediction.means, epochs)
            push!(japan[e], (obs, mean))
        end
    end
    @assert all(==("2016-07-04"), values(cutoff_starts))
    shape, concentration = (parameters[key] for key in ("japan_nb2_shape", "pcr_concentration"))
    early, late, full = conditional_shape.((japan[1], japan[2], vcat(japan...)))
    @assert isapprox(shape, full.shape; rtol=1e-4)

    locals = map(panel) do row
        local_fit = parameters["locations"][row.id]
        history = local_fit["daily_prehistory_fraction"]
        susceptible = local_fit["opening_susceptible_fraction"] / (1 - history * mean_delay(MODEL.recovery))
        [local_fit["log_intercept"], susceptible, log(history), log(local_fit["reporting_scale"])]
    end
    saved = (; weights=parameters["weights"], locals, shape, concentration)
    nested = (; saved..., shapes=(shape, shape))
    nested_error = abs(split_training_mass(panel, phases, nested) + training_objective(panel, saved, true))
    @assert nested_error == 0
    original_mass = split_training_mass(panel, phases, nested; exact=true)
    @assert isapprox(original_mass, fit_record["selected_fit"]["log_likelihood"]; atol=1e-6, rtol=0)
    fixed_shapes = (early.shape, late.shape)
    fixed_mass = split_training_mass(panel, phases, (; saved..., shapes=fixed_shapes); exact=true)
    @assert isapprox(fixed_mass - original_mass, early.mass + late.mass - full.mass; atol=1e-6, rtol=0)
    println(variant, ": fixed shapes ", fixed_shapes, ", split gain ", fixed_mass - original_mass)
    flush(stdout)

    record = Dict(
        "variant" => variant, "saved_parameters_sha256" => digest(joinpath(directory, "parameters.toml")),
        "saved_run_sha256" => digest(joinpath(directory, "run.toml")),
        "saved_settings" => fit_record["run_configuration"], "saved_selected_fit" => fit_record["selected_fit"],
        "saved_shape" => shape, "saved_pcr_concentration" => concentration,
        "saved_training_mass" => original_mass, "nested_objective_error" => nested_error,
        "fixed_shapes" => collect(fixed_shapes), "fixed_late_to_early_ratio" => late.shape / early.shape,
        "fixed_japan_masses" => [early.mass, late.mass], "fixed_training_mass" => fixed_mass,
        "conditional_gradient_maxima_early_late_full" => [early.gradient, late.gradient, full.gradient],
        "conditional_full_shape" => full.shape, "cutoff_native_week_start" => cutoff_starts)
    joint = fixed_only ? nothing : fit_joint(panel, phases, saved, fixed_shapes, fixed_mass, fit_record)
    joint === nothing || (record["joint"] = joint.record)
    return (; fit_record, parameters, shape, fixed_shapes, joint, record)
end

function japan_tuning_rows(observations, weather, fit)
    (; panel, observation_digests) =
        load_pilot_tuning_fit(observations, weather, fit.fit_record, fit.parameters)
    rows = map(filter(row -> Geo.is_japan(row.id), panel)) do row
        original = fixed_fit_predictions(row, fit.parameters, fit.fit_record)
        @assert population_balance_error(original.trajectory, row.demo) < 1e-10
        joint_means = if fit.joint === nothing
            nothing
        else
            best = fit.joint.best
            nuisance = best.locals[findfirst(==(row.id), IDS)]
            means, trajectory = fit_expected_reports(row, best.weights, nuisance, true)
            @assert population_balance_error(trajectory, row.demo) < 1e-10
            means
        end
        tuning = findall(r -> r["strict_period"] == "tune", row.rows)
        @assert length(tuning) == 52
        weeks = [(row.id, Date(row.rows[i]["week_start"]), Date(row.rows[i]["week_end"]),
                  row.observations[i].cases, row.observations[i].sites.network_sites) for i in tuning]
        saved_means = original.means[tuning]
        return (; id=row.id, weeks, saved_means, observations=row.observations[tuning],
                joint_means=joint_means === nothing ? nothing : joint_means[tuning])
    end
    return (; rows, observation_digests)
end

japan_score(row, means, shape) = sum(exact_training_mass(obs, mean, (; shape))
                                    for (obs, mean) in zip(row.observations, means))

started = now(UTC)
fixed_only = first(ARGS) == "--fixed-only"
observation_args = fixed_only ? ARGS[2:end] : ARGS
observations, (weather, harmonic, linear, output) = fit_observation_args(observation_args; tuning=true)
@assert observations isa RetainedObservationFiles && !ispath(output)
training = fit_observations(observations, "baseline", IDS)
raw_panel, ref = build_pilot_panel(training, Geo.read_weather(weather), 0, IDS)
h = fit_epochs(raw_panel, ref, harmonic, "no_climate", training.digests; fixed_only)
l = fit_epochs(raw_panel, ref, linear, "linear", training.digests; fixed_only)
hs = japan_tuning_rows(observations, weather, h)
ls = japan_tuning_rows(observations, weather, l)
@assert hs.observation_digests == ls.observation_digests

mkdir(output)
open(joinpath(output, "scores.csv"), "w") do io
    csv(io, "location", "comparison", "harmonic_shape", "linear_shape",
        "harmonic_log_score", "linear_log_score", "linear_gain", "weeks")
    for (harmonic_row, linear_row) in zip(hs.rows, ls.rows)
        @assert harmonic_row.weeks == linear_row.weeks
        h_late, l_late = h.fixed_shapes[2], l.fixed_shapes[2]
        for (label, h_shape, l_shape) in (("saved", h.shape, l.shape), ("late", h_late, l_late),
                ("late_harmonic_common", h_late, h_late), ("late_linear_common", l_late, l_late))
            a = japan_score(harmonic_row, harmonic_row.saved_means, h_shape)
            b = japan_score(linear_row, linear_row.saved_means, l_shape)
            csv(io, harmonic_row.id, label, h_shape, l_shape, a, b, b - a, length(harmonic_row.weeks))
        end
        if !fixed_only
            h_shape, l_shape = h.joint.best.shapes[2], l.joint.best.shapes[2]
            a = japan_score(harmonic_row, harmonic_row.joint_means, h_shape)
            b = japan_score(linear_row, linear_row.joint_means, l_shape)
            csv(io, harmonic_row.id, "joint_late", h_shape, l_shape, a, b, b - a, length(harmonic_row.weeks))
        end
    end
end
open(joinpath(output, "run.toml"), "w") do io
    TOML.print(io, Dict{String,Any}(hs.observation_digests..., "synthetic" => false,
        "commit" => readchomp(`git rev-parse HEAD`), "fixed_only" => fixed_only,
        "tracked_changes" => !isempty(readchomp(`git status --porcelain --untracked-files=no`)),
        "script_sha256" => digest(@__FILE__), "julia" => string(VERSION), "threads" => Threads.nthreads(),
        "blas_threads" => BLAS.get_num_threads(),
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        "weather_sha256" => Geo.REGIONAL_SHA,
        "demography_sha256" => Dict(row.id => row.demography_sha256 for row in raw_panel),
        "training_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
        "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
        "fitted_locations" => collect(IDS), "training_weeks" => 830,
        "japan_training_weeks_by_epoch_per_location" => [182, 25], "cutoff" => string(CUTOFF),
        "scored_locations" => getproperty.(hs.rows, :id), "tuning_weeks_per_location" => 52,
        "japan_nb2_bounds" => collect(JAPAN_SHAPE_BOUNDS), "pcr_bounds" => collect(KAPPA_BOUNDS),
        "conditional_grid_points" => GRID_POINTS, "gradient_tolerance" => GRADIENT_LIMIT,
        "conditional_optimizer" => "grid bracketing and Brent refinement of log shape",
        "joint_optimizer" => "L-BFGS, BFGS and Newton trust-region polish using ForwardDiff",
        "fits" => [h.record, l.record], "scores_sha256" => digest(joinpath(output, "scores.csv")),
        "started_at_utc" => started, "finished_at_utc" => now(UTC)); sorted=true)
end
JULIA
julia --startup-file=no --threads=4 --project=environments/pilot-profile "$recipe" \
  --retained-observations "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" \
  "$HARMONIC_FIT" "$LINEAR_FIT" "$OUTPUT"
cat "$OUTPUT/scores.csv"
```

</details>
