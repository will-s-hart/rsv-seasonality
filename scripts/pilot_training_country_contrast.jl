#!/usr/bin/env julia
# Run with --project=environments/pilot-profile and isolated baseline training observations.
include("pilot_training_fit.jl")

const COUNTRY_CONTRAST = [0, -1, 1]
const COUNTRY_BASIS = [1.0 0.0; 0.0 inv(sqrt(2)); 0.0 inv(sqrt(2))]
const COUNTRY_UNIT = COUNTRY_CONTRAST / sum(abs2, COUNTRY_CONTRAST)
const COUNTRY_JAPAN_LOCATIONS = Tuple(Symbol(id) for id in IDS if Geo.is_japan(id))
const COUNTRY_OMISSIONS = Dict(
    "--omit-hokkaido" => "JP-01",
    "--omit-okinawa" => "JP-47",
    "--omit-hhs1" => "hhs1",
    "--omit-hhs5" => "hhs5",
)

function country_contrast_rms(matrix)
    # Remove the portion of a unit contrast that the two shared weights can match.
    common_response = matrix * COUNTRY_BASIS
    unit_response = matrix * COUNTRY_UNIT
    residual = unit_response - common_response * (common_response \ unit_response)
    return norm(residual) / sqrt(size(matrix, 1))
end

function country_training_decoder(nlocations, japan_shape; local_japan_shapes=false)
    decode = training_decoder(3, nlocations, japan_shape === nothing, true)
    if local_japan_shapes
        shape_bounds = log.(JAPAN_SHAPE_BOUNDS)
        return function (z)
            fit = decode(z)
            # The existing shape coordinate is Hokkaido's. Okinawa's precedes PCR concentration.
            okinawa_shape = exp(bounded(z[end - 1], shape_bounds...))
            shapes = NamedTuple{COUNTRY_JAPAN_LOCATIONS}((fit.shape, okinawa_shape))
            return (; fit..., shape=shapes)
        end
    end
    japan_shape === nothing && return decode
    return z -> (; decode(z)..., shape=japan_shape)
end

function country_profile_decoder(nlocations, difference; japan_shape=nothing, local_japan_shapes=false)
    decode_training = country_training_decoder(nlocations, japan_shape; local_japan_shapes)
    offset = difference * COUNTRY_UNIT
    return z -> decode_training(vcat(offset + COUNTRY_BASIS * z[1:2], z[3:end]))
end

function country_profile_start(z)
    # Orthogonal projection, leaving all transformed nuisance parameters intact.
    return vcat(COUNTRY_BASIS' * z[1:3], z[4:end])
end

function fixed_shape_country_starts(panel, starts)
    initial = training_starts(panel, 3, true, true; starts, seed=SEED)
    # Keep site-offset initialization and drop the shape coordinate before the PCR concentration.
    return [deleteat!(z, length(z) - 1) for z in initial]
end

function local_shape_country_starts(panel, starts)
    initial = training_starts(panel, 3, true, true; starts, seed=SEED)
    return [insert!(z, length(z), z[end - 1]) for z in initial]
end

function fit_country_point(panel, decode, initial; iterations)
    objective(z) = training_objective(panel, decode(z), true)
    return fit_model(objective, decode, initial; iterations)
end

function save_country_point(output, name, panel, fit, runs, summary; rms, by_year=false,
                            japan_shape_fitted=true)
    difference = dot(COUNTRY_CONTRAST, fit.weights)
    folder = mkdir(joinpath(output, name))
    point = Dict{String,Any}("signed_daily_rms" => rms, "us_minus_japan" => difference)
    score = write_training_fit(folder, panel, fit, runs, point; by_year, japan_shape_fitted)
    shapes = fit.shape isa NamedTuple ? values(fit.shape) : (fit.shape,)
    csv(summary, name, rms, difference, score, fit.gradient_maximum,
        point["selected_fit"]["converged"], shapes..., fit.concentration)
    println(name, " contrast=", difference, " log likelihood=", score,
            " maximum gradient=", fit.gradient_maximum)
    flush(stdout)
end

function omit_country_training_year(panel, omitted_year)
    return map(panel) do row
        # Complete native weeks have seven days. Keep their original daily indices.
        keep = findall(week -> year(row.days[first(week) + 3]) != omitted_year, row.weeks)
        0 < length(keep) < length(row.weeks) ||
            throw(ArgumentError("year $omitted_year must omit some weeks and retain others for $(row.id)"))
        return (; row..., weeks=row.weeks[keep], observations=row.observations[keep],
                constants=row.constants[keep], rows=row.rows[keep])
    end
end

function run_training_country_contrast(observations::RetainedObservationFiles, weather, output;
                                       starts=8, iterations=1000, japan_shape=nothing,
                                       omitted_location=nothing, omitted_year=nothing, local_japan_shapes=false)
    starts > 0 && iterations > 0 || throw(ArgumentError("starts and iterations must be positive"))
    japan_shape === nothing || JAPAN_SHAPE_BOUNDS[1] <= japan_shape <= JAPAN_SHAPE_BOUNDS[2] ||
        throw(ArgumentError("fixed Japan NB2 shape must be within the baseline shape bounds"))
    fixed_shape = japan_shape !== nothing
    retained_fold = omitted_location !== nothing
    local_japan_shapes && (fixed_shape || retained_fold) &&
        throw(ArgumentError("local Japan shapes require the full panel and freely fitted shapes"))
    year_fold = omitted_year !== nothing
    if year_fold
        omitted_year in year(first(Geo.REFERENCE)):year(last(Geo.REFERENCE)) ||
            throw(ArgumentError("omit a calendar year from the pilot training window"))
        (fixed_shape || retained_fold || local_japan_shapes) &&
            throw(ArgumentError("the year omission uses all four locations and refits both dispersions with a common Japan shape"))
    end
    if retained_fold
        omitted_location in values(COUNTRY_OMISSIONS) ||
            throw(ArgumentError("the retained contrast must omit one pilot location"))
        fixed_shape && throw(ArgumentError("the retained contrast refits the Japan NB2 shape"))
    end
    locations = retained_fold ? Geo.retained_locations(omitted_location) : IDS
    equality_only = fixed_shape || retained_fold || year_fold || local_japan_shapes
    grid = equality_only ? [0.0] : RMS_GRID
    HISTORY_MAX == 0.02 || throw(ArgumentError("baseline prehistory ceiling must be 0.02"))
    destination = abspath(output)
    ispath(destination) && throw(ArgumentError("choose a new output directory"))
    record = Dict{String,Any}(
        "commit" => readchomp(`git -C $ROOT rev-parse HEAD`), "julia" => string(VERSION),
        "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain`)),
        "script_sha256" => digest(@__FILE__),
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        "started_at_utc" => now(UTC), "synthetic" => false, "training_only" => true,
        "variant" => "fixed_mixed", "japan_law" => "nb2_offset", "pcr_law" => "beta_binomial",
        "screen" => "baseline", "lag_days" => 0, "locations" => collect(locations),
        "training_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
        "local_lower_bounds" => LOCAL_LOWER, "local_upper_bounds" => LOCAL_UPPER,
        "pcr_background" => "reported_tests", "history_max" => HISTORY_MAX,
        "japan_shape_bounds" => collect(JAPAN_SHAPE_BOUNDS),
        "pcr_concentration_bounds" => collect(KAPPA_BOUNDS), "climate_guard" => CLIMATE_GUARD,
        "generation_mass" => MODEL.generation.mass, "recovery_mass" => MODEL.recovery.mass,
        "japan_delay_mass" => DELAYS.japan.mass, "us_delay_mass" => DELAYS.us.mass,
        "daily_waning" => WANING, "daily_importation_fraction" => IMPORTATION_FRACTION,
        "prehistory_days" => HISTORY_DAYS, "gradient_tolerance" => 1e-4,
        "optimizer" => "L-BFGS, BFGS and Newton trust-region polish with ForwardDiff",
        "seed" => SEED, "unrestricted_starts" => starts,
        "starts_per_point" => (fixed_shape ? starts : starts + 1),
        "maximum_iterations" => iterations, "threads" => Threads.nthreads(),
    )
    if fixed_shape
        record["fixed_japan_nb2_shape"] = japan_shape
        record["equality_starts"] = "orthogonal projection of unrestricted seeded starts"
    else
        record["equality_starts"] = "orthogonal projection of the selected unrestricted fit and all seeded endpoints"
    end
    if local_japan_shapes
        record["japan_nb2_shape_locations"] = string.(collect(COUNTRY_JAPAN_LOCATIONS))
        record["japan_shape_initialisation"] = "duplicate each seeded common Japan shape"
        record["week_year_assignment"] = "calendar year of complete native week midpoint"
    end
    inputs = fit_observations(observations, "baseline", locations)
    raw, reference = build_pilot_panel(inputs, Geo.read_weather(weather), 0, locations)
    panel = training_fit_panel(raw, "fixed_mixed")
    design = geometry(panel).matrix
    rms_per_unit = country_contrast_rms(design)
    merge!(record, inputs.digests, Dict(
        "weather_sha256" => Geo.REGIONAL_SHA,
        "demography_sha256" => Dict(row.id => row.demography_sha256 for row in panel),
        "weather_mean" => vec(reference.centre), "weather_sd" => vec(reference.scale),
        "propagation_start" => Dict(row.id => string(first(row.days)) for row in panel),
        "propagation_end" => Dict(row.id => string(last(row.days)) for row in panel),
        "geometry_location_days" => size(design, 1), "signed_daily_rms_grid" => grid,
        "daily_rms_per_unit_difference" => rms_per_unit,
    ))
    if year_fold
        record["omitted_training_year"] = omitted_year
        record["week_year_assignment"] = "calendar year of complete native week midpoint"
        panel = omit_country_training_year(panel, omitted_year)
    end

    return mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "profile"))
        open(joinpath(result, "profiles.csv"), "w") do summary
            shape_columns = local_japan_shapes ? ("hokkaido_nb2_shape", "okinawa_nb2_shape") : ("japan_nb2_shape",)
            csv(summary, "fit", "signed_daily_rms_from_equality", "us_minus_japan", "log_likelihood",
                "gradient_maximum", "converged", shape_columns..., "pcr_concentration")
            if fixed_shape || local_japan_shapes
                seeds = fixed_shape ? fixed_shape_country_starts(panel, starts) : local_shape_country_starts(panel, starts)
                decoder = country_training_decoder(length(panel), japan_shape; local_japan_shapes)
                reference_fit, runs = fit_country_point(panel, decoder, seeds; iterations)
            else
                reference_fit, runs = unrestricted_training_fit(panel, "nb2_offset", "beta_binomial";
                                                               starts, iterations)
            end
            # Reuse the selected reference and all seeded endpoints for the constrained fits with free shapes.
            equality_seeds = fixed_shape ? seeds : (fit.z for fit in (reference_fit, runs...))
            initial = [country_profile_start(z) for z in equality_seeds]
            unrestricted_rms = dot(COUNTRY_CONTRAST, reference_fit.weights) * rms_per_unit
            save_country_point(result, "unrestricted", panel, reference_fit, runs, summary;
                               rms=unrestricted_rms, by_year=local_japan_shapes, japan_shape_fitted=!fixed_shape)

            for (index, rms) in enumerate(grid)
                difference = rms / rms_per_unit
                decode = country_profile_decoder(length(panel), difference; japan_shape, local_japan_shapes)
                fit, point_runs = fit_country_point(panel, decode, initial; iterations)
                isapprox(dot(COUNTRY_CONTRAST, fit.weights), difference; atol=1e-12, rtol=0) ||
                    error("country contrast was not retained")
                name = equality_only ? "equality" : "profile-$index"
                save_country_point(result, name, panel, fit, point_runs, summary; rms, by_year=local_japan_shapes,
                                   japan_shape_fitted=!fixed_shape)
            end
        end
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        return mv(result, destination)
    end
end

function country_contrast_arguments(argv)
    observations, args = fit_observation_args(argv)
    omitted_location = isempty(args) ? nothing : get(COUNTRY_OMISSIONS, last(args), nothing)
    japan_shape = nothing
    omitted_year = nothing
    local_japan_shapes = !isempty(args) && last(args) == "--local-japan-shapes"
    if omitted_location !== nothing || local_japan_shapes
        args = args[1:end - 1]
    elseif length(args) >= 2 && args[end - 1] == "--fixed-japan-shape"
        japan_shape = parse(Float64, args[end])
        args = args[1:end - 2]
    elseif length(args) >= 2 && args[end - 1] == "--omit-year"
        omitted_year = parse(Int, args[end])
        args = args[1:end - 2]
    end
    observations isa RetainedObservationFiles && 2 <= length(args) <= 4 ||
        throw(ArgumentError("usage: pilot_training_country_contrast.jl --retained-observations " *
                            "DEMOGRAPHY TRAINING_CSV WEATHER NEW_OUTPUT [STARTS ITERATIONS] " *
                            "[--fixed-japan-shape SHAPE | --omit-hokkaido | --omit-okinawa | --omit-hhs1 | --omit-hhs5 | --local-japan-shapes | --omit-year YEAR]"))
    options = (; starts=parse(Int, get(args, 3, "8")), iterations=parse(Int, get(args, 4, "1000")),
               japan_shape, omitted_location, omitted_year, local_japan_shapes)
    return (observations, args[1], args[2]), options
end

if abspath(PROGRAM_FILE) == @__FILE__
    BLAS.set_num_threads(1)
    inputs, options = country_contrast_arguments(ARGS)
    run_training_country_contrast(inputs...; options...)
end
