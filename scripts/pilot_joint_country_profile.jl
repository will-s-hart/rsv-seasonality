#!/usr/bin/env julia
# Training-only likelihood profile around the saved separate fixed-feature fit.
include("pilot_temperature_contrast.jl")

const JOINT_PROFILE_RMS = 0.010
const JOINT_PROFILE_SCORE_TOL = 1e-6
const JOINT_PROFILE_GRADIENT_TOL = 1e-4

function joint_country_geometry(design)
    japan, us = design[:, 1:2], design[:, 3:4]
    common = japan + us
    contrast = (us - japan) / 2
    # Removing the common weights' span gives the smallest forcing change
    # attainable by refitting them for any fixed pair of country differences.
    shift = qr(common, ColumnNorm()) \ contrast
    residual = contrast - common * shift
    factor = svd(residual)
    tolerance = maximum(size(design)) * eps(eltype(factor.S)) * opnorm(design)
    minimum(factor.S) > tolerance && minimum(svdvals(common)) > tolerance ||
        throw(ArgumentError("expected two independent common and country-contrast directions"))
    directions = factor.V
    for direction in eachcol(directions)
        direction[argmax(abs.(direction))] < 0 && (direction .*= -1)
    end
    return (; directions, singular_values=factor.S, common_shift=shift)
end

function joint_country_coordinates(z, directions)
    japan, us = z[1:2], z[3:4]
    return vcat((japan + us) / 2, directions' * (us - japan), z[5:end])
end

function joint_country_weights(common, contrast)
    return vcat(common - contrast / 2, common + contrast / 2)
end

function joint_country_decoder(nlocations, directions)
    decode = training_decoder(4, nlocations, true, true)
    return z -> decode(vcat(joint_country_weights(z[1:2], directions * z[3:4]), z[5:end]))
end

function joint_profile_decoder(nlocations, fixed_contrast, free_directions)
    decode = training_decoder(4, nlocations, true, true)
    last_weight = 2 + size(free_directions, 2)
    return z -> begin
        contrast = fixed_contrast + free_directions * z[3:last_weight]
        decode(vcat(joint_country_weights(z[1:2], contrast), z[last_weight+1:end]))
    end
end

function joint_saved_coordinates(parameters, panel)
    weights = parameters["weights"]
    length(weights) == 4 || throw(ArgumentError("expected four separate country weights"))
    z = copy(weights)
    for row in panel
        local_fit = parameters["locations"][row.id]
        weights[row.weights] == local_fit["weights"] || error("Saved local weights disagree for $(row.id)")
        history = local_fit["daily_prehistory_fraction"]
        susceptible = local_fit["opening_susceptible_fraction"] /
                      (1 - history * mean_delay(MODEL.recovery))
        append!(z, encode_local([local_fit["log_intercept"], susceptible, log(history),
                                 log(local_fit["reporting_scale"])]))
    end
    push!(z, unbound(log(parameters["japan_nb2_shape"]), log.(JAPAN_SHAPE_BOUNDS)...))
    push!(z, unbound(log(parameters["pcr_concentration"]), log.(KAPPA_BOUNDS)...))
    return z
end

function check_joint_profile_source(source)
    config = source["run_configuration"]
    expected = (training_only=true, synthetic=false, lag_days=0, history_max=0.02,
                screen="baseline", japan_law="nb2_offset", pcr_law="beta_binomial",
                locations=collect(IDS), training_bounds=string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]))
    all(get(config, string(key), nothing) == value for (key, value) in pairs(expected)) &&
        HISTORY_MAX == expected.history_max ||
        throw(ArgumentError("expected the all-location separate training fit with baseline laws and history cap 0.02"))
    bounds = (local_lower_bounds=LOCAL_LOWER, local_upper_bounds=LOCAL_UPPER,
              japan_shape_bounds=collect(JAPAN_SHAPE_BOUNDS), pcr_concentration_bounds=collect(KAPPA_BOUNDS))
    all(get(source, string(key), nothing) == value for (key, value) in pairs(bounds)) ||
        throw(ArgumentError("saved fit used different parameter bounds"))
    return nothing
end

function with_joint_country_profile(profile, observations::RetainedObservationFiles,
                                    source_directory, weather, output; iterations)
    iterations > 0 || throw(ArgumentError("iterations must be positive"))
    ispath(output) && throw(ArgumentError("choose a new output directory"))
    started = now(UTC)
    source_path = joinpath(source_directory, "run.toml")
    center_path = joinpath(source_directory, "unrestricted")
    source_files = (joinpath(center_path, "run.toml"), joinpath(center_path, "parameters.toml"),
                    joinpath(center_path, "locations.csv"))
    fit_text, parameter_text, location_text = map(path -> read(path, String), source_files)
    source_text = read(source_path, String)
    source = TOML.parse(source_text)
    check_joint_profile_source(source)
    saved = TOML.parse(fit_text)
    selected = saved["selected_fit"]
    saved["fit"] == "unrestricted" && selected["converged"] === true &&
        0 <= selected["gradient_maximum"] <= JOINT_PROFILE_GRADIENT_TOL ||
        throw(ArgumentError("expected a qualified unrestricted endpoint"))

    inputs = fit_observations(observations, "baseline", IDS)
    source["training_observations_sha256"] == inputs.digests["training_observations_sha256"] &&
        source["weather_sha256"] == Geo.REGIONAL_SHA ||
        throw(ArgumentError("saved fit used different training observations or weather"))
    raw, ref = build_pilot_panel(inputs, Geo.read_weather(weather), 0, IDS)
    all(row -> source["demography_sha256"][row.id] == row.demography_sha256, raw) &&
        vec(ref.centre) ≈ source["weather_mean"] && vec(ref.scale) ≈ source["weather_sd"] ||
        throw(ArgumentError("saved fit used different demography or weather scaling"))
    panel = separate_temperature_panel(training_fit_panel(raw, "fixed_mixed"))
    design = temperature_design(panel, :separate)
    geometry = joint_country_geometry(design)
    (; directions, singular_values, common_shift) = geometry
    parameters = TOML.parse(parameter_text)
    native = joint_saved_coordinates(parameters, panel)
    coordinates = joint_country_coordinates(native, directions)
    decode = joint_country_decoder(length(panel), directions)
    loss(z) = training_objective(panel, decode(z), true)
    center = decode(coordinates)
    center.weights ≈ parameters["weights"] || error("Coordinate transformation changed the saved weights")
    objective = loss(coordinates)
    gradient = maximum(abs, ForwardDiff.gradient(loss, coordinates))
    isapprox(objective, selected["objective"]; atol=JOINT_PROFILE_SCORE_TOL, rtol=0) &&
        gradient <= JOINT_PROFILE_GRADIENT_TOL ||
        error("Saved center did not reproduce objective or stationarity: objective $objective, gradient $gradient")
    center = (; center..., score=-objective, gradient_maximum=gradient, iterations=0)

    record = Dict{String,Any}(
        "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
        "julia" => string(VERSION), "started_at_utc" => started,
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        inputs.digests..., "weather_sha256" => Geo.REGIONAL_SHA,
        "demography_sha256" => source["demography_sha256"], "weather_mean" => vec(ref.centre),
        "weather_sd" => vec(ref.scale), "source_fit_commit" => source["commit"],
        "source_fit_sha256" => Dict(name => bytes2hex(sha256(content)) for (name, content) in zip(
            ("run.toml", "unrestricted/run.toml", "unrestricted/parameters.toml", "unrestricted/locations.csv"),
            (source_text, fit_text, parameter_text, location_text))),
        "run_configuration" => merge(source["run_configuration"], Dict(
            "variant" => "fixed_separate", "starts" => 2, "maximum_iterations" => iterations,
            "gradient_tolerance" => JOINT_PROFILE_GRADIENT_TOL,
            "start_methods" => ["shift country contrast", "shift contrast and compensate common weights"],
        )),
        "threads" => Threads.nthreads(), "location_days" => size(design, 1),
        "optimizer" => "L-BFGS, BFGS and Newton trust-region polish with ForwardDiff",
        "axis_order" => ["strong", "weak"], "feature_order" => ["temperature", "temperature_humidity"],
        "contrast_singular_values" => singular_values, "contrast_directions" => collect.(eachcol(directions)),
        "center_projections" => coordinates[3:4],
    )
    # The two starts are deterministic shifts of the qualified endpoint.
    delete!(record["run_configuration"], "seed")
    destination = abspath(output)
    return mktempdir(mkpath(dirname(destination))) do temp
        result = mkdir(joinpath(temp, "profile"))
        center_record = Dict{String,Any}("fit" => "saved_center")
        center_dir = mkdir(joinpath(result, "center"))
        center_score = write_training_fit(center_dir, panel, center, [center], center_record)
        saved_rows = plain_csv(location_text)
        center_rows = plain_csv(read(joinpath(center_dir, "locations.csv"), String))
        saved_by_id = Dict(row["location_id"] => row for row in saved_rows)
        length(saved_rows) == length(panel) && all(center_rows) do row
            old = saved_by_id[row["location_id"]]
            row["training_weeks"] == old["training_weeks"] &&
                isapprox(parse(Float64, row["log_likelihood"]), parse(Float64, old["log_likelihood"]);
                         atol=JOINT_PROFILE_SCORE_TOL, rtol=0)
        end || error("Saved center did not reproduce location week counts and native scores")
        isapprox(center_score, selected["log_likelihood"]; atol=JOINT_PROFILE_SCORE_TOL, rtol=0) ||
            error("Saved center did not reproduce the joint native score")
        record["center_score"] = center_score
        record["center_objective"] = objective
        record["center_gradient_maximum"] = gradient
        record["training_weeks"] = sum(row -> length(row.weeks), panel)
        function fit_point(directory, label, signed_rms, fixed, free)
            displacement = signed_rms .* sqrt(size(design, 1)) ./ singular_values
            targets = coordinates[3:4] + displacement
            decode_profile = joint_profile_decoder(length(panel), directions[:, fixed] * targets[fixed],
                                                   directions[:, free])
            profile_loss(z) = training_objective(panel, decode_profile(z), true)
            start = vcat(coordinates[1:2], coordinates[2 .+ free], coordinates[5:end])
            compensated = copy(start)
            compensated[1:2] -= common_shift * directions * displacement
            fit, runs = fit_model(profile_loss, decode_profile, [start, compensated]; iterations)
            projections = directions' * (fit.weights[3:4] - fit.weights[1:2])
            all(i -> isapprox(projections[i], targets[i]; atol=1e-12, rtol=0), fixed) ||
                error("Country contrast constraint was lost for $label")
            fit.gradient_maximum <= JOINT_PROFILE_GRADIENT_TOL || error("Gradient criterion failed for $label")
            fit_record = Dict{String,Any}("fit" => label)
            if isempty(free)
                fit_record["axes"] = record["axis_order"][fixed]
                fit_record["signed_daily_rms"] = signed_rms
                fit_record["projection_displacement"] = displacement
                fit_record["projection"] = projections
            else
                axis = only(fixed)
                fit_record["axis"] = record["axis_order"][axis]
                fit_record["signed_daily_rms"] = signed_rms[axis]
                fit_record["projection_displacement"] = displacement[axis]
                fit_record["projection"] = targets[axis]
                fit_record["orthogonal_projection"] = projections[only(free)]
            end
            score = write_training_fit(mkdir(directory), panel, fit, runs, fit_record)
            isapprox(score, fit.score; atol=JOINT_PROFILE_SCORE_TOL, rtol=0) ||
                error("Native and optimized likelihoods differ for $label")
            change = score - center_score
            change <= JOINT_PROFILE_SCORE_TOL || error("$label improves on the qualified center by $change")
            fit_record["log_likelihood_change"] = change
            println(label, ": log likelihood change = ", change, ", maximum gradient = ", fit.gradient_maximum)
            flush(stdout)
            return fit_record
        end
        profile(record, result, fit_point)
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
        return record
    end
end

function run_joint_country_profile(observations::RetainedObservationFiles, source_directory, weather, output;
                                   iterations=1000, rms_radius=JOINT_PROFILE_RMS, simultaneous=false)
    isfinite(rms_radius) && rms_radius > 0 ||
        throw(ArgumentError("RMS radius must be finite and positive"))
    return with_joint_country_profile(observations, source_directory, weather, output; iterations) do record, result, fit_point
        record["run_configuration"]["simultaneous"] = simultaneous
        record["run_configuration"]["profile_signed_daily_rms"] = [-rms_radius, rms_radius]
        signs_by_point = simultaneous ? [(-1, -1), (-1, 1), (1, -1), (1, 1)] :
                         [(-1, 0), (0, -1), (1, 0), (0, 1)]
        record["profiles"] = map(signs_by_point) do signs
            fixed = findall(!iszero, signs)
            free = findall(iszero, signs)
            axes = record["axis_order"][fixed]
            label = join([name * (signs[i] < 0 ? "-minus" : "-plus") for (name, i) in zip(axes, fixed)], "-")
            return fit_point(joinpath(result, label), label, collect(signs) .* rms_radius, fixed, free)
        end
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    BLAS.set_num_threads(1)
    simultaneous = !isempty(ARGS) && first(ARGS) == "--simultaneous"
    observations, args = fit_observation_args(simultaneous ? ARGS[2:end] : ARGS)
    observations isa RetainedObservationFiles && length(args) in (3, 4) ||
        error("usage: pilot_joint_country_profile.jl [--simultaneous] --retained-observations DEMOGRAPHY TRAINING_CSV SOURCE_FIT WEATHER NEW_OUTPUT [RMS_RADIUS]")
    rms_radius = length(args) == 4 ? parse(Float64, args[4]) : JOINT_PROFILE_RMS
    run_joint_country_profile(observations, args[1:3]...; rms_radius, simultaneous)
end
