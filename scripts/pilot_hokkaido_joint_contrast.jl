#!/usr/bin/env julia
# Compare joint-feature splits on the same isolated training observations.
include("pilot_training_fit.jl")

function hokkaido_split_panel(mixed; partner=nothing)
    partner in (nothing, "hhs1", "hhs5") ||
        throw(ArgumentError("Hokkaido's partner must be hhs1 or hhs5"))
    return map(mixed) do row
        (; row..., weights=row.id in ("JP-01", partner) ? (1:2) : [1, 3])
    end
end

function saved_location_scores(rows, panel)
    expected = Dict(row.id => length(row.weeks) for row in panel)
    actual = Dict(row["location_id"] => parse(Int, row["training_weeks"]) for row in rows)
    length(rows) == length(panel) && actual == expected ||
        error("Saved likelihoods must cover the same native training weeks")
    return Dict(row["location_id"] => parse(Float64, row["log_likelihood"]) for row in rows)
end

function run_hokkaido_joint_contrast(observations::RetainedObservationFiles, weather, benchmark, output;
                                     starts=8, iterations=1000, partner=nothing)
    starts >= 8 && iterations > 0 || throw(ArgumentError("use at least eight starts and positive iterations"))
    HISTORY_MAX == 0.02 || throw(ArgumentError("baseline prehistory ceiling must be 0.02"))
    destination = abspath(output)
    ispath(destination) && throw(ArgumentError("choose a new output directory"))
    started_at = now(UTC)
    inputs = fit_observations(observations, "baseline", IDS)
    raw, reference = build_pilot_panel(inputs, Geo.read_weather(weather), 0, IDS)
    panel = hokkaido_split_panel(training_fit_panel(raw, "fixed_mixed"); partner)
    split = partner === nothing ? "hokkaido" : "hokkaido_$partner"
    other_joint = partner === nothing ? "okinawa_and_us_joint" : "other_pair_joint"
    joint_coefficients = ["$(split)_joint", other_joint]

    common = Dict{String,Any}(
        inputs.digests..., "weather_sha256" => Geo.REGIONAL_SHA,
        "demography_sha256" => Dict(row.id => row.demography_sha256 for row in panel),
        "weather_mean" => vec(reference.centre), "weather_sd" => vec(reference.scale),
        "screen" => "baseline", "lag_days" => 0, "locations" => collect(IDS),
        "training_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
        "propagation_start" => Dict(row.id => string(first(row.days)) for row in panel),
        "propagation_end" => Dict(row.id => string(last(row.days)) for row in panel),
        "training_only" => true, "synthetic" => false,
        "japan_law" => "nb2_offset", "pcr_law" => "beta_binomial",
        "history_max" => HISTORY_MAX, "local_lower_bounds" => LOCAL_LOWER, "local_upper_bounds" => LOCAL_UPPER,
        "japan_shape_bounds" => collect(JAPAN_SHAPE_BOUNDS), "pcr_concentration_bounds" => collect(KAPPA_BOUNDS),
        "generation_mass" => MODEL.generation.mass, "recovery_mass" => MODEL.recovery.mass,
        "japan_delay_mass" => DELAYS.japan.mass, "us_delay_mass" => DELAYS.us.mass,
        "daily_waning" => WANING, "daily_importation_fraction" => IMPORTATION_FRACTION,
        "prehistory_days" => HISTORY_DAYS, "pcr_background" => "reported_tests", "climate_guard" => CLIMATE_GUARD,
    )
    saved_run = read(joinpath(benchmark, "run.toml"), String)
    saved = TOML.parse(saved_run)
    saved["variant"] == "fixed_mixed" || error("Expected the fixed-mixed country profile")
    for (key, value) in common
        saved[key] == value || error("Country profile differs on $key")
    end
    equality_csv = read(joinpath(benchmark, "profile-3", "locations.csv"), String)
    country_csv = read(joinpath(benchmark, "unrestricted", "locations.csv"), String)
    equality = saved_location_scores(plain_csv(equality_csv), panel)
    country = saved_location_scores(plain_csv(country_csv), panel)

    record = merge(common, Dict{String,Any}(
        "commit" => readchomp(`git -C $ROOT rev-parse HEAD`), "julia" => string(VERSION),
        "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
        "script_sha256" => digest(@__FILE__),
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        "started_at_utc" => started_at, "threads" => Threads.nthreads(),
        "variant" => "fixed_mixed_$split",
        "coefficient_order" => ["shared_temperature"; joint_coefficients],
        "joint_weight_groups" => Dict(
            coefficient => [row.id for row in panel if last(row.weights) == i + 1]
            for (i, coefficient) in enumerate(joint_coefficients)
        ),
        "seed" => SEED, "starts" => starts, "maximum_iterations" => iterations, "gradient_tolerance" => 1e-4,
        "optimizer" => "L-BFGS, BFGS and Newton trust-region polish with ForwardDiff",
        "benchmarks" => Dict(
            "commit" => saved["commit"], "run_sha256" => bytes2hex(sha256(saved_run)),
            "equality_locations_sha256" => bytes2hex(sha256(equality_csv)),
            "country_locations_sha256" => bytes2hex(sha256(country_csv)),
        ),
    ))

    fit, runs = unrestricted_training_fit(panel, common["japan_law"], common["pcr_law"]; starts, iterations)
    record["finished_at_utc"] = now(UTC)
    return mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "contrast"))
        total = write_training_fit(result, panel, fit, runs, record)
        abs(total - fit.score) <= 1e-6 || error("Native and optimized training likelihoods differ")
        fitted_rows = plain_csv(read(joinpath(result, "locations.csv"), String))
        split_scores = saved_location_scores(fitted_rows, panel)
        open(joinpath(result, "comparison.csv"), "w") do io
            csv(io, "location_id", "training_weeks", "equality", "country_split", "$(split)_split",
                "$(split)_minus_equality", "$(split)_minus_country")
            for row in panel
                id = row.id
                csv(io, id, length(row.weeks), equality[id], country[id], split_scores[id],
                    split_scores[id] - equality[id], split_scores[id] - country[id])
            end
        end
        mv(result, destination)
        label = partner === nothing ? "Hokkaido split" : "Hokkaido and $partner split"
        println(label, " training log likelihood = ", total, ", maximum gradient = ", fit.gradient_maximum)
        return record
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    BLAS.set_num_threads(1)
    partner = nothing
    fit_args = ARGS
    if get(fit_args, 1, "") == "--partner" && length(fit_args) >= 2
        partner, fit_args = fit_args[2], fit_args[3:end]
    end
    observations, args = fit_observation_args(fit_args)
    observations isa RetainedObservationFiles && 3 <= length(args) <= 5 ||
        throw(ArgumentError("usage: pilot_hokkaido_joint_contrast.jl [--partner {hhs1|hhs5}] --retained-observations DEMOGRAPHY TRAINING_CSV WEATHER COUNTRY_PROFILE NEW_OUTPUT [STARTS ITERATIONS]"))
    run_hokkaido_joint_contrast(observations, args[1:3]...;
                               starts=parse(Int, get(args, 4, "8")),
                               iterations=parse(Int, get(args, 5, "1000")), partner)
end
