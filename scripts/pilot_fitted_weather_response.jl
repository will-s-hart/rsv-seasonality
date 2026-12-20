#!/usr/bin/env julia
# Run with --project=environments/pilot-profile. Read a saved fit and pinned weather only.
include("pilot_tuning_score.jl")

"""
    run_fitted_weather_response(fit_directory, weather_path, output)

Export the fitted shared weather contribution to log reproduction at each
retained location's daily weather on the 2013–2016 training calendar. Dates
cover the weather reference, including dates between or beyond complete
observation weeks. Physical weather values are from the saved fit's lagged
predictor date. The fit's pooled scaling and neural centring are preserved.
"""
function run_fitted_weather_response(fit_directory, weather_path, output; synthetic=false)
    ispath(output) && throw(ArgumentError("choose a new output directory"))
    started_at = now(UTC)
    run_text = read(joinpath(fit_directory, "run.toml"), String)
    parameters_text = read(joinpath(fit_directory, "parameters.toml"), String)
    fit_record, parameters = TOML.parse(run_text), TOML.parse(parameters_text)
    check_pilot_tuning_fit(fit_directory, fit_record, parameters; synthetic)
    variant = fit_record["variant"]
    variant in ("linear", "shared_neural") ||
        throw(ArgumentError("expected a shared linear or shared neural fit"))
    locations, lag = fit_record["locations"], fit_record["lag_days"]
    weather_pin = fit_record["weather_sha256"]
    if !synthetic && weather_pin != Geo.REGIONAL_SHA
        throw(ArgumentError("saved fit does not use the pinned regional weather"))
    end
    weather = synthetic ? Geo.read_weather(weather_path; expected_sha256=weather_pin) :
                          Geo.read_weather(weather_path)
    reference = Geo.weather_reference(weather, locations)
    vec(reference.centre) ≈ fit_record["weather_mean"] && vec(reference.scale) ≈ fit_record["weather_sd"] ||
        throw(ArgumentError("saved fit and weather reference use different scaling"))

    days = Geo.REFERENCE
    weather_days = days .- Day(lag)
    panel = map(locations) do id
        coordinates = Geo.weather_matrix(weather[id], weather_days)
        (; id, coordinates, standardised_weather=(coordinates .- reference.centre) ./ reference.scale)
    end
    design = training_fit_panel(panel, variant; hidden_units=get(fit_record, "hidden_units", nothing),
                                reference=reference.standardised)
    weights = parameters["weights"]
    all(x -> x isa Real && isfinite(x), weights) &&
        all(row -> length(row.weights) == length(weights) && parameters["locations"][row.id]["weights"] == weights,
            design) || throw(ArgumentError("saved location weights do not match the shared fit"))

    destination = abspath(output)
    return mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "response"))
        open(joinpath(result, "weather-response.csv"), "w") do io
            csv(io, "variant", "location_id", "model_date", "weather_date", "temperature_c",
                "specific_humidity_g_kg", "log_reproduction_weather_contribution")
            for row in design
                coefficients, features = model_features(view(weights, row.weights), row.features)
                response = features' * coefficients
                for (day, weather_day, coordinates, value) in zip(days, weather_days, eachcol(row.coordinates), response)
                    csv(io, variant, row.id, day, weather_day, coordinates..., value)
                end
            end
        end
        record = Dict(
            "synthetic" => synthetic, "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
            "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
            "julia" => string(VERSION),
            "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
            "source_fit_run_sha256" => bytes2hex(sha256(run_text)),
            "source_fit_parameters_sha256" => bytes2hex(sha256(parameters_text)),
            "weather_sha256" => weather_pin, "source_fit" => fit_record,
            "started_at_utc" => started_at, "finished_at_utc" => now(UTC),
        )
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
        return length(locations) * length(days)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 3 || throw(ArgumentError(
        "usage: pilot_fitted_weather_response.jl FIT_DIRECTORY REGIONAL_WEATHER_CSV NEW_OUTPUT_DIRECTORY"))
    rows = run_fitted_weather_response(ARGS...)
    println("Wrote $rows training-weather responses")
end
