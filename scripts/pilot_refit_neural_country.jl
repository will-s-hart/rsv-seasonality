#!/usr/bin/env julia
# Cross-start comparison of the saved four-unit neural fits on training weeks.
include("pilot_fixed_hidden_country_profile.jl")

const COUNTRY_REFIT_UNITS = 4
const COUNTRY_REFIT_L2 = 0.1
const COUNTRY_REFIT_DEVIATION_L2 = 0.4
const COUNTRY_REFIT_ITERATIONS = 1000

function country_refit_source(directory, variant, inputs, raw, ref)
    source, parameters = read_pilot_tuning_fit(directory)
    required = (variant=variant, hidden_units=COUNTRY_REFIT_UNITS, l2_penalty=COUNTRY_REFIT_L2,
                lag_days=0, japan_law="nb2_offset", pcr_law="beta_binomial", history_max=HISTORY_MAX,
                local_lower_bounds=LOCAL_LOWER, local_upper_bounds=LOCAL_UPPER,
                japan_shape_bounds=collect(JAPAN_SHAPE_BOUNDS),
                pcr_concentration_bounds=collect(KAPPA_BOUNDS), pcr_background="reported_tests",
                weather_sha256=Geo.REGIONAL_SHA)
    all(source[string(key)] == value for (key, value) in pairs(required)) &&
        Set(source["locations"]) == Set(IDS) &&
        vec(ref.centre) ≈ source["weather_mean"] && vec(ref.scale) ≈ source["weather_sd"] &&
        all(row -> row.demography_sha256 == source["demography_sha256"][row.id], raw) ||
        throw(ArgumentError("saved $variant fit does not match the training recipe"))
    if variant == "country_mixed_neural"
        source["deviation_l2_penalty"] == COUNTRY_REFIT_DEVIATION_L2 ||
            throw(ArgumentError("saved mixed fit must use country L2 of 0.4"))
    end
    if haskey(source, "training_observations_sha256")
        check_tuning_training_input(source, inputs.digests)
    end
    source["selected_fit"]["converged"] === true ||
        throw(ArgumentError("saved $variant fit did not pass the gradient criterion"))
    locations = plain_csv(read(joinpath(directory, "locations.csv"), String))
    digests = Dict(file => digest(joinpath(directory, file))
                   for file in ("run.toml", "parameters.toml", "locations.csv"))
    z = copy(parameters["weights"])
    for row in raw
        local_fit = parameters["locations"][row.id]
        history = local_fit["daily_prehistory_fraction"]
        susceptible = local_fit["opening_susceptible_fraction"] /
                      (1 - history * mean_delay(MODEL.recovery))
        append!(z, encode_local([local_fit["log_intercept"], susceptible, log(history),
                                 log(local_fit["reporting_scale"])]))
    end
    push!(z, unbound(log(parameters["japan_nb2_shape"]), log.(JAPAN_SHAPE_BOUNDS)...))
    push!(z, unbound(log(parameters["pcr_concentration"]), log.(KAPPA_BOUNDS)...))
    return (; record=source, locations, digests, z)
end

function country_refit_problem(raw, ref, variant)
    panel = training_fit_panel(raw, variant; hidden_units=COUNTRY_REFIT_UNITS, reference=ref.standardised)
    nweights = maximum(first(panel).weights)
    decode = training_decoder(nweights, length(panel), true, true)
    loss(z) = training_objective(panel, decode(z), true;
                                 l2_penalty=COUNTRY_REFIT_L2, deviation_l2_penalty=COUNTRY_REFIT_DEVIATION_L2)
    return (; panel, decode, loss)
end

function country_refit_evaluate(name, problem, z, gradient; iterations=0, gradient_scope="all_free")
    fit = problem.decode(z)
    locations = fixed_hidden_scores(problem.panel, fit)
    likelihood = sum(row.log_likelihood for row in locations)
    penalty = fit_penalty(fit.weights, first(problem.panel).features,
                          COUNTRY_REFIT_L2, COUNTRY_REFIT_DEVIATION_L2)
    objective = problem.loss(z)
    isapprox(objective, -likelihood + penalty; atol=FIXED_HIDDEN_SEED_TOL, rtol=0) ||
        error("Fast and exact likelihoods disagree at $name")
    qualified = gradient <= FIXED_HIDDEN_GRADIENT_TOL
    max_weight = maximum(abs, fit.weights)
    println("$name: objective=$objective, log likelihood=$likelihood, penalty=$penalty, " *
            "max |gradient|=$gradient, max |weight|=$max_weight")
    flush(stdout)
    return (; name, z, locations, likelihood, penalty, objective, gradient, gradient_scope,
            max_weight, qualified, iterations)
end

function country_refit_check_saved(candidate, source)
    expected = source.record["selected_fit"]
    isapprox(candidate.objective, expected["objective"]; atol=FIXED_HIDDEN_SEED_TOL, rtol=0) &&
        isapprox(candidate.likelihood, expected["log_likelihood"]; atol=FIXED_HIDDEN_SEED_TOL, rtol=0) &&
        candidate.qualified || error("Could not reconstruct the qualified $(candidate.name) fit")
    saved = Dict(row["location_id"] => row for row in source.locations)
    for row in candidate.locations
        row.weeks == parse(Int, saved[row.id]["training_weeks"]) &&
            isapprox(row.log_likelihood, parse(Float64, saved[row.id]["log_likelihood"]);
                     atol=FIXED_HIDDEN_SEED_TOL, rtol=0) ||
            error("Saved $(candidate.name) likelihood or week count differs for $(row.id)")
    end
end

function country_refit_continue(name, problem, z)
    starting_objective = problem.loss(z)
    fit, runs = fit_model(problem.loss, problem.decode, [z]; iterations=COUNTRY_REFIT_ITERATIONS)
    endpoint = country_refit_evaluate(name, problem, fit.z, fit.gradient_maximum; iterations=fit.iterations)
    start = only(runs)
    return (; endpoint..., starting_objective, start)
end

function write_country_refit(output, endpoints, record)
    open(joinpath(output, "endpoints.csv"), "w") do io
        csv(io, "endpoint", "objective", "training_log_likelihood", "penalty",
            "max_abs_gradient", "gradient_scope", "max_abs_weight", "qualified", "iterations")
        for r in endpoints
            csv(io, r.name, r.objective, r.likelihood, r.penalty, r.gradient, r.gradient_scope,
                r.max_weight, r.qualified, r.iterations)
        end
    end
    open(joinpath(output, "locations.csv"), "w") do io
        csv(io, "endpoint", "location_id", "training_weeks", "training_log_likelihood")
        for r in endpoints, row in r.locations
            csv(io, r.name, row.id, row.weeks, row.log_likelihood)
        end
    end
    record["output_sha256"] = Dict(file => digest(joinpath(output, file))
                                    for file in ("endpoints.csv", "locations.csv"))
    open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
end

function run_country_refit(shared_dir, mixed_dir, fixed_dir, training_csv, demography, weather_path, output)
    ispath(output) && throw(ArgumentError("choose a new output directory"))
    started = now(UTC)
    inputs = fit_observations(RetainedObservationFiles(demography, training_csv, nothing), "baseline", IDS)
    raw, ref = build_pilot_panel(inputs, Geo.read_weather(weather_path), 0, IDS)
    shared = country_refit_problem(raw, ref, "shared_neural")
    mixed = country_refit_problem(raw, ref, "country_mixed_neural")
    shared_source = country_refit_source(shared_dir, "shared_neural", inputs, raw, ref)
    mixed_source = country_refit_source(mixed_dir, "country_mixed_neural", inputs, raw, ref)
    shared_saved = country_refit_evaluate("shared_saved", shared, shared_source.z,
        maximum(abs, ForwardDiff.gradient(shared.loss, shared_source.z)))
    mixed_saved = country_refit_evaluate("mixed_saved", mixed, mixed_source.z,
        maximum(abs, ForwardDiff.gradient(mixed.loss, mixed_source.z)))
    country_refit_check_saved(shared_saved, shared_source)
    country_refit_check_saved(mixed_saved, mixed_source)

    fixed_path = joinpath(fixed_dir, "run.toml")
    fixed = TOML.parsefile(fixed_path)
    fixed["training_only"] === true && fixed["synthetic"] === false &&
        fixed["training_observations_sha256"] == inputs.digests["training_observations_sha256"] &&
        fixed["source_fit_parameters_sha256"] == mixed_source.digests["parameters.toml"] &&
        fixed["source_fit_run_sha256"] == mixed_source.digests["run.toml"] ||
        throw(ArgumentError("expected the matched fixed-basis profile of the saved mixed fit"))
    zero_point = only(filter(p -> iszero(p["multiplier"]), fixed["profiles"]))
    units = COUNTRY_REFIT_UNITS
    fixed_seed = vcat(mixed_source.z[1:3units], zero_point["selected_free_parameters"])
    fixed_gradient = ForwardDiff.gradient(shared.loss, fixed_seed)
    fixed_anchor = country_refit_evaluate("fixed_equality", shared, fixed_seed,
                                         maximum(abs, fixed_gradient[3units+1:end]);
                                         gradient_scope="fixed_hidden")
    fixed_anchor.qualified &&
        isapprox(fixed_anchor.objective, zero_point["selected_objective"]; atol=FIXED_HIDDEN_SEED_TOL, rtol=0) ||
        error("The retained fixed-basis equality point did not reproduce")

    projected = vcat(mixed_source.z[1:4units], mixed_source.z[5units+1:end])
    from_fixed_task = Threads.@spawn country_refit_continue("shared_from_fixed_equality", shared, fixed_seed)
    from_mixed = country_refit_continue("shared_from_mixed", shared, projected)
    from_fixed = fetch(from_fixed_task)
    shared_refits = (from_fixed, from_mixed)
    lowest_shared = argmin(r -> r.objective, (shared_saved, shared_refits...))
    # Reinitialize the optimizer once if a better objective still misses the gradient cutoff.
    if !lowest_shared.qualified
        restart = country_refit_continue("restart_" * lowest_shared.name, shared, lowest_shared.z)
        shared_refits = (shared_refits..., restart)
    end
    best_shared = argmin(r -> r.objective, filter(r -> r.qualified, (shared_saved, shared_refits...)))
    embedded = vcat(best_shared.z[1:4units], zeros(eltype(best_shared.z), units), best_shared.z[4units+1:end])
    isapprox(mixed.loss(embedded), best_shared.objective; atol=FIXED_HIDDEN_SEED_TOL, rtol=0) ||
        error("The zero-deviation embedding changed the shared objective")
    from_shared = country_refit_continue("mixed_from_shared", mixed, embedded)
    best_mixed = argmin(r -> r.objective, filter(r -> r.qualified, (mixed_saved, from_shared)))

    endpoints = (fixed_anchor, shared_saved, shared_refits..., mixed_saved, from_shared)
    record = Dict{String,Any}(
        "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
        "julia" => string(VERSION), "synthetic" => false, "training_only" => true,
        "started_at_utc" => started, "finished_at_utc" => now(UTC),
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        inputs.digests..., "weather_sha256" => Geo.REGIONAL_SHA,
        "demography_sha256" => Dict(row.id => row.demography_sha256 for row in raw),
        "shared_source_sha256" => shared_source.digests, "mixed_source_sha256" => mixed_source.digests,
        "fixed_profile_sha256" => digest(fixed_path),
        "training_recipe" => shared_source.record, "deviation_l2_penalty" => COUNTRY_REFIT_DEVIATION_L2,
        "maximum_iterations" => COUNTRY_REFIT_ITERATIONS, "starts_per_continuation" => 1,
        "shared_restart_limit" => 1, "threads" => Threads.nthreads(), "climate_weight_guard" => CLIMATE_GUARD,
        "optimizer" => "L-BFGS, BFGS and Newton trust-region polish with ForwardDiff",
        "gradient_tolerance" => FIXED_HIDDEN_GRADIENT_TOL,
        "best_shared" => best_shared.name, "best_mixed" => best_mixed.name,
        "start_diagnostics" => [Dict(
            "endpoint" => r.name, "starting_objective" => r.starting_objective,
            "objective" => -r.start.score, "gradient_maximum" => r.start.gradient_maximum,
            "converged" => r.start.gradient_maximum <= FIXED_HIDDEN_GRADIENT_TOL,
            "iterations" => r.start.iterations, "polished_objective" => r.objective,
            "polished_gradient_maximum" => r.gradient, "polished_converged" => r.qualified,
            "polished_iterations" => r.iterations,
        ) for r in (shared_refits..., from_shared)],
    )
    destination = abspath(output)
    mktempdir(mkpath(dirname(destination))) do temp
        dir = mkdir(joinpath(temp, "refit"))
        write_country_refit(dir, endpoints, record)
        mv(dir, destination)
    end
    return (; best_shared, best_mixed)
end

if abspath(PROGRAM_FILE) == @__FILE__
    BLAS.set_num_threads(1)
    length(ARGS) == 7 || throw(ArgumentError(
        "usage: pilot_refit_neural_country.jl SHARED_FIT MIXED_FIT FIXED_PROFILE TRAINING_CSV DEMOGRAPHY REGIONAL_WEATHER NEW_OUTPUT"))
    run_country_refit(ARGS...)
end
