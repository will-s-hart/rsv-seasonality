#!/usr/bin/env julia
# Nested fixed-feature comparison on isolated baseline training observations.
include("pilot_training_fit.jl")

module PoolingGrid
include("pilot_pooling_contrast_grid.jl")
end

const TEMPERATURE_CONTRAST = [-1, 0, 1, 0]

function separate_temperature_panel(mixed)
    return map(mixed) do row
        (; row..., weights=Geo.is_japan(row.id) ? (1:2) : (3:4))
    end
end

# Preserve the mixed coordinate for the mean temperature weight. The separate
# coefficients follow #286: Japan temperature and joint, then US temperature and joint.
function separate_temperature_start(z, difference)
    temperature, japan_joint, us_joint = z
    return vcat(temperature - difference / 2, japan_joint,
                temperature + difference / 2, us_joint, z[4:end])
end

function mixed_temperature_start(z)
    japan_temperature, japan_joint, us_temperature, us_joint = z
    return vcat((japan_temperature + us_temperature) / 2, japan_joint, us_joint, z[5:end])
end

function temperature_profile_decoder(nlocations, difference)
    decode = training_decoder(4, nlocations, true, true)
    return z -> decode(separate_temperature_start(z, difference))
end

function check_temperature_equality(mixed, separate, mixed_fit, equality; waning=WANING)
    for (mixed_row, separate_row, nuisance) in zip(mixed, separate, mixed_fit.locals)
        mixed_means, _ = fit_expected_reports(mixed_row, mixed_fit.weights, nuisance, true; waning)
        separate_means, _ = fit_expected_reports(separate_row, equality.weights, nuisance, true; waning)
        mixed_means == separate_means || error("Temperature equality changed weekly predictions")
    end
    training_objective(mixed, mixed_fit, true; waning) == training_objective(separate, equality, true; waning) ||
        error("Temperature equality changed the training objective")
    return nothing
end

function temperature_design(panel, design)
    return mapreduce(vcat, panel) do row
        block = permutedims(row.features)
        centred = block .- mean(block; dims=1)
        Geo.design_block(centred, Geo.is_japan(row.id), design)
    end
end

function temperature_daily_waning(days)
    days isa Real && !(days isa Bool) && isfinite(days) && days > 0 ||
        throw(ArgumentError("waning days must be finite and positive"))
    return 1 - exp(-1 / days)
end

function run_temperature_contrast(observations::RetainedObservationFiles, weather, output;
                                  starts=8, iterations=1000, waning_days=WANING_DAYS)
    starts > 0 && iterations > 0 || throw(ArgumentError("starts and iterations must be positive"))
    ispath(output) && throw(ArgumentError("choose a new output directory"))
    waning = temperature_daily_waning(waning_days)
    started_at = now(UTC)
    commit = readchomp(`git -C $ROOT rev-parse HEAD`)
    tracked_changes = !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`))
    inputs = fit_observations(observations, "baseline", IDS)
    panel, ref = build_pilot_panel(inputs, Geo.read_weather(weather), 0, IDS)
    mixed = training_fit_panel(panel, "fixed_mixed")
    separate = separate_temperature_panel(mixed)
    separate_design = temperature_design(separate, :separate)
    coefficient_per_rms = PoolingGrid.contrast_per_rms(separate_design, TEMPERATURE_CONTRAST)

    equality, equality_runs = unrestricted_training_fit(mixed, "nb2_offset", "beta_binomial";
                                                         starts, iterations, waning)
    decode = training_decoder(4, length(IDS), true, true)
    check_temperature_equality(mixed, separate, equality, decode(separate_temperature_start(equality.z, 0)); waning)
    println("Temperature equality objective = ", -equality.score,
            ", maximum gradient = ", equality.gradient_maximum)
    flush(stdout)

    separate_loss(z) = training_objective(separate, decode(z), true; waning)
    equality_starts = [equality.z, (run.z for run in equality_runs)...]
    warm = [separate_temperature_start(z, 0) for z in unique(equality_starts)]
    unrestricted, unrestricted_runs = fit_model(separate_loss, decode, warm; iterations)
    println("Separate temperature objective = ", -unrestricted.score,
            ", maximum gradient = ", unrestricted.gradient_maximum)
    flush(stdout)

    configuration = Dict{String,Any}(
        "training_only" => true, "synthetic" => false, "locations" => collect(IDS),
        "training_bounds" => [string(first(Geo.REFERENCE)), string(last(Geo.REFERENCE))],
        "screen" => "baseline", "japan_law" => "nb2_offset", "pcr_law" => "beta_binomial",
        "lag_days" => 0, "history_max" => HISTORY_MAX, "seed" => SEED, "starts" => starts,
        "maximum_iterations" => iterations, "gradient_tolerance" => 1e-4,
        "waning_days" => waning_days, "start_reporting_waning_days" => WANING_DAYS,
        "profile_signed_daily_rms" => [-0.010, 0.010],
    )
    record = Dict{String,Any}(
        "commit" => commit, "tracked_changes" => tracked_changes, "julia" => string(VERSION),
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        "started_at_utc" => started_at, "threads" => Threads.nthreads(),
        inputs.digests..., "weather_sha256" => Geo.REGIONAL_SHA,
        "demography_sha256" => Dict(row.id => row.demography_sha256 for row in mixed),
        "weather_mean" => vec(ref.centre), "weather_sd" => vec(ref.scale),
        "location_days" => size(separate_design, 1), "coefficient_per_daily_rms" => coefficient_per_rms,
        "equality_verification" => "exact weekly predictions and objective",
        "mixed_singular_values" => svdvals(temperature_design(mixed, :mixed)),
        "separate_singular_values" => svdvals(separate_design),
        "local_lower_bounds" => LOCAL_LOWER, "local_upper_bounds" => LOCAL_UPPER,
        "japan_shape_bounds" => collect(JAPAN_SHAPE_BOUNDS), "pcr_concentration_bounds" => collect(KAPPA_BOUNDS),
        "generation_mass" => MODEL.generation.mass, "recovery_mass" => MODEL.recovery.mass,
        "japan_delay_mass" => DELAYS.japan.mass, "us_delay_mass" => DELAYS.us.mass,
        "waning_days" => waning_days, "daily_waning" => waning,
        "daily_importation_fraction" => IMPORTATION_FRACTION,
        "prehistory_days" => HISTORY_DAYS, "pcr_background" => "reported_tests",
        "optimizer" => "L-BFGS, BFGS and Newton trust-region polish with ForwardDiff",
        "run_configuration" => configuration,
    )

    destination = abspath(output)
    return mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "contrast"))
        function write_endpoint(label, design, fit, runs, difference, signed_rms, start_source)
            fit_record = Dict{String,Any}("fit" => label, "temperature_difference" => difference,
                                         "signed_daily_rms" => signed_rms, "start_source" => start_source)
            exact = write_training_fit(mkdir(joinpath(result, label)), design, fit, runs, fit_record; waning)
            abs(exact - fit.score) <= 1e-6 || error("Native and optimized likelihoods differ for $label")
            return fit_record
        end
        contrast = dot(TEMPERATURE_CONTRAST, unrestricted.weights)
        record["fits"] = [
            write_endpoint("equality", mixed, equality, equality_runs, 0.0, 0.0, "seeded fixed-mixed"),
            write_endpoint("unrestricted", separate, unrestricted, unrestricted_runs, contrast,
                           contrast / coefficient_per_rms, "equality selected and per-start endpoints"),
        ]
        # Start the two constrained fits from both fitted models, using the
        # same nuisance coordinates and moving only the temperature difference.
        profile_starts = unique([equality.z, mixed_temperature_start(unrestricted.z)])
        for (label, signed_rms) in zip(("minus", "plus"), configuration["profile_signed_daily_rms"])
            difference = coefficient_per_rms * signed_rms
            decode_profile = temperature_profile_decoder(length(IDS), difference)
            loss(z) = training_objective(separate, decode_profile(z), true; waning)
            profile, runs = fit_model(loss, decode_profile, profile_starts; iterations)
            isapprox(dot(TEMPERATURE_CONTRAST, profile.weights), difference; atol=1e-12, rtol=0) ||
                error("Temperature contrast constraint was not retained")
            push!(record["fits"], write_endpoint(label, separate, profile, runs, difference, signed_rms,
                                                "equality and unrestricted selected endpoints"))
            println(label, " objective = ", -profile.score, ", maximum gradient = ", profile.gradient_maximum)
            flush(stdout)
        end
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
        return record
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    BLAS.set_num_threads(1)
    observations, args = fit_observation_args(ARGS)
    waning_days = WANING_DAYS
    option = findfirst(==("--waning-days"), args)
    if option !== nothing
        option < length(args) || throw(ArgumentError("--waning-days requires a time constant in days"))
        waning_days = parse(Float64, args[option + 1])
        deleteat!(args, option:option+1)
    end
    observations isa RetainedObservationFiles && 2 <= length(args) <= 4 ||
        error("usage: pilot_temperature_contrast.jl --retained-observations DEMOGRAPHY TRAINING_CSV WEATHER NEW_OUTPUT [STARTS ITERATIONS] [--waning-days DAYS]")
    run_temperature_contrast(observations, args[1], args[2];
                             starts=parse(Int, get(args, 3, "8")),
                             iterations=parse(Int, get(args, 4, "1000")), waning_days)
end
