#!/usr/bin/env julia
# Use the saved fits and the #549 training-weather export, without outcome data.
include("pilot_shared_response_agreement.jl")

using Printf
using RSVSeasonality: climate_response

const SLOPE_ZERO = 1e-7
const SLOPE_STEP = 1e-4
const SLOPE_FD_ATOL = 1e-7
const SLOPE_AXES = ("temperature_c", "specific_humidity_g_kg")

slope_sign(x) = abs(x) <= SLOPE_ZERO ? 0 : sign(x)

function slope_statistics(linear, neural)
    linear_sign = slope_sign.(linear)
    neural_sign = slope_sign.(neural)
    paired_signs = linear_sign .* neural_sign
    same, opposite = count(==(1), paired_signs), count(==(-1), paired_signs)
    return (; same, opposite, any_zero=length(neural) - same - opposite,
            negative=count(<(0), neural_sign), zero=count(iszero, neural_sign),
            positive=count(>(0), neural_sign), quantiles=quantile(neural, [0.1, 0.5, 0.9]))
end

function neural_weather_slopes(units, weather, mean_weather, scale)
    standardised = (weather .- mean_weather) ./ scale
    # The training-reference mean is a constant in the two weather coordinates.
    return [sum(unit -> begin
                     a, b, bias, output = unit
                     activation = tanh(a * day[1] + b * day[2] + bias)
                     output * unit[axis] * (1 - activation) * (1 + activation)
                 end, eachrow(units)) / scale[axis]
            for axis in 1:2, day in eachcol(standardised)]
end

function check_slope_differences(response, weather, analytic)
    return map(1:2) do axis
        step = zeros(eltype(weather), 2)
        step[axis] = SLOPE_STEP
        central = (response(weather .+ step) .- response(weather .- step)) ./ (2SLOPE_STEP)
        discrepancy = maximum(abs, central .- view(analytic, axis, :))
        discrepancy <= SLOPE_FD_ATOL || error("Finite-difference check failed on axis $axis: $discrepancy")
        discrepancy
    end
end

function saved_slope_fit(archive, fit_dir, export_stem, variant)
    producer_bytes = read(joinpath(archive, export_stem * "-run.toml"))
    producer_sha = bytes2hex(sha256(producer_bytes))
    producer = TOML.parse(String(producer_bytes))
    run_bytes = read(joinpath(fit_dir, "run.toml"))
    parameters_bytes = read(joinpath(fit_dir, "parameters.toml"))
    run_sha, parameters_sha = map(bytes -> bytes2hex(sha256(bytes)), (run_bytes, parameters_bytes))
    run_sha == producer["source_fit_run_sha256"] &&
        parameters_sha == producer["source_fit_parameters_sha256"] ||
        error("Use the saved $variant fit that produced the archived weather response")
    fit = TOML.parse(String(run_bytes))
    fit["variant"] == variant && fit["synthetic"] === false && fit["training_only"] === true &&
        Set(fit["locations"]) == Set(LOCATIONS) && fit["lag_days"] == 0 &&
        fit["training_bounds"] == string.([first(REFERENCE), last(REFERENCE)]) ||
        error("Expected an empirical zero-lag four-location training fit for $variant")
    if variant == "shared_neural"
        fit["hidden_units"] == 4 && fit["l2_penalty"] == 0.1 ||
            error("Expected the four-unit shared neural fit with L2 penalty 0.1")
    end
    weights = TOML.parse(String(parameters_bytes))["weights"]
    scale = fit["weather_sd"]
    length(weights) == (variant == "linear" ? 2 : 16) && all(isfinite, weights) &&
        length(scale) == 2 && all(x -> isfinite(x) && x > 0, scale) ||
        error("Invalid shared weights or weather scale in $variant fit")
    record = Dict("run_sha256" => run_sha, "parameters_sha256" => parameters_sha,
                  "response_export_run_sha256" => producer_sha, "source_fit" => fit)
    return (; weights, mean=fit["weather_mean"], scale, record)
end

function paired_slope_weather(linear, neural, support)
    length(linear) == length(neural) == length(LOCATIONS) * length(REFERENCE) ||
        error("Expected complete paired training dates")
    return map(Iterators.product(LOCATIONS, REFERENCE)) do (location, day)
        weather_day, t, q, _ = linear[(location, day)]
        neural_day, nt, nq, _ = neural[(location, day)]
        (weather_day, t, q) == (neural_day, nt, nq) && weather_day == day ||
            error("Unmatched zero-lag weather for $location on $day")
        cell = agreement_cell(t, q)
        japan, us = support[cell]
        return (; location, coordinates=(t, q), cell, shared=japan > 0 && us > 0)
    end
end

function slope_cell_summary(support, paired, linear, neural)
    members = Dict{Tuple{Int,Int},Vector{Int}}()
    for (i, row) in enumerate(paired)
        push!(get!(Vector{Int}, members, row.cell), i)
    end
    return map(sort!(collect(keys(support)))) do cell
        japan, us = support[cell]
        indices = get(members, cell, Int[])
        if japan > 0 && us > 0
            length(indices) == japan + us || error("Response and support counts differ in $cell")
            by_axis = ntuple(i -> slope_statistics(linear[i, indices], neural[i, indices]), 2)
        else
            by_axis = nothing
        end
        return (; cell, japan, us, by_axis)
    end
end

function write_slope_summary(io, paired, linear, neural)
    csv(io, "location_id", "axis", "shared_days", "linear_slope", "neural_negative", "neural_zero",
        "neural_positive", "same_sign", "opposite_sign", "any_zero", "neural_p10", "neural_median", "neural_p90")
    for location in ("pooled", LOCATIONS...), (axis, name) in enumerate(SLOPE_AXES)
        indices = location == "pooled" ? eachindex(paired) : findall(row -> row.location == location, paired)
        stats = slope_statistics(linear[axis, indices], neural[axis, indices])
        csv(io, location, name, length(indices), linear[axis, first(indices)],
            stats.negative, stats.zero, stats.positive, stats.same, stats.opposite, stats.any_zero,
            stats.quantiles...)
    end
end

function write_slope_cells(io, cells)
    csv(io, "temperature_lower_c", "specific_humidity_lower_g_kg", "japan_location_days",
        "us_location_days", "axis", "same_sign", "opposite_sign", "any_zero", "neural_median")
    for row in cells, (axis, name) in enumerate(SLOPE_AXES)
        values = if isnothing(row.by_axis)
            ("", "", "", "")
        else
            stats = row.by_axis[axis]
            (stats.same, stats.opposite, stats.any_zero, stats.quantiles[2])
        end
        csv(io, row.cell..., row.japan, row.us, name, values...)
    end
end

function slope_colour(fraction)
    # Colour endpoints distinguish opposite from matching directions.
    rgb = round.(Int, (1 - fraction) .* (167, 65, 25) .+ fraction .* (28, 107, 151))
    return "rgb($(join(rgb, ',')))"
end

function write_slope_figure(io, cells, linear, shared_days)
    t0, t_last = extrema(row -> row.cell[1], cells)
    q0, q_last = extrema(row -> row.cell[2], cells)
    t1, q1 = t_last + 2, q_last + 1
    width, height = 408, 218
    x(t) = width * (t - t0) / (t1 - t0)
    y(q) = height * (q1 - q) / (q1 - q0)
    label(x, y, value; size=13, anchor="start", weight=400) = println(io,
        """<text x="$x" y="$y" font-size="$size" text-anchor="$anchor" font-weight="$weight">$value</text>""")
    shared_cells = count(row -> !isnothing(row.by_axis), cells)
    println(io, """<svg xmlns="http://www.w3.org/2000/svg" width="970" height="490" viewBox="0 0 970 490"
        font-family="DejaVu Sans, sans-serif" fill="#182a3b">
        <title>Agreement in fitted local climate slope signs on shared training weather</title>
        <desc>Two weather maps give the fraction of location-days on which the shared linear and
        four-unit neural fits have the same nonzero partial slope sign. Grey cells have weather
        observations from one country. Each derivative holds the other weather coordinate fixed.</desc>
        <defs><linearGradient id="agreement">
        <stop offset="0%" stop-color="$(slope_colour(0))"/>
        <stop offset="100%" stop-color="$(slope_colour(1))"/>
        </linearGradient></defs>
        <rect width="970" height="490" fill="white"/>""")
    label(44, 39, "Agreement in fitted local climate slope signs", size=25, weight=700)
    label(44, 66, "2013–2016 training weather · $shared_days location-days across $shared_cells shared cells", size=15)

    panels = (("A  Temperature partial slope", "°C", "specific humidity"),
              ("B  Specific-humidity partial slope", "g/kg", "temperature"))
    for (axis, (title, unit, fixed)) in enumerate(panels)
        left = axis == 1 ? 80 : 531
        println(io, """<g transform="translate($left 146)">""")
        label(0, -33, title; size=18, weight=700)
        slope_text = replace(@sprintf("%+.4f", linear[axis]), "-" => "−")
        label(0, -11, "Linear $slope_text log units per $unit · $fixed held fixed")
        for t in (8 * cld(t0, 8)):8:t1
            label(x(t), height + 19, replace(string(t), "-" => "−"); anchor="middle")
        end
        for q in (5 * cld(q0, 5)):5:q1
            label(-9, y(q) + 4, q; anchor="end")
        end
        for row in cells
            t, q = row.cell
            days = row.japan + row.us
            if isnothing(row.by_axis)
                colour, agreement = "#dce1e5", "one country"
            else
                stats = row.by_axis[axis]
                colour = slope_colour(stats.same / days)
                agreement = "$(stats.same) of $days with matching sign"
            end
            println(io, """<rect x="$(x(t))" y="$(y(q + 1))" width="$(x(t0 + 2))"
                height="$(y(q1 - 1))" fill="$colour" stroke="white" stroke-width="0.65"><title>
                [$t, $(t + 2)) °C, [$q, $(q + 1)) g/kg · Japan $(row.japan), US $(row.us) · $agreement
                </title></rect>""")
        end
        println(io, """<rect width="$width" height="$height" fill="none" stroke="#8694a0"/></g>""")
        label(left + width / 2, 405, "Temperature (°C)"; anchor="middle")
    end
    println(io, """<text transform="translate(35 255) rotate(-90)" text-anchor="middle"
                  font-size="13">Specific humidity (g/kg)</text>""")
    label(80, 445, "Location-days with matching nonzero slope signs"; weight=700)
    println(io, """<rect x="480" y="432" width="210" height="15" fill="url(#agreement)"/>
                  <rect x="761" y="432" width="19" height="15" fill="#dce1e5"/>""")
    for (position, name) in zip((480, 585, 690), ("0%", "50%", "100%"))
        label(position, 465, name; anchor="middle")
    end
    label(789, 445, "One country observed")
    println(io, "</svg>")
end

function run_shared_response_slopes(archive, linear_dir, neural_dir, output)
    ispath(output) && error("Choose a new output directory")
    started_at = now(UTC)
    support_rows, linear_rows, neural_rows = map(pair -> agreement_rows(archive, pair...), AGREEMENT_INPUTS)
    support = Dict{Tuple{Int,Int},Tuple{Int,Int}}()
    for row in support_rows
        japan, us = parse.(Int, row[9:10])
        japan + us > 0 && (support[(parse(Int, row[1]), parse(Int, row[3]))] = (japan, us))
    end
    paired = vec(paired_slope_weather(agreement_responses(linear_rows), agreement_responses(neural_rows), support))
    shared = filter(row -> row.shared, paired)
    weather = [row.coordinates[i] for i in 1:2, row in shared]
    linear = saved_slope_fit(archive, linear_dir, "linear", "linear")
    neural = saved_slope_fit(archive, neural_dir, "shared-neural", "shared_neural")
    units = reshape(neural.weights, :, 4)
    reference = ([row.coordinates[i] for i in 1:2, row in paired] .- neural.mean) ./ neural.scale
    linear_slopes = repeat(linear.weights ./ linear.scale, 1, length(shared))
    neural_slopes = neural_weather_slopes(units, weather, neural.mean, neural.scale)
    linear_response(x) = vec(linear.weights' * ((x .- linear.mean) ./ linear.scale))
    neural_response(x) = climate_response(units, (x .- neural.mean) ./ neural.scale, reference)
    linear_error = check_slope_differences(linear_response, weather, linear_slopes)
    neural_error = check_slope_differences(neural_response, weather, neural_slopes)
    cells = slope_cell_summary(support, shared, linear_slopes, neural_slopes)

    root = dirname(@__DIR__)
    record = Dict(
        "commit" => readchomp(`git -C $root rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git -C $root --no-optional-locks status --porcelain --untracked-files=no`)),
        "julia" => string(VERSION), "synthetic" => false, "started_at_utc" => started_at,
        "archive_csv_sha256" => Dict(AGREEMENT_INPUTS), "linear_fit" => linear.record, "neural_fit" => neural.record,
        "reference_start" => first(REFERENCE), "reference_end" => last(REFERENCE),
        "locations" => collect(LOCATIONS), "shared_location_days" => length(shared),
        "axes" => collect(SLOPE_AXES), "bin_widths_c_g_kg" => [2, 1],
        "support" => "zero-origin half-open bins with observations in both countries",
        "weighting" => "one vote per observed location-day in each subset",
        "zero_absolute_tolerance" => SLOPE_ZERO, "central_difference_step" => SLOPE_STEP,
        "central_difference_absolute_tolerance" => SLOPE_FD_ATOL,
        "linear_maximum_absolute_fd_error" => linear_error, "neural_maximum_absolute_fd_error" => neural_error,
    )
    manifest = joinpath(dirname(Base.active_project()), "Manifest.toml")
    isfile(manifest) && (record["environment_manifest_sha256"] = bytes2hex(open(sha256, manifest)))
    destination = abspath(output)
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "slopes"))
        open(io -> write_slope_summary(io, shared, linear_slopes, neural_slopes),
             joinpath(result, "slope-summary.csv"), "w")
        open(io -> write_slope_cells(io, cells), joinpath(result, "slope-cells.csv"), "w")
        open(io -> write_slope_figure(io, cells, linear.weights ./ linear.scale, length(shared)),
             joinpath(result, "figure.svg"), "w")
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 4 ||
        error("usage: pilot_shared_response_slopes.jl TRAINING_EXPORT_ARCHIVE LINEAR_FIT SHARED_NEURAL_FIT NEW_OUTPUT_DIR")
    run_shared_response_slopes(ARGS...)
end
