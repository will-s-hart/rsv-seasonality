#!/usr/bin/env julia
# The M2 country-mixed readout on shared 2013–2016 weather. No weekly inputs.
include("pilot_tuning_score.jl")
include("pilot_mixed_weather_svg.jl")

include("pilot_mixed_weather_cells.jl")

function write_mixed_weather_cells(io, rows)
    csv(io, "temperature_lower_c", "specific_humidity_lower_g_kg",
        "jp_01_days", "jp_47_days", "hhs1_days", "hhs5_days", "min_country_days",
        "japan_log_multiplier", "us_log_multiplier", "paired_log_ratio",
        "own_weather_log_ratio", "composition_log_difference",
        "paired_log_ratio_on_japan_weather", "paired_log_ratio_on_us_weather")
    for row in rows
        c = row.contrast
        fields = isnothing(c) ? ntuple(_ -> "", 7) :
            (c.japan, c.us, c.paired, c.own, c.composition, c.paired_on_japan, c.paired_on_us)
        csv(io, row.key..., row.counts..., row.support, fields...)
    end
end

function run_mixed_weather_map(fit_directory, weather_path, output; synthetic=false)
    ispath(output) && throw(ArgumentError("choose a new output directory"))
    started = now(UTC)
    fit_text = read(joinpath(fit_directory, "run.toml"), String)
    parameter_text = read(joinpath(fit_directory, "parameters.toml"), String)
    fit, parameters = TOML.parse(fit_text), TOML.parse(parameter_text)
    check_pilot_tuning_fit(fit_directory, fit, parameters; synthetic)
    fit["variant"] == "country_mixed_neural" && fit["lag_days"] == 0 &&
        Set(fit["locations"]) == Set(IDS) ||
        throw(ArgumentError("expected an all-location, zero-lag country-mixed neural fit"))
    selected = fit["selected_fit"]
    selected["converged"] === true && 0 <= selected["gradient_maximum"] <= 1e-4 ||
        throw(ArgumentError("selected fit failed the gradient criterion"))
    pin = fit["weather_sha256"]
    synthetic || pin == Geo.REGIONAL_SHA || throw(ArgumentError("expected the pinned regional weather"))
    grid = mixed_weather_cells(Geo.read_weather(weather_path; expected_sha256=pin))
    vec(grid.ref.centre) ≈ fit["weather_mean"] && vec(grid.ref.scale) ≈ fit["weather_sd"] ||
        throw(ArgumentError("weather scaling differs from training"))
    rows = mixed_weather_map(grid, parameters["weights"])
    shared = count(r -> r.support > 0, rows)
    record = Dict(
        "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
        "julia" => string(VERSION), "synthetic" => synthetic,
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        "source_fit_run_sha256" => bytes2hex(sha256(fit_text)),
        "source_fit_parameters_sha256" => bytes2hex(sha256(parameter_text)),
        "source_fit" => fit, "weather_sha256" => pin,
        "temperature_bin_c" => 2, "specific_humidity_bin_g_kg" => 1,
        "bins" => "lower inclusive, upper exclusive, origin zero",
        "reference_rule" => "maximise min country days, nearest observed point to country-balanced standardised cell mean",
        "reference_temperature_c" => grid.reference[1], "reference_specific_humidity_g_kg" => grid.reference[2],
        "weighting" => "half per country within cell, equal location-days within country",
        "contrast" => "Japan minus US log multiplier relative to common reference",
        "occupied_cells" => length(rows), "shared_cells" => shared, "started_at_utc" => started,
    )
    dest = abspath(output)
    mktempdir(mkpath(dirname(dest))) do temp
        result = mkdir(joinpath(temp, "map"))
        open(io -> write_mixed_weather_cells(io, rows), joinpath(result, "cells.csv"), "w")
        open(io -> write_mixed_weather_svg(io, rows, grid.reference, synthetic),
             joinpath(result, "map.svg"), "w")
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, dest)
    end
    return (; occupied=length(rows), shared)
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 3 || throw(ArgumentError(
        "usage: pilot_mixed_weather_map.jl FIT_DIRECTORY REGIONAL_WEATHER_CSV NEW_OUTPUT_DIRECTORY"))
    summary = run_mixed_weather_map(ARGS...)
    println("Both countries occupy $(summary.shared) of $(summary.occupied) weather cells.")
end
