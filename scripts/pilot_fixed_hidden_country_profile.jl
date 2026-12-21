#!/usr/bin/env julia
# Conditional profile of the saved four-unit mixed readout on native training weeks.
include("pilot_tuning_score.jl")

const FIXED_HIDDEN_MULTIPLIERS = (1.0, 0.5, 0.0, 1.5)
const FIXED_HIDDEN_SEED_TOL = 1e-6
const FIXED_HIDDEN_GRADIENT_TOL = 1e-4

struct FixedHiddenCountryWeather{Features,Source}
    hidden::Features
    source::Source
end

function fixed_hidden_country_panel(panel, weights)
    units = length(weights) ÷ 5
    hidden = reshape(weights[1:3units], units, 3)
    return map(panel) do row
        source = row.features
        # Center each hidden unit over the very same pooled training reference
        # as the original fit. Centering commutes with the linear readout.
        columns = map(eachrow(hidden)) do unit
            climate_response(reshape(vcat(unit, 1), 1, 4),
                             source.shared.weather, source.shared.reference)
        end
        features = FixedHiddenCountryWeather(permutedims(hcat(columns...)), source)
        return (; row..., features)
    end
end

function model_features(weights, features::FixedHiddenCountryWeather)
    units = size(features.hidden, 1)
    readout = weights[3units+1:4units] .+ features.source.country_sign .* weights[4units+1:5units]
    return readout, features.hidden
end

fit_penalty(weights, features::FixedHiddenCountryWeather, l2, deviation_l2) =
    fit_penalty(weights, features.source, l2, deviation_l2)

function fixed_hidden_country_decoder(weights, nlocations, multiplier)
    units = length(weights) ÷ 5
    decode = training_decoder(units, nlocations, true, true)
    hidden = weights[1:3units]
    deviation = multiplier .* weights[4units+1:5units]
    return z -> begin
        fit = decode(z)
        (; fit..., weights=vcat(hidden, fit.weights, deviation))
    end
end

function fixed_hidden_saved_seed(parameters, ids)
    weights = parameters["weights"]
    units = length(weights) ÷ 5
    z = weights[3units+1:4units]
    for id in ids
        local_fit = parameters["locations"][id]
        history = local_fit["daily_prehistory_fraction"]
        # The stored susceptible fraction includes the prehistory adjustment.
        susceptible = local_fit["opening_susceptible_fraction"] /
                      (1 - history * mean_delay(MODEL.recovery))
        append!(z, encode_local([local_fit["log_intercept"], susceptible, log(history),
                                 log(local_fit["reporting_scale"])]))
    end
    push!(z, unbound(log(parameters["japan_nb2_shape"]), log.(JAPAN_SHAPE_BOUNDS)...))
    push!(z, unbound(log(parameters["pcr_concentration"]), log.(KAPPA_BOUNDS)...))
    return z
end

function fixed_hidden_source_check(fit_record)
    required = (variant="country_mixed_neural", hidden_units=4, lag_days=0, screen="baseline",
                japan_law="nb2_offset", pcr_law="beta_binomial", history_max=HISTORY_MAX,
                local_lower_bounds=LOCAL_LOWER, local_upper_bounds=LOCAL_UPPER,
                japan_shape_bounds=collect(JAPAN_SHAPE_BOUNDS),
                pcr_concentration_bounds=collect(KAPPA_BOUNDS), pcr_background="reported_tests")
    all(get(fit_record, string(key), nothing) == value for (key, value) in pairs(required)) &&
        Set(fit_record["locations"]) == Set(IDS) ||
        throw(ArgumentError("expected the all-location four-unit mixed fit with baseline laws and bounds"))
    selected = fit_record["selected_fit"]
    selected["converged"] === true &&
        0 <= selected["gradient_maximum"] <= FIXED_HIDDEN_GRADIENT_TOL ||
        throw(ArgumentError("the saved mixed fit failed the gradient criterion"))
    return nothing
end

function fixed_hidden_scores(panel, fit)
    return map(zip(panel, fit.locals)) do (row, nuisance)
        means, trajectory = fit_expected_reports(row, fit.weights, nuisance, true)
        population_balance_error(trajectory, row.demo) < 1e-10 ||
            error("Population balance failed for $(row.id)")
        log_likelihood = sum(exact_training_mass(obs, mean, fit)
                             for (obs, mean) in zip(row.observations, means))
        (; id=row.id, weeks=length(row.weeks), log_likelihood)
    end
end

function check_fixed_hidden_seed(panel, source, source_locations, seed, loss, decode)
    gradient = maximum(abs, ForwardDiff.gradient(loss, seed))
    scores = fixed_hidden_scores(panel, decode(seed))
    objective = loss(seed)
    saved = Dict(row["location_id"] => row for row in source_locations)
    for row in scores
        expected = saved[row.id]
        row.weeks == parse(Int, expected["training_weeks"]) &&
            isapprox(row.log_likelihood, parse(Float64, expected["log_likelihood"]);
                     atol=FIXED_HIDDEN_SEED_TOL, rtol=0) ||
            error("The retained panel could not reproduce the saved likelihood at multiplier 1 for $(row.id).")
    end
    log_likelihood = sum(r.log_likelihood for r in scores)
    isapprox(log_likelihood, source["log_likelihood"]; atol=FIXED_HIDDEN_SEED_TOL, rtol=0) &&
        isapprox(objective, source["objective"]; atol=FIXED_HIDDEN_SEED_TOL, rtol=0) &&
        gradient <= FIXED_HIDDEN_GRADIENT_TOL ||
        error("Could not reproduce a stationary saved fit at multiplier 1: " *
              "log likelihood = $log_likelihood, objective = $objective, max |gradient| = $gradient.")
    return (; objective, log_likelihood, gradient)
end

function fit_fixed_hidden_country_profiles(panel, parameters, source, source_locations;
                                           starts=8, iterations=1000, seed=SEED)
    weights = parameters["weights"]
    l2, deviation_l2 = source["l2_penalty"], source["deviation_l2_penalty"]
    initial = fixed_hidden_saved_seed(parameters, [row.id for row in panel])
    loss(fit) = training_objective(panel, fit, true; l2_penalty=l2, deviation_l2_penalty=deviation_l2)
    saved_decode = fixed_hidden_country_decoder(weights, length(panel), 1)
    seed_match = check_fixed_hidden_seed(panel, source["selected_fit"], source_locations,
                                        initial, z -> loss(saved_decode(z)), saved_decode)
    rng = Xoshiro(seed)
    results = NamedTuple[]
    for multiplier in FIXED_HIDDEN_MULTIPLIERS
        decode = fixed_hidden_country_decoder(weights, length(panel), multiplier)
        f(z) = loss(decode(z))
        anchors = [initial]
        start_kinds = ["saved"]
        if !isempty(results) && starts > 1
            previous = argmin(r -> abs(r.multiplier - multiplier), results)
            push!(anchors, previous.fit.z)
            push!(start_kinds, "nearest_profile")
        end
        initial_values = copy(anchors)
        for i in 1:(starts - length(anchors))
            anchor = anchors[mod1(i, length(anchors))]
            jitter = i <= (starts - length(anchors)) ÷ 2 ? 0.05 : 0.2
            push!(initial_values, anchor .+ jitter .* randn(rng, length(anchor)))
            push!(start_kinds, "jitter")
        end
        fit, runs = fit_model(f, decode, initial_values; iterations)
        scores = fixed_hidden_scores(panel, fit)
        penalty = fit_penalty(fit.weights, first(panel).features, l2, deviation_l2)
        total = sum(r.log_likelihood for r in scores)
        isapprox(-total + penalty, -fit.score; atol=FIXED_HIDDEN_SEED_TOL, rtol=0) ||
            error("Fast and exact likelihoods disagree at multiplier $multiplier")
        println("Multiplier $multiplier: objective = $(-fit.score), training log likelihood = $total, " *
                "max |gradient| = $(fit.gradient_maximum)")
        flush(stdout)
        start_objectives = sort([-run.score for run in runs])
        best_three_spread = start_objectives[min(3, length(runs))] - first(start_objectives)
        push!(results, (; multiplier, fit, runs, start_kinds, scores, penalty, total, best_three_spread))
    end
    return sort!(results; by=r -> r.multiplier), seed_match
end

function write_fixed_hidden_country_profiles(output, results, record)
    open(joinpath(output, "profile.csv"), "w") do io
        csv(io, "multiplier", "objective", "training_log_likelihood", "penalty",
            "max_abs_gradient", "converged", "best_three_start_objective_spread",
            "japan_nb2_shape", "pcr_concentration")
        for r in results
            csv(io, r.multiplier, -r.fit.score, r.total, r.penalty, r.fit.gradient_maximum,
                r.fit.gradient_maximum <= FIXED_HIDDEN_GRADIENT_TOL, r.best_three_spread,
                r.fit.shape, r.fit.concentration)
        end
    end
    open(joinpath(output, "locations.csv"), "w") do io
        csv(io, "multiplier", "location_id", "training_weeks", "training_log_likelihood")
        for r in results, row in r.scores
            csv(io, r.multiplier, row.id, row.weeks, row.log_likelihood)
        end
    end
    record["profiles"] = [Dict(
        "multiplier" => r.multiplier, "selected_iterations" => r.fit.iterations,
        "selected_objective" => -r.fit.score, "selected_gradient_maximum" => r.fit.gradient_maximum,
        "best_three_start_objective_spread" => r.best_three_spread, "selected_free_parameters" => r.fit.z,
        "start_diagnostics" => [Dict(
            "start" => i, "kind" => r.start_kinds[i], "objective" => -run.score,
            "gradient_maximum" => run.gradient_maximum, "iterations" => run.iterations,
            "converged" => run.gradient_maximum <= FIXED_HIDDEN_GRADIENT_TOL,
        ) for (i, run) in enumerate(r.runs)],
    ) for r in results]
    record["output_sha256"] = Dict(file => digest(joinpath(output, file))
                                    for file in ("profile.csv", "locations.csv"))
    open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
end

function mixed_profile_inputs(fit_directory, training_csv, demography, weather_path)
    fit_text, parameters_text, locations_text =
        map(file -> read(joinpath(fit_directory, file), String),
            ("run.toml", "parameters.toml", "locations.csv"))
    source, parameters = TOML.parse(fit_text), TOML.parse(parameters_text)
    check_pilot_tuning_fit(fit_directory, source, parameters)
    fixed_hidden_source_check(source)
    inputs = fit_observations(RetainedObservationFiles(demography, training_csv, nothing), "baseline", IDS)
    # Older M2 fits recorded the weekly bundle digest, not the retained export
    # digest. The per-location likelihood and week-count gate below qualifies
    # their reconstruction from the isolated export.
    if haskey(source, "training_observations_sha256")
        check_tuning_training_input(source, inputs.digests)
    end
    source["weather_sha256"] == Geo.REGIONAL_SHA ||
        throw(ArgumentError("saved fit did not use the pinned regional weather"))
    weather = Geo.read_weather(weather_path)
    raw, ref = build_pilot_panel(inputs, weather, 0, IDS)
    vec(ref.centre) ≈ source["weather_mean"] && vec(ref.scale) ≈ source["weather_sd"] ||
        throw(ArgumentError("weather scaling differs from the saved training fit"))
    all(row -> row.demography_sha256 == source["demography_sha256"][row.id], raw) ||
        throw(ArgumentError("demography differs from the saved training fit"))
    panel = training_fit_panel(raw, source["variant"]; hidden_units=source["hidden_units"],
                               reference=ref.standardised)
    return (; panel, weather, inputs, parameters, source, fit_text, parameters_text, locations_text)
end

function run_fixed_hidden_country_profile(fit_directory, training_csv, demography, weather_path, output;
                                          starts=8, iterations=1000, seed=SEED)
    ispath(output) && throw(ArgumentError("choose a new output directory"))
    starts > 0 && iterations > 0 && seed >= 0 ||
        throw(ArgumentError("starts and iterations must be positive and the seed nonnegative"))
    started = now(UTC)
    (; panel, inputs, parameters, source, fit_text, parameters_text, locations_text) =
        mixed_profile_inputs(fit_directory, training_csv, demography, weather_path)
    panel = fixed_hidden_country_panel(panel, parameters["weights"])
    results, seed_match = fit_fixed_hidden_country_profiles(panel, parameters, source, plain_csv(locations_text);
                                                            starts, iterations, seed)
    record = Dict{String,Any}(
        "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
        "julia" => string(VERSION), "synthetic" => false, "training_only" => true,
        "started_at_utc" => started, "finished_at_utc" => now(UTC),
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        inputs.digests..., "weather_sha256" => Geo.REGIONAL_SHA,
        "source_fit_run_sha256" => bytes2hex(sha256(fit_text)),
        "source_fit_parameters_sha256" => bytes2hex(sha256(parameters_text)),
        "source_fit_locations_sha256" => bytes2hex(sha256(locations_text)),
        "source_fit" => source,
        "starts" => starts, "maximum_iterations" => iterations, "seed" => seed,
        "threads" => Threads.nthreads(),
        "optimizer" => "L-BFGS, BFGS and Newton trust-region polish with ForwardDiff",
        "gradient_tolerance" => FIXED_HIDDEN_GRADIENT_TOL, "seed_match_tolerance" => FIXED_HIDDEN_SEED_TOL,
        "profile_order" => collect(FIXED_HIDDEN_MULTIPLIERS),
        "saved_seed_match" => Dict(string(k) => v for (k, v) in pairs(seed_match)),
    )
    destination = abspath(output)
    mktempdir(mkpath(dirname(destination))) do temp
        dir = mkdir(joinpath(temp, "profile"))
        write_fixed_hidden_country_profiles(dir, results, record)
        mv(dir, destination)
    end
    return (; results, seed_match)
end

if abspath(PROGRAM_FILE) == @__FILE__
    BLAS.set_num_threads(1)
    length(ARGS) == 5 || throw(ArgumentError(
        "usage: pilot_fixed_hidden_country_profile.jl FIT_DIRECTORY TRAINING_CSV DEMOGRAPHY REGIONAL_WEATHER_CSV NEW_OUTPUT"))
    run_fixed_hidden_country_profile(ARGS...)
end
