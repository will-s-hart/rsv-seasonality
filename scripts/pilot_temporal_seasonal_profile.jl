#!/usr/bin/env julia
# M5 seasonal-profile linear fit and blind temporal distributions.
include("pilot_blind_predictions.jl")

const SEASONAL_PROFILE_ROLE = "seasonal-profile-linear"

struct PilotSeasonalWeather{Profiles}
    profiles::Profiles
end

function seasonal_weather_profile(series, centre, scale)
    # Match the 2017 profile refit, averaging standardized training weather.
    days = Geo.REFERENCE
    standardised = (Geo.weather_matrix(series, days) .- centre) ./ scale
    training_years = year(first(days)):year(last(days))
    profile = Dict(map(Date(2001, 1, 1):Day(1):Date(2001, 12, 31)) do date
        matching = [Date(y, month(date), day(date)) for y in training_years]
        columns = [Dates.value(d - first(days)) + 1 for d in matching]
        return (month(date), day(date)) => vec(mean(view(standardised, :, columns); dims=2))
    end)
    profile[(2, 29)] = (profile[(2, 28)] + profile[(3, 1)]) / 2
    return profile
end

function pilot_seasonal_weather(weather, fit_record)
    centre = reshape(fit_record["weather_mean"], 2, 1)
    scale = reshape(fit_record["weather_sd"], 2, 1)
    # Preserve the primary's centre and scale in the fit record. Linear forcing
    # uses the standardized profile directly.
    reference = (; centre, scale, standardised=nothing)
    profiles = Dict(id => seasonal_weather_profile(weather[id], centre, scale) for id in IDS)
    return PilotSeasonalWeather(profiles), reference
end

function pilot_predictor_row(id, days, weeks, weather::PilotSeasonalWeather, ref, lag, demography)
    lag == 0 || throw(ArgumentError("the seasonal-profile recipe requires zero lag"))
    profile = weather.profiles[id]
    features = reduce(hcat, [profile[(month(date), day(date))] for date in days])
    daily = pilot_daily_demography(id, days, demography)
    return (; id, days, weeks, features, standardised_weather=features, daily...)
end

function read_seasonal_profile_config(path)
    required = (training_config=String, primary_run_sha256=String, primary_parameters_sha256=String)
    secondary = read_pilot_run_config(path, required)
    training_path = joinpath(dirname(path), secondary.config["training_config"])
    training = read_training_fit_configuration(training_path)
    config = training.config
    config["variant"] == "linear" && config["lag_days"] == 0 && Set(config["locations"]) == Set(IDS) ||
        throw(ArgumentError("the seasonal-profile secondary requires the linear-temporal recipe"))
    return (; secondary, training_path, training)
end

function seasonal_profile_provenance(configuration)
    return Dict(
        "forcing" => SEASONAL_PROFILE_ROLE,
        "seasonal_profile_configuration" => configuration.config,
        "seasonal_profile_configuration_sha256" => configuration.sha256,
        "primary_run_sha256" => configuration.config["primary_run_sha256"],
        "primary_parameters_sha256" => configuration.config["primary_parameters_sha256"],
        "profile_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
        "profile_leap_day" => "mean of February 28 and March 1",
    )
end

function run_seasonal_profile_fit(config_path, primary_fit, demography, training_csv, weather_path, output)
    (; secondary, training_path, training) = read_seasonal_profile_config(config_path)
    provenance = seasonal_profile_provenance(secondary)
    fit_record = TOML.parse(read_prediction_pinned(joinpath(primary_fit, "run.toml"), provenance["primary_run_sha256"]))
    parameters = TOML.parse(read_prediction_pinned(joinpath(primary_fit, "parameters.toml"),
                                                   provenance["primary_parameters_sha256"]))
    check_pilot_tuning_fit(primary_fit, fit_record, parameters; expected_config=training)
    blind_fit_role(fit_record, IDS) == "comparison" &&
        fit_record["run_configuration_sha256"] == training.sha256 &&
        fit_record["weather_sha256"] == Geo.REGIONAL_SHA ||
        throw(ArgumentError("the primary fit must match the pinned linear-temporal recipe and weather"))

    function build_profile_panel(inputs, weather, lag, locations)
        check_tuning_training_input(fit_record, inputs.digests)
        profile, ref = pilot_seasonal_weather(weather, fit_record)
        panel, _ = build_pilot_panel(inputs, profile, lag, locations; ref)
        all(row -> row.demography_sha256 == fit_record["demography_sha256"][row.id], panel) ||
            throw(ArgumentError("seasonal-profile demography differs from the primary linear fit"))
        return panel, ref
    end

    observations = RetainedObservationFiles(demography, training_csv, nothing)
    return run_configured_training_fit(observations, weather_path, output, training_path;
                                       build_panel=build_profile_panel, extra_record=provenance)
end

function run_seasonal_profile_predictions(config_path, fit_directory, run_pin, parameters_pin,
                                          demography, weather_path, exposure_path, output;
                                          inventory=TOML.parsefile(joinpath(ROOT, "data", "analysis-inputs.toml")),
                                          synthetic=false)
    ispath(output) && throw(ArgumentError("choose a new prediction output directory"))
    started_at = now(UTC)
    (; secondary, training) = read_seasonal_profile_config(config_path)
    provenance = seasonal_profile_provenance(secondary)
    fit_record = TOML.parse(read_prediction_pinned(joinpath(fit_directory, "run.toml"), run_pin))
    parameters = TOML.parse(read_prediction_pinned(joinpath(fit_directory, "parameters.toml"), parameters_pin))
    check_pilot_tuning_fit(fit_directory, fit_record, parameters; expected_config=training, synthetic)
    all(get(fit_record, key, nothing) == value for (key, value) in provenance) &&
        fit_record["run_configuration_sha256"] == training.sha256 &&
        blind_fit_role(fit_record, IDS) == "comparison" ||
        throw(ArgumentError("expected a seasonal-profile fit from the supplied configuration"))

    weather_pin = fit_record["weather_sha256"]
    (synthetic || weather_pin == Geo.REGIONAL_SHA) ||
        throw(ArgumentError("the seasonal-profile fit uses a different weather release"))
    weather = Geo.read_weather(weather_path; expected_sha256=weather_pin)
    profile, ref = pilot_seasonal_weather(weather, fit_record)
    weekly_pin = inventory["unresolved"]["climate"]["weekly_panel_sha256"]
    exposure_pin = inventory["pilot_prediction_exposure"]["sha256"]["none"]
    weeks = blind_prediction_weeks(read_prediction_pinned(exposure_path, exposure_pin), IDS)
    demography_pins = inventory["pilot_demography"]["sha256"]
    rows = map(IDS) do id
        selected = filter(week -> week.id == id, weeks)
        return blind_distribution_rows("none", id, id, selected, profile, ref, demography,
                                       fit_record, parameters, demography_pins)
    end

    destination = abspath(output)
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "prediction"))
        distribution_path = joinpath(result, "distributions.csv")
        write_blind_distributions(distribution_path, reduce(vcat, rows))
        prediction_pin = digest(distribution_path)
        record = Dict(
            provenance..., "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
            "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
            "julia" => string(VERSION), "synthetic" => synthetic,
            "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
            "started_at_utc" => started_at, "finished_at_utc" => now(UTC),
            "target" => "none", "role" => SEASONAL_PROFILE_ROLE, "screen" => "baseline",
            "weekly_sha256" => weekly_pin, "prediction_exposure_sha256" => exposure_pin,
            "prediction_sha256" => prediction_pin, "evaluation_score_inputs_sha256" => prediction_pin,
            "training_run_sha256" => run_pin, "training_parameters_sha256" => parameters_pin,
            "weather_sha256" => weather_pin,
            "demography_sha256" => Dict(id => demography_pins[id] for id in IDS),
            "training_bounds" => fit_record["training_bounds"],
            "evaluation_bounds" => [string(first(PILOT_EVALUATION_PERIOD)), string(last(PILOT_EVALUATION_PERIOD))],
            "run_configuration" => training.config, "run_configuration_sha256" => training.sha256,
        )
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
    return destination
end

if abspath(PROGRAM_FILE) == @__FILE__
    BLAS.set_num_threads(1)
    if length(ARGS) == 7 && first(ARGS) == "fit"
        run_seasonal_profile_fit(ARGS[2:end]...)
    elseif length(ARGS) == 9 && first(ARGS) == "predict"
        run_seasonal_profile_predictions(ARGS[2:end]...)
    else
        error("usage: pilot_temporal_seasonal_profile.jl fit CONFIG PRIMARY_LINEAR_FIT DEMOGRAPHY TRAINING_CSV WEATHER NEW_OUTPUT\n" *
              "   or: pilot_temporal_seasonal_profile.jl predict CONFIG FIT_DIRECTORY FIT_RUN_SHA256 " *
              "FIT_PARAMETERS_SHA256 DEMOGRAPHY WEATHER EXPOSURE_CSV NEW_OUTPUT")
    end
end
