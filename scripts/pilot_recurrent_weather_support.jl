#!/usr/bin/env julia
using Dates, SHA, TOML

module RecurrentWeather
include("pilot_weather_directions.jl")
end
using .RecurrentWeather: LOCATIONS, REFERENCE, csv, is_japan

function read_recurrent_weather(io, dates=REFERENCE)
    readline(io) == "variant,location_id,model_date,weather_date,temperature_c,specific_humidity_g_kg,log_reproduction_weather_contribution" ||
        error("Expected the saved training weather-response CSV")
    weather = Dict{Tuple{String,Date},Tuple{Int,Int}}()
    for line in eachline(io)
        _, id, model_date, weather_date, temperature, humidity, _ = split(line, ','; limit=7)
        day = Date(weather_date)
        id in LOCATIONS && day in dates && day == Date(model_date) ||
            error("Expected zero-lag training weather for $id on $day")
        key = (String(id), day)
        haskey(weather, key) && error("Duplicate weather for $id on $day")
        t, q = parse(Float64, temperature), parse(Float64, humidity)
        isfinite(t) && isfinite(q) || error("Non-finite weather for $id on $day")
        # Lower edges of the fixed, zero-origin support cells used by #535.
        weather[key] = (2 * floor(Int, t / 2), floor(Int, q))
    end
    length(weather) == length(LOCATIONS) * length(dates) ||
        error("Expected a complete training weather calendar for every location")
    return weather
end

function recurrent_weather_cells(weather)
    years = Dict{Tuple{Int,Int},Tuple{Set{Int},Set{Int}}}()
    for ((id, day), cell) in weather
        japan, us = get!(() -> (Set{Int}(), Set{Int}()), years, cell)
        push!(is_japan(id) ? japan : us, year(day))
    end
    return map(sort!(collect(keys(years)))) do cell
        japan, us = length.(years[cell])
        (; cell, japan_years=japan, us_years=us, min_country_years=min(japan, us))
    end
end

function recurrent_location_summary(weather, cells, dates)
    recurrence = Dict(row.cell => row.min_country_years for row in cells)
    last_year_count = year(last(dates)) - year(first(dates)) + 1
    return [(; location_id=id, min_country_years_at_least=threshold, training_days=length(dates),
              days=count(day -> recurrence[weather[(id, day)]] >= threshold, dates))
            for id in LOCATIONS for threshold in (1, last_year_count)]
end

function write_recurrent_weather_svg(io, cells)
    t0, t_last = extrema(row -> first(row.cell), cells)
    q0, q_last = extrema(row -> last(row.cell), cells)
    t1, q1 = t_last + 2, q_last + 1
    width, height = 377, 208
    x(t) = width * (t - t0) / (t1 - t0)
    y(q) = height * (q1 - q) / (q1 - q0)
    colours = ("#adadad", "#dbeaf5", "#a4c8e4", "#508ec2", "#174b79")
    label(x, y, text; size=13, anchor="start", weight=400) = println(io,
        """<text x="$x" y="$y" font-size="$size" text-anchor="$anchor" font-weight="$weight">$text</text>""")

    println(io, """<svg xmlns="http://www.w3.org/2000/svg" width="661" height="334" viewBox="0 0 661 334"
        font-family="DejaVu Sans, sans-serif" fill="#182a3b" role="img" aria-labelledby="title description">
        <title id="title">Recurrence of training weather across years, 2013–2016</title>
        <desc id="description">Each occupied temperature and specific-humidity cell is coloured by the smaller
        of the numbers of calendar years it was occupied in Japan and the United States.</desc>
        <rect width="661" height="334" fill="white"/>""")
    label(65, 29, "Recurrence of training weather across years"; size=21, weight=700)
    label(65, 50, "Four pilot locations · 2013–2016")
    println(io, """<g transform="translate(65 69)">""")
    for t in (8 * cld(t0, 8)):8:t1
        println(io, """<path d="M $(x(t)) 0 v $height" stroke="#e5e9ec"/>""")
        label(x(t), height + 18, replace(string(t), "-" => "−"); anchor="middle")
    end
    for q in (5 * cld(q0, 5)):5:q1
        println(io, """<path d="M 0 $(y(q)) h $width" stroke="#e5e9ec"/>""")
        label(-8, y(q) + 5, q; anchor="end")
    end
    for row in cells
        t, q = row.cell
        colour = colours[row.min_country_years + 1]
        println(io, """<rect x="$(x(t))" y="$(y(q+1))" width="$(x(t0+2))" height="$(y(q1-1))"
            fill="$colour" stroke="white" stroke-width="0.6"><title>[$t, $(t+2)) °C, [$q, $(q+1)) g/kg
            · Japan $(row.japan_years) years · US $(row.us_years) years</title></rect>""")
    end
    println(io, """<rect width="$width" height="$height" fill="none" stroke="#84929e"/></g>
        <text transform="translate(22 173) rotate(-90)" text-anchor="middle" font-size="14">Specific humidity (g/kg)</text>""")
    label(65 + width / 2, 318, "Temperature (°C)"; size=14, anchor="middle")
    label(466, 89, "Calendar years occupied"; weight=700)
    label(466, 108, "Smaller country count")
    for (i, entry) in enumerate(("0 (one country only)", "1", "2", "3", "4", "No observations"))
        swatch_y = 126 + (i - 1) * 23
        colour = i <= length(colours) ? colours[i] : "white"
        println(io, """<rect x="467" y="$swatch_y" width="17" height="14" fill="$colour" stroke="#84929e" stroke-width="0.6"/>""")
        label(492, swatch_y + 12, entry)
    end
    println(io, "</svg>")
end

function run_recurrent_weather_support(path, output)
    ispath(output) && error("Choose a new output directory")
    started_at = now(UTC)
    bytes = read(path)
    weather = read_recurrent_weather(IOBuffer(bytes))
    cells = recurrent_weather_cells(weather)
    summary = recurrent_location_summary(weather, cells, REFERENCE)
    root = dirname(@__DIR__)
    record = Dict(
        "commit" => readchomp(`git -C $root rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git -C $root --no-optional-locks status --porcelain --untracked-files=no`)),
        "julia" => string(VERSION), "synthetic" => false, "started_at_utc" => started_at,
        "input_sha256" => Dict(basename(path) => bytes2hex(sha256(bytes))),
        "locations" => collect(LOCATIONS), "reference_start" => first(REFERENCE),
        "reference_end" => last(REFERENCE), "lag_days" => 0,
        "bin_widths_c_g_kg" => [2, 1], "bin_interval" => "zero-origin, lower inclusive, upper exclusive",
        "cell_summary" => "minimum of the distinct calendar year counts across Japan and the US",
        "location_share_denominator" => "all training days at the location",
    )
    manifest = joinpath(dirname(Base.active_project()), "Manifest.toml")
    isfile(manifest) && (record["environment_manifest_sha256"] = bytes2hex(open(sha256, manifest)))

    destination = abspath(output)
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "recurrent_weather_support"))
        open(joinpath(result, "cells.csv"), "w") do io
            csv(io, "temperature_lower_c", "specific_humidity_lower_g_kg", "japan_years", "us_years", "min_country_years")
            for row in cells
                csv(io, row.cell..., row.japan_years, row.us_years, row.min_country_years)
            end
        end
        open(joinpath(result, "cell_summary.csv"), "w") do io
            csv(io, "min_country_years", "cells")
            for years in 0:(year(last(REFERENCE)) - year(first(REFERENCE)) + 1)
                csv(io, years, count(row -> row.min_country_years == years, cells))
            end
        end
        open(joinpath(result, "location_summary.csv"), "w") do io
            csv(io, keys(first(summary))..., "day_share")
            for row in summary
                csv(io, values(row)..., row.days / row.training_days)
            end
        end
        open(io -> write_recurrent_weather_svg(io, cells), joinpath(result, "figure.svg"), "w")
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 2 || error("usage: pilot_recurrent_weather_support.jl WEATHER_RESPONSE_CSV NEW_OUTPUT_DIR")
    run_recurrent_weather_support(ARGS...)
end
