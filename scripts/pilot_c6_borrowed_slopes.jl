#!/usr/bin/env julia
# M7 C6. Condition on the other country's slopes and fit only target nuisance parameters.
include("pilot_c1_harmonic_refits.jl")

const C6_COUNTRIES = (japan=("without-us", ["JP-01", "JP-47"]),
                      us=("without-japan", ["hhs1", "hhs5"]))

function c6_saved(directory, variant, locations; floor=DEFAULT_REPRODUCTION_NUMBER_FLOOR)
    saved = read_pilot_tuning_fit(directory)
    record = saved.fit_record
    record["variant"] == variant && record["locations"] == locations &&
        get(record, "reproduction_number_floor", DEFAULT_REPRODUCTION_NUMBER_FLOOR) == floor &&
        record["selected_fit"]["converged"] &&
        record["selected_fit"]["gradient_maximum"] <= TRAINING_GRADIENT_TOLERANCE ||
        error("Expected a qualified $variant fit for $(join(locations, ", ")) at floor $floor")
    pins = Dict("run_sha256" => digest(joinpath(directory, "run.toml")),
                "parameters_sha256" => digest(joinpath(directory, "parameters.toml")))
    return (; saved..., pins)
end

function c6_country_training_digest(text, locations)
    input = IOBuffer(text)
    subset = IOBuffer()
    print(subset, readline(input; keep=true))
    for line in eachline(input; keep=true)
        first(split(line, ','; limit=2)) in locations && print(subset, line)
    end
    return bytes2hex(sha256(take!(subset)))
end

function c6_check_inputs(saved, pin, training_digest, panel)
    record = saved.fit_record
    settings = ("lag_days", "screen", "japan_law", "pcr_law", "history_max", "weather_sha256",
                "generation_mass", "recovery_mass", "japan_delay_mass", "us_delay_mass",
                "daily_waning", "daily_importation_fraction", "prehistory_days", "pcr_background",
                "local_upper_bounds", "japan_shape_bounds", "pcr_concentration_bounds")
    all(key -> record[key] == pin[key], settings) || error("Fit differs from the frozen C6 settings")
    check_tuning_training_input(record, Dict("training_observations_sha256" => training_digest))
    all(row -> record["demography_sha256"][row.id] == row.demography_sha256, panel) ||
        error("Fit differs from the frozen C6 demography")
end

function c6_decoder(raw, scale, nlocations, japan)
    weights = raw .* scale
    nuisance_decoder = training_decoder(0, nlocations, japan, !japan;
                                        reproduction_number_floor=C1_LOWER_FLOOR)
    return z -> (; nuisance_decoder(z)..., weights)
end

function fit_c6_direction(directory, panel, own, donor, record, japan)
    started = now(UTC)
    floor = C1_LOWER_FLOOR
    scale = own.fit_record["weather_sd"]
    raw = donor.parameters["weights"] ./ donor.fit_record["weather_sd"]
    length(raw) == 2 && all(p -> p["weights"] == donor.parameters["weights"],
                            values(donor.parameters["locations"])) ||
        error("Expected two shared donor slopes")
    decode = c6_decoder(raw, scale, length(panel), japan)
    obj(z) = training_objective(panel, decode(z), japan; waning=record["daily_waning"])

    # Retain the nuisance coordinates of the eight configured linear starts.
    # The optimizer receives only these coordinates and the fixed donor slopes.
    seed, starts, iterations = (record[k] for k in ("seed", "starts", "maximum_iterations"))
    initial = [z[3:end] for z in training_starts(panel, 2, japan, !japan; starts, seed,
                                               reproduction_number_floor=floor)]
    locals = [c1_local_parameters(own.parameters["locations"][row.id]) for row in panel]
    dispersion, bounds = japan ? (own.parameters["japan_nb2_shape"], JAPAN_SHAPE_BOUNDS) :
                                (own.parameters["pcr_concentration"], KAPPA_BOUNDS)
    warm = vcat(reduce(vcat, encode_local.(locals, Ref(training_local_lower_bounds(floor)))),
                unbound(log(dispersion), log.(bounds)...))
    push!(initial, warm)

    initial_scores = [-obj(z) for z in initial]
    println(basename(directory), " starting ", length(initial), " optimisations")
    flush(stdout)
    fit, runs = fit_model(obj, decode, initial; iterations)
    fit.score >= maximum(initial_scores) - 1e-6 || error("Selected C6 fit lost training likelihood from a start")

    fit_record = merge(record, Dict("started_at_utc" => started, "finished_at_utc" => now(UTC),
        "seeded_starts" => starts, "starts" => length(initial), "variant" => "linear",
        "training_only" => true, "locations" => [row.id for row in panel],
        "weather_mean" => own.fit_record["weather_mean"], "weather_sd" => scale,
        "fixed_raw_slopes" => raw, "donor_fit" => donor.pins, "target_warm_start" => own.pins,
        "initial_log_likelihoods" => initial_scores))
    total = write_training_fit(mkdir(directory), panel, fit, runs, fit_record;
                               waning=record["daily_waning"], reproduction_number_floor=floor)
    isapprox(total, fit.score; atol=1e-6, rtol=0) || error("Training likelihood and optimizer disagree")
    println(basename(directory), " training log likelihood = ", total,
            ", nuisance gradient maximum = ", fit.gradient_maximum)
    flush(stdout)
    return fit_record["selected_fit"]["converged"]
end

function c6_model_scores(panel, saved, settings)
    rows = training_fit_panel(panel, saved.fit_record["variant"])
    scores = NamedTuple{keys(settings)}(map(values(settings)) do dispersion
        tuning_score_rows(rows, saved.parameters, saved.fit_record; dispersion)
    end)
    isapprox(sum(row.training_log_likelihood for row in scores.own),
             saved.fit_record["selected_fit"]["log_likelihood"]; atol=1e-6, rtol=0) ||
        error("Saved fit does not reproduce its training likelihood")
    return scores
end

function write_c6_scores(io, country, borrowed, zero_slopes, own_slopes, harmonics)
    for setting in keys(borrowed), b in borrowed[setting]
        z, o, h = (only(filter(row -> row.location_id == b.location_id, source[setting]))
                   for source in (zero_slopes, own_slopes, harmonics))
        weeks(row) = [(w.week_start, w.week_end) for w in row.tuning]
        length(b.tuning) == 52 && all(row -> weeks(row) == weeks(b), (z, o, h)) ||
            error("Expected the same 52 complete 2017 weeks at $(b.location_id)")
        bs, zs, os, hs = (sum(w.log_score for w in row.tuning) for row in (b, z, o, h))
        gain = bs - zs
        csv(io, country, b.location_id, setting, length(b.tuning), bs, zs, os, hs, gain,
            gain <= (setting == :own ? 6.14 : 0), b.training_weeks,
            b.training_log_likelihood, z.training_log_likelihood, o.training_log_likelihood,
            h.training_log_likelihood)
    end
end

function run_c6(files::RetainedObservationFiles, weather_path, country_fits, constant_dir, harmonic_dir, output)
    ispath(output) && throw(ArgumentError("choose a new C6 output directory"))
    started = now(UTC)
    linear = c1_pin("temporal", "linear")
    harmonic = c1_pin("temporal", "harmonic")
    pin = linear.fit_record
    locations, screen, lag = (pin[k] for k in ("locations", "screen", "lag_days"))
    pin["history_max"] == HISTORY_MAX || error("C6 needs the frozen opening prehistory cap")
    constant = c6_saved(constant_dir, "constant", locations; floor=C1_LOWER_FLOOR)
    lower_harmonics = c6_saved(harmonic_dir, "harmonic", locations; floor=C1_LOWER_FLOOR)
    own = map(C6_COUNTRIES) do (fold, ids)
        c6_saved(joinpath(country_fits, fold, "linear"), "linear", ids)
    end

    training = fit_observations(files, screen, locations)
    weather = Geo.read_weather(weather_path)
    full_panel, _ = build_pilot_panel(training, weather, lag, locations)
    train_digest = training.digests["training_observations_sha256"]
    for saved in (linear, harmonic, constant, lower_harmonics)
        c6_check_inputs(saved, pin, train_digest, full_panel)
    end
    settings = (own=nothing, common_harmonic=c1_dispersion(harmonic.parameters),
                common_linear=c1_dispersion(linear.parameters))
    fit_settings = ("lag_days", "screen", "japan_law", "pcr_law", "history_max", "weather_sha256",
                    "generation_mass", "recovery_mass", "japan_delay_mass", "us_delay_mass",
                    "daily_waning", "daily_importation_fraction", "prehistory_days", "pcr_background",
                    "local_upper_bounds", "japan_shape_bounds", "pcr_concentration_bounds",
                    "training_bounds", "seed", "starts", "maximum_iterations", "optimizer",
                    "gradient_tolerance")
    record = Dict{String,Any}(k => pin[k] for k in fit_settings)
    merge!(record, Dict("synthetic" => false, "sensitivity" => "M7 C6", "started_at_utc" => started,
        "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
        "julia" => string(VERSION), "threads" => Threads.nthreads(), "blas_threads" => BLAS.get_num_threads(),
        "environment_sha256" => digest(joinpath(ROOT, "environments", "pilot-profile", "Manifest.toml")),
        "pinned_linear" => linear.pins, "pinned_harmonic" => harmonic.pins,
        "zero_slopes" => constant.pins, "lower_harmonics" => lower_harmonics.pins,
        "common_dispersion" => Dict(string(k) => Dict(pairs(d)) for (k, d) in pairs(settings) if d !== nothing),
        training.digests..., "demography_sha256" => Dict(row.id => row.demography_sha256 for row in full_panel)))

    dest = abspath(output)
    mktempdir(mkpath(dirname(dest))) do scratch
        converged = true
        for (country, saved, donor) in ((:japan, own.japan, own.us), (:us, own.us, own.japan))
            ids = saved.fit_record["locations"]
            ref = Geo.weather_reference(weather, ids)
            vec(ref.centre) ≈ saved.fit_record["weather_mean"] && vec(ref.scale) ≈ saved.fit_record["weather_sd"] ||
                error("Country fit uses a different weather reference")
            rows, _ = build_pilot_panel(training, weather, lag, ids; ref)
            digest = c6_country_training_digest(training.training, ids)
            c6_check_inputs(saved, pin, digest, rows)
            local_record = merge(record, Dict("target_country" => string(country),
                "training_observations_sha256" => digest,
                "demography_sha256" => Dict(row.id => row.demography_sha256 for row in rows)))
            converged &= fit_c6_direction(joinpath(scratch, string(country)), training_fit_panel(rows, "linear"),
                                          saved, donor, local_record, country == :japan)
        end

        if converged
            tuning = fit_observations(files, screen, locations; tuning=true)
            filter(r -> r["strict_period"] == "train", tuning.rows) == training.rows ||
                error("Training rows differ from scoring input")
            full_tuning, _ = build_pilot_panel(tuning, weather, lag, locations; tuning=true)
            zero_scores = c6_model_scores(full_tuning, constant, settings)
            harmonics = c6_model_scores(full_tuning, lower_harmonics, settings)
            open(joinpath(scratch, "scores.csv"), "w") do io
                csv(io, "target", "location_id", "dispersion", "weeks", "borrowed", "zero_slopes", "own_slopes",
                    "harmonics", "borrowed_minus_zero", "weakens_claim", "training_weeks",
                    "training_borrowed", "training_zero", "training_own", "training_harmonics")
                for (country, saved) in pairs(own)
                    ids = saved.fit_record["locations"]
                    rows, _ = build_pilot_panel(tuning, weather, lag, ids; tuning=true)
                    borrowed = c6_saved(joinpath(scratch, string(country)), "linear", ids; floor=C1_LOWER_FLOOR)
                    write_c6_scores(io, country, c6_model_scores(rows, borrowed, settings),
                                    zero_scores, c6_model_scores(rows, saved, settings), harmonics)
                end
            end
            record["tuning_bounds"] = string.([first(TUNING_PERIOD), last(TUNING_PERIOD)])
            merge!(record, tuning.digests)
        end
        record["target_countries"] = ["japan", "us"]
        record["converged"] = converged
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(scratch, "run.toml"), "w")
        mv(scratch, dest)
        converged || error("C6 failed convergence. See the training run records.")
    end
    return dest
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 8 || error("usage: pilot_c6_borrowed_slopes.jl DEMOGRAPHY TRAINING TUNING WEATHER COUNTRY_FITS C2_CONSTANT C1_HARMONIC_0.5 OUTPUT")
    BLAS.set_num_threads(1)
    run_c6(RetainedObservationFiles(ARGS[1:3]...), ARGS[4:end]...)
end
