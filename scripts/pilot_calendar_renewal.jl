#!/usr/bin/env julia
# M7 C2(b–d), fit on 2013–2016 and score on the 2017 tuning weeks.
include("pilot_c1_harmonic_refits.jl")

const C2_RENEWAL_ARMS = (c="constant", b="shared_harmonics", d="annual_harmonics")
const C2_RENEWAL_FLOOR = 0.5
const C2_RENEWAL_STARTS = 24
const C2_RENEWAL_SEED = 20261209

function fit_calendar_renewal(directory, panel, record, iterations, variant; constant=nothing)
    fit_panel = training_fit_panel(panel, variant)
    # Keep all nuisance parameters and dispersions at C2(c)'s endpoint.
    warm = constant === nothing ? () : [vcat(zeros(training_weight_count(fit_panel)), constant.z)]
    sources = constant === nothing ? String[] : ["C2(c) constant endpoint with zero harmonic weights"]
    fit = fit_renewal_starts(directory, fit_panel, record, C2_RENEWAL_FLOOR, warm, sources;
                             variant, seed=C2_RENEWAL_SEED, iterations, seeded_starts=C2_RENEWAL_STARTS)
    if constant !== nothing
        fit.score >= constant.score - 1e-6 ||
            error("$variant lost training log likelihood relative to constant transmission")
    end
    return fit
end

function write_calendar_renewal_comparison(io, panel, linear, harmonic, output)
    csv(io, "arm", "location_id", "dispersion_setting", "tuning_weeks",
        "calendar_log_score", "linear_log_score", "linear_minus_calendar", "weakens_claim")
    linear_dispersion = c1_dispersion(linear.parameters)
    harmonic_dispersion = c1_dispersion(harmonic.parameters)
    linear_rows = training_fit_panel(panel, "linear")

    for (arm, variant) in pairs(C2_RENEWAL_ARMS)
        baseline = read_pilot_tuning_fit(joinpath(output, string(arm)))
        baseline.fit_record["selected_fit"]["converged"] || error("C2($arm) is not converged")
        own_dispersion = c1_dispersion(baseline.parameters)
        settings = (own=(own_dispersion, linear_dispersion),
                    common_harmonic=(harmonic_dispersion, harmonic_dispersion),
                    common_linear=(linear_dispersion, linear_dispersion))
        calendar_rows = training_fit_panel(panel, variant)
        for (row, linear_row) in zip(calendar_rows, linear_rows)
            tuning = findall(r -> r["strict_period"] == "tune", row.rows)
            length(tuning) == 52 || error("expected 52 complete tuning weeks for $(row.id)")
            calendar_predictions = fixed_fit_predictions(row, baseline.parameters, baseline.fit_record)
            linear_predictions = fixed_fit_predictions(linear_row, linear.parameters, linear.fit_record)
            for predicted in (calendar_predictions, linear_predictions)
                population_balance_error(predicted.trajectory, row.demo) < 1e-10 || error("Population balance failed")
            end
            for (setting, (calendar_anchor, linear_anchor)) in pairs(settings)
                calendar = sum(exact_training_mass(row.observations[i], calendar_predictions.means[i], calendar_anchor)
                               for i in tuning)
                linear_score = sum(exact_training_mass(row.observations[i], linear_predictions.means[i], linear_anchor)
                                   for i in tuning)
                gain = linear_score - calendar
                weakens = gain <= (setting == :own ? 6.14 : 0)
                csv(io, arm, row.id, setting, length(tuning), calendar, linear_score, gain, weakens)
            end
        end
    end
end

function run_calendar_renewal(files::RetainedObservationFiles, weather_path, output)
    ispath(output) && throw(ArgumentError("choose a new C2 output directory"))
    started_at = now(UTC)
    harmonic = c1_pin("temporal", "harmonic")
    linear = c1_pin("temporal", "linear")
    pin = harmonic.fit_record
    screen, lag, locations = (pin[key] for key in ("screen", "lag_days", "locations"))
    pin["history_max"] == HISTORY_MAX || error("C2 needs the frozen opening prehistory cap")
    inputs = fit_observations(files, screen, locations)
    for model in (harmonic, linear)
        check_tuning_training_input(model.fit_record, inputs.digests)
    end
    weather = Geo.read_weather(weather_path)
    panel, ref = build_pilot_panel(inputs, weather, lag, locations)
    demography_hashes = Dict(row.id => row.demography_sha256 for row in panel)
    all(model -> model.fit_record["demography_sha256"] == demography_hashes, (harmonic, linear)) ||
        error("C2 needs the frozen fit demography")

    record = Dict{String,Any}(
        "commit" => readchomp(`git -C $ROOT rev-parse HEAD`), "julia" => string(VERSION),
        "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
        "environment_sha256" => digest(joinpath(ROOT, "environments", "pilot-profile", "Manifest.toml")),
        "started_at_utc" => started_at, "synthetic" => false, "sensitivity" => "M7 C2",
        "fold" => "temporal", "locations" => locations, "weather_sha256" => Geo.REGIONAL_SHA,
        "weather_mean" => vec(ref.centre), "weather_sd" => vec(ref.scale), inputs.digests...,
        "demography_sha256" => demography_hashes, "pinned_harmonic" => harmonic.pins,
        "pinned_linear" => linear.pins, "threads" => Threads.nthreads(),
        "harmonic_origin" => string(SEASONAL_ORIGIN), "harmonic_period_days" => SEASONAL_PERIOD_DAYS)
    for key in ("daily_waning", "daily_importation_fraction", "history_max", "lag_days", "japan_law",
                "pcr_law", "screen", "training_bounds", "generation_mass", "recovery_mass", "japan_delay_mass",
                "us_delay_mass", "prehistory_days", "optimizer", "gradient_tolerance", "local_upper_bounds",
                "japan_shape_bounds", "pcr_concentration_bounds", "pcr_background")
        record[key] = pin[key]
    end
    dest = abspath(output)
    mktempdir(mkpath(dirname(dest))) do scratch
        result = mkdir(joinpath(scratch, "calendar-renewal"))
        constant = nothing
        converged = true
        for (arm, variant) in pairs(C2_RENEWAL_ARMS)
            fit = fit_calendar_renewal(joinpath(result, string(arm)), panel,
                                       merge(record, Dict("arm" => string(arm))),
                                       pin["maximum_iterations"], variant; constant)
            arm == :c && (constant = fit)
            converged &= fit.converged
        end

        # Only load tuning outcomes after the training endpoints are selected.
        if converged
            scoring = fit_observations(files, screen, locations; tuning=true)
            filter(r -> r["strict_period"] == "train", scoring.rows) == inputs.rows ||
                error("training rows differ from scoring input")
            tuning_panel, _ = build_pilot_panel(scoring, weather, lag, locations; tuning=true, ref)
            open(io -> write_calendar_renewal_comparison(io, tuning_panel, linear, harmonic, result),
                 joinpath(result, "locations.csv"), "w")
            record["tuning_bounds"] = string.([first(TUNING_PERIOD), last(TUNING_PERIOD)])
            record["tuning_observations_sha256"] = scoring.digests["tuning_observations_sha256"]
        end
        record["arms"] = [string(arm) for arm in keys(C2_RENEWAL_ARMS)]
        record["converged"] = converged
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, dest)
        converged || error("C2 renewal arms failed convergence. See the training run records.")
    end
    return dest
end

if abspath(PROGRAM_FILE) == @__FILE__
    files, args = fit_observation_args(ARGS; tuning=true)
    files isa RetainedObservationFiles && length(args) == 2 ||
        error("usage: pilot_calendar_renewal.jl --retained-observations DEMOGRAPHY TRAINING_CSV TUNING_CSV WEATHER NEW_OUTPUT")
    BLAS.set_num_threads(1)
    run_calendar_renewal(files, args...)
end
