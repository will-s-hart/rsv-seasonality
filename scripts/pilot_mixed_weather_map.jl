#!/usr/bin/env julia
# The M2 country-mixed readout on shared 2013–2016 weather. No weekly inputs.
include("pilot_tuning_score.jl")
include("pilot_mixed_weather_svg.jl")

# Same zero-origin, half-open cells as the training-weather support map.
weather_cell(t, q) = (2 * floor(Int, t / 2), floor(Int, q))

function mixed_weather_cells(weather)
    points = reduce(hcat, [Geo.weather_matrix(weather[id], Geo.REFERENCE) for id in IDS])
    ref = Geo.weather_reference(weather, IDS)
    locations = repeat(collect(IDS); inner=length(Geo.REFERENCE))
    members = Dict{Tuple{Int,Int},Vector{Int}}()
    for (i, point) in enumerate(eachcol(points))
        push!(get!(Vector{Int}, members, weather_cell(point...)), i)
    end
    cells = map(sort!(collect(keys(members)))) do key
        indices = members[key]
        jp = filter(i -> Geo.is_japan(locations[i]), indices)
        us = filter(i -> !Geo.is_japan(locations[i]), indices)
        counts = map(id -> count(i -> locations[i] == id, indices), IDS)
        (; key, jp, us, counts, support=min(length(jp), length(us)))
    end
    # Select the reference using weather alone. Ties go to the first sorted
    # cell, then the first observed point in location and calendar order.
    best = argmax(c -> c.support, cells)
    best.support > 0 || throw(ArgumentError("no weather cell contains both countries"))
    z = ref.standardised
    centre = vec(mean(z[:, best.jp]; dims=2) + mean(z[:, best.us]; dims=2)) / 2
    anchor = argmin(i -> sum(abs2, z[:, i] .- centre), members[best.key])
    return (; ref, cells, anchor, reference=Tuple(points[:, anchor]))
end

function mixed_weather_map(grid, weights)
    z = grid.ref.standardised
    # Use the same training transform and signed readouts as the fit. Both
    # curves see every point in exactly the same order before stratification.
    raw = [(; id, standardised_weather=z) for id in ("JP-01", "hhs1")]
    panel = training_fit_panel(raw, "country_mixed_neural";
                               hidden_units=length(weights) ÷ 5, reference=z)
    curves = map(panel) do row
        coefficients, features = model_features(weights, row.features)
        f = features' * coefficients
        f .- f[grid.anchor]
    end
    responses = permutedims(hcat(curves...))
    return map(grid.cells) do cell
        contrast = cell.support == 0 ? nothing :
            paired_climate_contrast(view(responses, :, cell.jp), view(responses, :, cell.us))
        (; cell.key, cell.counts, cell.support, contrast)
    end
end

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
