# Optional integration check on the synthetic pilot design or the retained
# training-only export. Never load the tuning or evaluation observations.
using Test
include("../scripts/pilot_harmonic_starts.jl")
include("location_gradient.jl")

function saved_coordinates(parameters, ids)
    # Some fitted intercepts are closer to a bound than the starting-point
    # clamp in encode_local. Invert the fitted transform without that clamp.
    z = copy(parameters["weights"])
    for id in ids
        p = parameters["locations"][id]
        history = p["daily_prehistory_fraction"]
        opening = p["opening_susceptible_fraction"] / (1 - history * mean_delay(MODEL.recovery))
        x = [p["log_intercept"], opening, log(history), log(p["reporting_scale"])]
        append!(z, log.((x .- LOCAL_LOWER) ./ (LOCAL_UPPER .- x)))
    end
    push!(z, unbound(log(parameters["japan_nb2_shape"]), log.(JAPAN_SHAPE_BOUNDS)...))
    push!(z, unbound(log(parameters["pcr_concentration"]), log.(KAPPA_BOUNDS)...))
    all(isfinite, z) || error("non-finite saved fit coordinate")
    return z
end

function compare_endpoints(panel, a, b)
    reports_error = climate_error = 0.0
    for (i, row) in enumerate(panel)
        means(fit) = first(fit_expected_reports(row, fit.weights, fit.locals[i], true))
        function climate(fit)
            coefficients, features = model_features(fit.weights[row.weights], row.features)
            return features' * coefficients
        end
        expected, effect = means(b), climate(b)
        reports_error = max(reports_error, maximum(abs, means(a) - expected))
        climate_error = max(climate_error, maximum(abs, climate(a) - effect))
        println(row.id, " expected reports ", extrema(expected), " log effect ", extrema(effect))
    end
    return (; reports_error, climate_error)
end

function compare_location_fits(output, retained=nothing, weather=nothing)
    ispath(output) && error("choose a new output directory")
    synthetic = isnothing(retained)
    record = start_record()
    record["synthetic"] = synthetic
    record["training_only"] = true
    record["locations"] = collect(IDS)
    record["models"] = Dict{String,Any}()
    if synthetic
        record["observation_seed"] = 202612171
        record["weather_seed"] = 202612170
        record["teacher"] = "neural"
        fixture = start_fixture(:neural, record["observation_seed"])
        raw = recovery_training_row.(fixture_fold(fixture, IDS))
        ref = Geo.weather_reference(fixture.weather, IDS)
    else
        inputs = fit_observations(retained, "baseline", IDS)
        raw, ref = build_pilot_panel(inputs, Geo.read_weather(weather), 0, IDS)
        merge!(record, inputs.digests)
        record["weather_sha256"] = Geo.REGIONAL_SHA
        record["demography_sha256"] = Dict(row.id => row.demography_sha256 for row in raw)
    end
    record["weeks"] = sum(row -> length(row.weeks), raw)
    for folder in ("m5-blind/fits/temporal/harmonic", "m5-blind/fits/temporal/linear",
                   "m5-secondaries/shared-neural/fit")
        directory = joinpath(ROOT, "data", "pilots", folder)
        (; fit_record, parameters) = read_pilot_tuning_fit(directory)
        @assert fit_record["locations"] == collect(IDS)
        if !synthetic
            check_tuning_training_input(fit_record, inputs.digests)
            @assert record["demography_sha256"] == fit_record["demography_sha256"]
            @assert record["weather_sha256"] == fit_record["weather_sha256"]
        end
        variant = fit_record["variant"]
        panel = training_fit_panel(raw, variant; hidden_units=get(fit_record, "hidden_units", nothing),
                                   reference=ref.standardised)
        f = location_objective(panel, true, true; l2_penalty=get(fit_record, "l2_penalty", 0))
        dense(z) = dense_training_loss(f, z)
        saved = saved_coordinates(parameters, IDS)
        @test f(saved) ≈ dense(saved) rtol=1e-12
        g! = optimizer_gradient(f, saved)
        g = g!(similar(saved), saved)
        difference = maximum(abs, g - ForwardDiff.gradient(dense, saved))
        @test difference < 1e-7
        iterations = fit_record["maximum_iterations"]
        if synthetic
            # Same seeded start, complete daily histories and observation laws.
            start = only(training_starts(panel, f.nweights, true, true; starts=1, seed=SEED))
            reference, _ = fit_model(dense, f.decode, [copy(start)]; iterations)
        else
            @test f(saved) ≈ fit_record["selected_fit"]["objective"] atol=1e-6 rtol=0
            @test maximum(abs, g) <= TRAINING_GRADIENT_TOLERANCE
            reference = (; f.decode(saved)..., score=-f(saved), gradient_maximum=maximum(abs, g))
            start = saved
        end
        fit, runs = fit_model(f, f.decode, [start]; iterations)
        println(variant, " objective ", -fit.score, " change ", fit.score - reference.score,
                " gradient ", fit.gradient_maximum, " maximum derivative difference ", difference)
        errors = compare_endpoints(panel, reference, fit)
        @test fit.score ≈ reference.score atol=1e-6 rtol=0
        @test errors.reports_error < 1e-3
        @test errors.climate_error < 1e-5
        record["models"][variant] = Dict("seed" => SEED, "starts" => 1,
            "initialisation" => synthetic ? "seeded" : "saved fit",
            "maximum_iterations" => iterations, "saved_configuration" => fit_record["run_configuration"],
            "saved_parameters_sha256" => digest(joinpath(directory, "parameters.toml")),
            "saved_record_sha256" => digest(joinpath(directory, "run.toml")),
            "reference_objective" => -reference.score, "reference_gradient" => reference.gradient_maximum,
            "start_diagnostics" => start_diagnostics.(runs), "selected" => start_diagnostics(fit),
            "maximum_gradient_difference" => difference, "maximum_reports_difference" => errors.reports_error,
            "maximum_log_effect_difference" => errors.climate_error)
    end
    record["finished_at_utc"] = now(UTC)
    mkdir(output)
    open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
end

if abspath(PROGRAM_FILE) == @__FILE__
    BLAS.set_num_threads(1)
    if length(ARGS) == 2 && first(ARGS) == "--synthetic"
        compare_location_fits(ARGS[2])
    elseif length(ARGS) == 5 && first(ARGS) == "--retained-observations"
        retained, paths = fit_observation_args(ARGS)
        compare_location_fits(paths[2], retained, paths[1])
    else
        error("use --synthetic NEW_OUTPUT or --retained-observations DEMOGRAPHY TRAINING_CSV WEATHER NEW_OUTPUT")
    end
end
