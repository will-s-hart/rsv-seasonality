#!/usr/bin/env julia
# M7 C5. Use the two committed linear fits and their complete training weeks.
include("pilot_tuning_score.jl")

const SLOPE_FOLDS = ("temporal", "hold-okinawa")
const SLOPE_PROFILE_DROPS = (1.15, 3.0)
const SLOPE_GRID_RADIUS = 7
const SLOPE_GRID_STEP = 4 / SLOPE_GRID_RADIUS
const SLOPE_GRADIENT_LIMIT = 1e-4
const SLOPE_PROFILE_ITERATIONS = 1000

function encode_slope_pin(parameters, locations)
    z = copy(parameters["weights"])
    for id in locations
        p = parameters["locations"][id]
        history = p["daily_prehistory_fraction"]
        opening = p["opening_susceptible_fraction"] / (1 - history * mean_delay(MODEL.recovery))
        append!(z, encode_local([p["log_intercept"], opening, log(history), log(p["reporting_scale"])]))
    end
    push!(z, unbound(log(parameters["japan_nb2_shape"]), log.(JAPAN_SHAPE_BOUNDS)...))
    push!(z, unbound(log(parameters["pcr_concentration"]), log.(KAPPA_BOUNDS)...))
    return z
end

function slope_profile_problem(fold, observations, weather)
    pinned = joinpath(ROOT, "data", "pilots", "m5-blind", "fits", fold, "linear")
    config = read_training_fit_configuration(joinpath(ROOT, "configs/frozen", "linear-$fold.toml"))
    (; fit_record, parameters) = read_pilot_tuning_fit(pinned; expected_config=config)
    locations = fit_record["locations"]
    inputs = fit_observations(observations, fit_record["screen"], locations)
    check_tuning_training_input(fit_record, inputs.digests)
    raw, ref = build_pilot_panel(inputs, weather, fit_record["lag_days"], locations)
    scale = vec(ref.scale)
    scale ≈ fit_record["weather_sd"] && vec(ref.centre) ≈ fit_record["weather_mean"] &&
        all(row -> row.demography_sha256 == fit_record["demography_sha256"][row.id], raw) &&
        fit_record["weather_sha256"] == Geo.REGIONAL_SHA &&
        LOCAL_LOWER == fit_record["local_lower_bounds"] && LOCAL_UPPER == fit_record["local_upper_bounds"] ||
        error("The C5 training recipe must match the pinned $fold linear fit")
    panel = training_fit_panel(raw, "linear")
    decode = training_decoder(2, length(panel), true, true)
    loss(z) = training_objective(panel, decode(z), true; waning=fit_record["daily_waning"])
    z = encode_slope_pin(parameters, locations)
    pin_gradient = maximum(abs, ForwardDiff.gradient(loss, z))
    isapprox(-loss(z), fit_record["selected_fit"]["log_likelihood"]; atol=1e-6, rtol=0) &&
        pin_gradient <= SLOPE_GRADIENT_LIMIT ||
        error("Unable to recover the stationary pinned linear solution for $fold")
    return (; fold, loss, decode, scale, z, pin_gradient, fit_record,
            n_weeks=Dict(row.id => length(row.weeks) for row in panel),
            input_digests=merge(inputs.digests, Dict(
                "fit_run_sha256" => digest(joinpath(pinned, "run.toml")),
                "fit_parameters_sha256" => digest(joinpath(pinned, "parameters.toml")),
                "fit_configuration_sha256" => config.sha256,
            )))
end

function slope_profile_curvature(hessian, scale)
    nuisance = cholesky(Symmetric(hessian[3:end, 3:end]))
    cross = hessian[3:end, 1:2]
    profile_standardised = hessian[1:2, 1:2] - cross' * (nuisance \ cross)
    # Transform the profiled Hessian to raw °C and g/kg coordinates before
    # taking its eigendecomposition. Inverse square roots are axis SEs.
    D = Diagonal(scale)
    profile = (D * profile_standardised * D)
    axes = eigen(Symmetric((profile + profile') / 2))
    all(>(0), axes.values) || error("Profile curvature must be positive along both axes")
    # Fix arbitrary eigenvector signs for reproducible grid coordinates.
    directions = hcat([v[argmax(abs.(v))] < 0 ? -v : v for v in eachcol(axes.vectors)]...)
    se = inv.(sqrt.(axes.values))
    return (; directions, se, eigenvalues=axes.values, nuisance_condition=cond(hessian[3:end, 3:end]))
end

function slope_profile_refit(problem, decode, starts)
    loss(z) = problem.loss(decode(z))
    fit, runs = fit_model(loss, _ -> (;), starts; iterations=SLOPE_PROFILE_ITERATIONS)
    if fit.gradient_maximum > SLOPE_GRADIENT_LIMIT
        # The last trust-region step can stop once the score change is below
        # numerical resolution. Accept a local Newton step when the score is
        # preserved to that precision and the free-parameter gradient improves.
        H = cholesky(Symmetric(ForwardDiff.hessian(loss, fit.z)); check=false)
        if isposdef(H)
            z = fit.z - H \ ForwardDiff.gradient(loss, fit.z)
            score = -loss(z)
            gradient_maximum = maximum(abs, ForwardDiff.gradient(loss, z))
            if score >= fit.score - 1e-8 && gradient_maximum < fit.gradient_maximum
                fit = (; fit..., z, score, gradient_maximum,
                       converged=gradient_maximum <= SLOPE_GRADIENT_LIMIT, iterations=fit.iterations + 1)
            end
        end
    end
    fit.score >= -minimum(loss, starts) - 1e-7 || error("Lost a feasible C5 training start")
    return (; fit, runs)
end

function slope_profile_point(problem, raw, neighbour, optimum)
    weights = raw .* problem.scale
    decode(nuisance) = vcat(weights, nuisance)
    return slope_profile_refit(problem, decode, [neighbour, optimum])
end

function slope_grid_neighbour(points, point)
    # Only adjacent points on earlier rings are available. Select by training
    # likelihood. Sort first so tied neighbours resolve deterministically.
    adjacent = sort([point + offset for offset in CartesianIndices((-1:1, -1:1))
                     if haskey(points, point + offset)]; by=Tuple)
    return argmax(index -> points[index].fit.score, adjacent)
end

function slope_profile_grid!(points, problem, geometry, radius)
    optimum = problem.z[3:end]
    centre = problem.z[1:2] ./ problem.scale
    transform = geometry.directions * Diagonal(geometry.se)
    first_ring = isempty(points) ? 0 : maximum(index -> maximum(abs, Tuple(index)), keys(points)) + 1
    origin = CartesianIndex(0, 0)
    for ring in first_ring:radius
        indices = filter(index -> maximum(abs, Tuple(index)) == ring,
                         vec(collect(CartesianIndices((-ring:ring, -ring:ring)))))
        tasks = map(indices) do index
            neighbour = index == origin ? origin : slope_grid_neighbour(points, index)
            warm = index == origin ? optimum : points[neighbour].fit.z
            raw = centre + transform * (SLOPE_GRID_STEP .* collect(Tuple(index)))
            Threads.@spawn begin
                result = slope_profile_point(problem, raw, warm, optimum)
                (; result..., raw, neighbour)
            end
        end
        for (index, task) in zip(indices, tasks)
            points[index] = fetch(task)
        end
        println(problem.fold, " grid ±", ring, " steps, ", length(points), " points")
        flush(stdout)
    end
    return points
end

function slope_profile_edge_drop(points, reference, radius)
    return minimum(reference - point.fit.score for (index, point) in points
                   if maximum(abs, Tuple(index)) == radius)
end

function slope_profile_origin(problem, points)
    optimum = problem.z[3:end]
    zero_slopes = zeros(eltype(problem.z), 2)
    nearest = argmin(point -> sum(abs2, point.raw .* problem.scale), values(points))
    return slope_profile_point(problem, zero_slopes, nearest.fit.z, optimum)
end

function slope_fit_diagnostics(fit)
    return Dict("log_likelihood" => fit.score, "gradient_maximum" => fit.gradient_maximum,
                "iterations" => fit.iterations, "gradient_qualified" => fit.gradient_maximum <= SLOPE_GRADIENT_LIMIT)
end

function write_slope_grid(path, points, reference)
    open(path, "w") do io
        csv(io, "i", "j", "temperature", "specific_humidity", "drop", "log_likelihood", "gradient_maximum",
            "iterations", "gradient_qualified", "neighbour_i", "neighbour_j", "neighbour_log_likelihood",
            "neighbour_gradient_maximum", "neighbour_iterations", "optimum_log_likelihood",
            "optimum_gradient_maximum", "optimum_iterations")
        for index in sort(collect(keys(points)); by=Tuple)
            (; fit, runs, raw, neighbour) = points[index]
            csv(io, Tuple(index)..., raw..., reference - fit.score, fit.score, fit.gradient_maximum,
                fit.iterations, fit.gradient_maximum <= SLOPE_GRADIENT_LIMIT, Tuple(neighbour)...,
                (value for run in runs for value in (run.score, run.gradient_maximum, run.iterations))...)
        end
    end
end

function run_slope_panel(problem, other_estimate, output)
    started_at = now(UTC)
    H = ForwardDiff.hessian(problem.loss, problem.z)
    geometry = slope_profile_curvature(H, problem.scale)
    points = Dict{CartesianIndex{2},NamedTuple}()
    centre = problem.z[1:2] ./ problem.scale
    reference = -problem.loss(problem.z)
    println(problem.fold, " raw slopes ", centre, ", curvature SEs ", geometry.se)
    slope_profile_grid!(points, problem, geometry, SLOPE_GRID_RADIUS)
    initial_edge_drop = slope_profile_edge_drop(points, reference, SLOPE_GRID_RADIUS)
    radius = initial_edge_drop <= last(SLOPE_PROFILE_DROPS) ? 2SLOPE_GRID_RADIUS : SLOPE_GRID_RADIUS
    if radius != SLOPE_GRID_RADIUS
        slope_profile_grid!(points, problem, geometry, radius)
    end
    origin = slope_profile_origin(problem, points)

    write_slope_grid(joinpath(output, "grid.csv"), points, reference)
    record = Dict{String,Any}(
        "started_at_utc" => started_at, "finished_at_utc" => now(UTC), "fold" => problem.fold,
        "reference_log_likelihood" => reference, "reference_gradient_maximum" => problem.pin_gradient,
        "centre" => centre, "raw_curvature_eigenvalues" => geometry.eigenvalues,
        "curvature_se" => geometry.se, "curvature_axes" => collect.(eachcol(geometry.directions)),
        "nuisance_hessian_condition" => geometry.nuisance_condition,
        "radius_steps" => radius, "initial_edge_minimum_drop" => initial_edge_drop,
        "final_edge_minimum_drop" => slope_profile_edge_drop(points, reference, radius),
        "minimum_grid_drop" => minimum(reference - point.fit.score for point in values(points)),
        "maximum_grid_gradient" => maximum(point.fit.gradient_maximum for point in values(points)),
        "unqualified_grid_points" => count(point -> point.fit.gradient_maximum > SLOPE_GRADIENT_LIMIT, values(points)),
        "other_estimate" => other_estimate,
        "origin" => merge(slope_fit_diagnostics(origin.fit), Dict(
            "drop" => reference - origin.fit.score, "starts" => slope_fit_diagnostics.(origin.runs))),
        "training_weeks" => problem.n_weeks, "inputs" => problem.input_digests,
    )
    for key in ("variant", "training_bounds", "locations", "screen", "lag_days", "japan_law", "pcr_law",
                "pcr_background", "weather_mean", "weather_sd", "weather_sha256", "demography_sha256",
                "local_lower_bounds", "local_upper_bounds", "history_max", "japan_shape_bounds",
                "pcr_concentration_bounds", "daily_waning", "daily_importation_fraction", "prehistory_days",
                "generation_mass", "recovery_mass", "japan_delay_mass", "us_delay_mass")
        record[key] = problem.fit_record[key]
    end
    open(io -> TOML.print(io, record; sorted=true), joinpath(output, "profile.toml"), "w")
    return record
end

function run_slope_profiles(demography, full_training, no_okinawa_training, weather_path, output)
    started_at = now(UTC)
    ispath(output) && throw(ArgumentError("choose a new output directory"))
    weather = Geo.read_weather(weather_path)
    problems = map(SLOPE_FOLDS, (full_training, no_okinawa_training)) do fold, training
        slope_profile_problem(fold, RetainedObservationFiles(demography, training, nothing), weather)
    end
    estimates = map(p -> p.z[1:2] ./ p.scale, problems)
    mkdir(output)
    profiles = map(problems, reverse(estimates)) do problem, other
        run_slope_panel(problem, other, mkdir(joinpath(output, problem.fold)))
    end
    record = Dict("commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
                  "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
                  "entry_point_sha256" => digest(@__FILE__),
                  "julia" => string(VERSION), "threads" => Threads.nthreads(),
                  "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
                  "started_at_utc" => started_at, "finished_at_utc" => now(UTC),
                  "synthetic" => false, "training_only" => true,
                  "folds" => collect(SLOPE_FOLDS), "initial_grid_size" => 2SLOPE_GRID_RADIUS + 1,
                  "initial_radius_se" => 4, "grid_step_se" => SLOPE_GRID_STEP,
                  "contour_drops" => collect(SLOPE_PROFILE_DROPS), "starts_per_point" => 2,
                  "starts" => ["best already-fitted adjacent grid point", "pinned optimum"],
                  "maximum_iterations" => SLOPE_PROFILE_ITERATIONS, "gradient_limit" => SLOPE_GRADIENT_LIMIT,
                  "optimizer" => "L-BFGS, BFGS and Newton trust-region polish with ForwardDiff; " *
                                 "one local Newton step when the remaining gradient exceeds tolerance")
    open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
    return profiles
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 5 ||
        error("usage: pilot_climate_slope_profile.jl DEMOGRAPHY FULL_TRAINING NO_OKINAWA_TRAINING WEATHER NEW_OUTPUT")
    BLAS.set_num_threads(1)
    run_slope_profiles(ARGS...)
end
