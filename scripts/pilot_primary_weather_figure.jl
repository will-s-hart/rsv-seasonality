#!/usr/bin/env julia
using Printf
using TOML

module TrainingWeather
include("pilot_weather_directions.jl")
end

using .TrainingWeather: LOCATIONS, REFERENCE, REGIONAL_SHA
using Dates, SHA, Statistics

const SUPPORT_HEADER = "temperature_lower_c,temperature_upper_c,specific_humidity_lower_g_kg,specific_humidity_upper_g_kg,jp_01_days,jp_47_days,hhs1_days,hhs5_days,japan_location_days,us_location_days,occupied_in_both_countries"
const RESPONSE_HEADER = "variant,location_id,model_date,weather_date,temperature_c,specific_humidity_g_kg,log_reproduction_weather_contribution"

function figure_input(directory, filename, header)
    record_bytes = read(joinpath(directory, "run.toml"))
    csv_bytes = read(joinpath(directory, filename))
    stream = IOBuffer(csv_bytes)
    readline(stream) == header || error("Unexpected $filename header")
    return (; lines=eachline(stream), record=TOML.parse(String(copy(record_bytes))),
            pins=Dict("run_sha256" => bytes2hex(sha256(record_bytes)),
                      "csv_sha256" => bytes2hex(sha256(csv_bytes))))
end

function figure_support(lines)
    cells = Dict{Tuple{Int,Int},NTuple{4,Int}}()
    for line in lines
        fields = split(line, ','; limit=11)
        t, t_end, q, q_end, location_days..., japan, us = parse.(Int, fields[1:10])
        counts = Tuple(location_days)
        t_end == t + 2 && iseven(t) && q_end == q + 1 &&
            all(>=(0), counts) && japan == counts[1] + counts[2] &&
            us == counts[3] + counts[4] && parse(Bool, fields[11]) == (japan > 0 && us > 0) ||
            error("Invalid training-weather support cell ($t, $q)")
        key = (t, q)
        haskey(cells, key) && error("Duplicate training-weather support cell $key")
        cells[key] = counts
    end
    return filter!(entry -> any(>(0), last(entry)), cells)
end

function figure_responses(lines, variant)
    responses = Dict{Tuple{String,Date},NTuple{3,Float64}}()
    for line in lines
        name, location, date, weather_date, t, q, value = split(line, ','; limit=7)
        day = Date(date)
        name == variant && location in LOCATIONS && day in REFERENCE && day == Date(weather_date) ||
            error("Expected four-location, zero-lag 2013–2016 responses for $variant")
        key = (location, day)
        haskey(responses, key) && error("Duplicate response for $location on $day")
        values = (parse(Float64, t), parse(Float64, q), parse(Float64, value))
        all(isfinite, values) || error("Non-finite weather response for $location on $day")
        responses[key] = values
    end
    length(responses) == length(LOCATIONS) * length(REFERENCE) ||
        error("Incomplete training-weather responses for $variant")
    return responses
end

function figure_cells(support, linear, neural)
    members = Dict{Tuple{Int,Int},Vector{Tuple{Int,Float64,Float64}}}()
    for (index, location) in enumerate(LOCATIONS), day in REFERENCE
        t, q, a = linear[(location, day)]
        nt, nq, b = neural[(location, day)]
        (t, q) == (nt, nq) || error("Fit weather differs for $location on $day")
        # The support exporter uses zero-origin, lower-inclusive cells.
        cell = (2 * floor(Int, t / 2), floor(Int, q))
        push!(get!(Vector{Tuple{Int,Float64,Float64}}, members, cell), (index, a, b))
    end
    keys(support) == keys(members) || error("Support and response weather occupy different cells")
    return map(sort!(collect(keys(support)))) do key
        days = members[key]
        counts = support[key]
        ntuple(i -> count(day -> day[1] == i, days), length(LOCATIONS)) == counts ||
            error("Support and response location counts differ for cell $key")
        (; key, japan=counts[1] + counts[2], us=counts[3] + counts[4],
           linear=mean(day -> day[2], days), neural=mean(day -> day[3], days))
    end
end

function primary_response_colour(value, limit)
    fraction = abs(value) / limit
    endpoint = value < 0 ? (31, 87, 143) : (159, 56, 20)
    rgb = round.(Int, (1 - fraction) .* (230, 227, 218) .+ fraction .* endpoint)
    return "rgb($(join(rgb, ',')))"
end

function write_primary_weather_figure(io, rows, limit)
    t0, t_last = extrema(row -> row.key[1], rows)
    q0, q_last = extrema(row -> row.key[2], rows)
    t1, q1 = t_last + 2, q_last + 1
    width, height = 424, 188
    x(t) = width * (t - t0) / (t1 - t0)
    y(q) = height * (q1 - q) / (q1 - q0)
    label(x, y, text; size=15, anchor="start", weight=400) = println(io,
        """<text x="$x" y="$y" font-size="$size" text-anchor="$anchor" font-weight="$weight">$text</text>""")
    support_breaks = [1, 5, 20, 50, 100]
    support_colours = ("#d3ebe5", "#a1d7ca", "#62b4a8", "#27877f", "#125751")
    response_colour(v) = primary_response_colour(v, limit)
    fmt(v) = replace(@sprintf("%.2f", v), "-" => "−")

    println(io, """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1020 735" width="1020" height="735"
        font-family="DejaVu Sans, sans-serif" fill="#182a3b">
        <title>Observed weather and fitted RSV climate responses, 2013–2016</title>
        <desc>Two country panels show where training weather was observed. Two model panels
        show mean fitted weather contributions to log daily reproduction in occupied cells.</desc>
        <defs><linearGradient id="response">
          <stop offset="0%" stop-color="$(response_colour(-limit))"/>
          <stop offset="50%" stop-color="$(response_colour(0))"/>
          <stop offset="100%" stop-color="$(response_colour(limit))"/>
        </linearGradient></defs>
        <rect width="1020" height="735" fill="white"/>""")
    label(42, 41, "Observed weather and fitted RSV climate responses", size=27, weight=700)
    label(42, 68, "Four pilot locations · 2013–2016 training period", size=16)

    for (i, (field, title)) in enumerate(((:japan, "A   Japan"), (:us, "B   United States"),
                                          (:linear, "C   Shared linear"), (:neural, "D   Shared neural")))
        left = isodd(i) ? 92 : 557
        top = i <= 2 ? 121 : 421
        is_support = i <= 2
        println(io, """<g transform="translate($left $top)">""")
        label(0, -13, title, size=19, weight=700)
        xticks = (8 * cld(t0, 8)):8:t1
        yticks = (5 * cld(q0, 5)):5:q1
        for t in xticks
            println(io, """<path d="M $(x(t)) 0 v $height" stroke="#e5e9ec"/>""")
            label(x(t), height + 18, replace(string(t), "-" => "−"), size=13, anchor="middle")
        end
        for q in yticks
            println(io, """<path d="M 0 $(y(q)) h $width" stroke="#e5e9ec"/>""")
            label(-10, y(q) + 4, q, size=13, anchor="end")
        end
        for row in rows
            t, q = row.key
            value = getproperty(row, field)
            if is_support
                value == 0 && continue
                colour = support_colours[searchsortedlast(support_breaks, value)]
                detail = "$value location-days"
            else
                colour = response_colour(value)
                detail = "Mean log contribution $(fmt(value))"
            end
            println(io, """<rect class="cell" x="$(x(t))" y="$(y(q+1))" width="$(x(t0+2))"
                height="$(y(q1-1))" fill="$colour" stroke="white" stroke-width="0.55"><title>[$t, $(t+2)) °C,
                [$q, $(q+1)) g/kg · Japan $(row.japan), US $(row.us) · $detail</title></rect>""")
        end
        println(io, """<rect width="$width" height="$height" fill="none" stroke="#84929e"/></g>""")
    end
    for centre in (215, 515)
        println(io, """<text transform="translate(38 $centre) rotate(-90)" text-anchor="middle" font-size="15">Specific humidity (g/kg)</text>""")
    end
    label(536, 649, "Temperature (°C)", anchor="middle")

    label(92, 350, "Location-days per cell", weight=700)
    for (i, text) in enumerate(("1–4", "5–19", "20–49", "50–99", "100+"))
        left = 297 + (i - 1) * 94
        println(io, """<rect x="$left" y="337" width="20" height="15" fill="$(support_colours[i])"/>""")
        label(left + 27, 350, text, size=14)
    end
    println(io, """<rect x="785" y="337" width="20" height="15" fill="white" stroke="#84929e"/>""")
    label(812, 350, "No observed days", size=14)

    label(92, 692, "Mean weather term in log reproduction potential", weight=700)
    println(io, """<rect x="533" y="679" width="428" height="14" fill="url(#response)"/>""")
    for (pos, value) in zip(range(533, 961; length=5), range(-limit, limit; length=5))
        label(pos, 714, fmt(value), size=14, anchor="middle")
    end
    println(io, "</svg>")
end

function primary_weather_figure(support_dir, linear_dir, neural_dir, output)
    ispath(output) && error("Choose a new output directory")
    started = now(UTC)
    support = figure_input(support_dir, "training_weather_support.csv", SUPPORT_HEADER)
    linear = figure_input(linear_dir, "weather-response.csv", RESPONSE_HEADER)
    neural = figure_input(neural_dir, "weather-response.csv", RESPONSE_HEADER)
    s = support.record
    s["synthetic"] === false && s["regional_sha256"] == REGIONAL_SHA &&
        Set(s["locations"]) == Set(LOCATIONS) && s["lag_days"] == 0 &&
        (s["reference_start"], s["reference_end"]) == (first(REFERENCE), last(REFERENCE)) &&
        (s["temperature_bin_c"], s["specific_humidity_bin_g_kg"]) == (2, 1) &&
        s["bin_origin"] == [0, 0] && s["bin_interval"] == "lower inclusive, upper exclusive" ||
        error("Expected the default four-location training-weather support export")
    for (source, variant) in ((linear, "linear"), (neural, "shared_neural"))
        fit = source.record["source_fit"]
        source.record["synthetic"] === false && source.record["weather_sha256"] == REGIONAL_SHA &&
            fit["variant"] == variant && fit["lag_days"] == 0 &&
            Set(fit["locations"]) == Set(LOCATIONS) &&
            fit["training_bounds"] == string.([first(REFERENCE), last(REFERENCE)]) ||
            error("Expected the saved four-location, zero-lag training fit for $variant")
    end
    neural.record["source_fit"]["hidden_units"] == 4 &&
        neural.record["source_fit"]["l2_penalty"] == 0.1 ||
        error("Expected the four-unit shared-neural fit with L2 penalty 0.1")

    rows = figure_cells(figure_support(support.lines), figure_responses(linear.lines, "linear"),
                        figure_responses(neural.lines, "shared_neural"))
    limit = max(0.01, round(maximum(row -> max(abs(row.linear), abs(row.neural)), rows),
                            RoundUp; sigdigits=2))
    root = dirname(@__DIR__)
    record = Dict(
        "commit" => readchomp(`git -C $root rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git -C $root --no-optional-locks status --porcelain --untracked-files=no`)),
        "julia" => string(VERSION), "synthetic" => false, "started_at_utc" => started,
        "cell_summary" => "arithmetic mean of the fit-centred log contributions over all observed location-days in the cell",
        "response_scale_limits" => [-limit, limit],
        "occupied_cells" => length(rows), "shared_cells" => count(row -> row.japan > 0 && row.us > 0, rows),
        "inputs" => Dict(name => merge(source.pins, Dict("producer" => source.record))
                         for (name, source) in (("support", support), ("linear", linear), ("shared_neural", neural))),
    )
    manifest = joinpath(dirname(Base.active_project()), "Manifest.toml")
    isfile(manifest) && (record["environment_manifest_sha256"] = bytes2hex(open(sha256, manifest)))
    destination = abspath(output)
    mktempdir(mkpath(dirname(destination))) do scratch
        figure = mkdir(joinpath(scratch, "figure"))
        open(io -> write_primary_weather_figure(io, rows, limit), joinpath(figure, "figure.svg"), "w")
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(figure, "run.toml"), "w")
        mv(figure, destination)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 4 || error("usage: pilot_primary_weather_figure.jl SUPPORT_DIR LINEAR_RESPONSE_DIR SHARED_NEURAL_RESPONSE_DIR NEW_OUTPUT_DIR")
    primary_weather_figure(ARGS...)
end
