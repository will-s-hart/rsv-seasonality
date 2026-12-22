#!/usr/bin/env julia
using Dates, Printf, SHA, TOML

include("pilot_mixed_weather_svg.jl")

const CONTRAST_FIGURE_INPUTS = Dict(
    "cells.csv" => "2e05a173fea19cf0260ec3871de1435cb5d0efb5f7422d9db176a401d926f91b",
    "run.toml" => "8b3f483d06ee43be1268a4087797e4ca2b04d7f0740170cbdb02706f603e0829",
)
const CONTRAST_FIGURE_HEADER = "temperature_lower_c,specific_humidity_lower_g_kg,japan_days,us_days,fixed_mixed_log_ratio,country_mixed_neural_log_ratio"

function country_contrast_figure_rows(io)
    readline(io) == CONTRAST_FIGURE_HEADER || error("Unexpected paired-contrast CSV header")
    return map(collect(eachline(io))) do line
        t, q, jp, us, fixed, neural = split(line, ',')
        (; t=parse(Int, t), q=parse(Int, q), jp=parse(Int, jp), us=parse(Int, us),
           fixed=parse(Float64, fixed), neural=parse(Float64, neural))
    end
end

country_contrast_limit(rows) =
    max(0.01, round(maximum(row -> max(abs(row.fixed), abs(row.neural)), rows), RoundUp; sigdigits=2))

function write_country_contrast_svg(io, rows, reference, minimum_days, limit)
    t0, t_last = extrema(row -> row.t, rows)
    q0, q_last = extrema(row -> row.q, rows)
    t1, q1 = t_last + 2, q_last + 1
    width, height = 410, 245
    x(t) = width * (t - t0) / (t1 - t0)
    y(q) = height * (q1 - q) / (q1 - q0)
    cell_width, cell_height = x(t0 + 2), y(q1 - 1)
    fmt(v) = replace(string(v), "-" => "−")
    colour(v) = weather_contrast_colour(v, limit)
    label(x, y, text; size=15, anchor="start", weight=400) = println(io,
        """<text x="$x" y="$y" font-size="$size" text-anchor="$anchor" font-weight="$weight">$text</text>""")

    println(io, """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 992 448" width="992" height="448"
        font-family="DejaVu Sans, sans-serif" fill="#172d42">
        <title>Fitted Japan–US weather contrasts on shared training weather</title>
        <desc>Two maps compare anchored log weather multipliers on the same 2013–2016 weather cells.
        Each marked sign shows the direction of that panel's contrast where the two fits disagree.</desc>
        <defs>
          <linearGradient id="contrast">
            <stop offset="0%" stop-color="$(colour(-limit))"/>
            <stop offset="50%" stop-color="$(colour(0))"/>
            <stop offset="100%" stop-color="$(colour(limit))"/>
          </linearGradient>
          <g id="reference"><circle r="4.2" fill="#172d42" stroke="white" stroke-width="1.4"/></g>
          <path id="positive" d="M -3.5 0 h 7 M 0 -3.5 v 7"/>
          <path id="negative" d="M -3.5 0 h 7"/>
        </defs>
        <style>
          .sparse { stroke: #39434d; stroke-width: 1; stroke-dasharray: 2.4 1.6; fill: none; }
          .sign { fill: none; stroke-linecap: round; }
        </style>
        <rect width="992" height="448" fill="white"/>""")

    for (left, field, heading) in ((82, :neural, "A   Country-mixed neural"),
                                   (550, :fixed, "B   Fixed-feature mixed"))
        println(io, """<g transform="translate($left 44)">""")
        label(0, -15, heading; size=18, weight=700)
        for row in rows
            left_edge, top_edge = x(row.t), y(row.q + 1)
            value = getproperty(row, field)
            println(io, """<rect x="$left_edge" y="$top_edge" width="$cell_width" height="$cell_height"
                fill="$(colour(value))" stroke="white" stroke-width="0.55"><title>[$(row.t), $(row.t+2)) °C · [$(row.q), $(row.q+1)) g/kg · Japan $(row.jp) / US $(row.us) location-days · $(fmt(round(value; sigdigits=4))) log units</title></rect>""")
            if min(row.jp, row.us) < minimum_days
                println(io, """<rect class="sparse" x="$(left_edge + 1)" y="$(top_edge + 1)"
                    width="$(cell_width - 2)" height="$(cell_height - 2)" pointer-events="none"/>""")
            end
            if row.fixed < 0 < row.neural || row.neural < 0 < row.fixed
                marker = value > 0 ? "positive" : "negative"
                cx, cy = left_edge + cell_width / 2, top_edge + cell_height / 2
                println(io, """<g class="sign" transform="translate($cx $cy)" pointer-events="none">
                    <use href="#$marker" stroke="white" stroke-width="3.5"/>
                    <use href="#$marker" stroke="#172d42" stroke-width="1.5"/>
                    </g>""")
            end
        end
        println(io, """<rect width="$width" height="$height" stroke="#82919d" fill="none"/>
            <use href="#reference" x="$(x(reference[1]))" y="$(y(reference[2]))" pointer-events="none"/>""")
        for t in (10 * cld(t0, 10)):10:t1
            println(io, """<path d="M $(x(t)) $height v 4" stroke="#82919d"/>""")
            label(x(t), height + 20, fmt(t); size=14, anchor="middle")
        end
        for q in (4 * cld(q0, 4)):4:q1
            println(io, """<path d="M 0 $(y(q)) h -4" stroke="#82919d"/>""")
            label(-10, y(q) + 5, q; size=14, anchor="end")
        end
        println(io, "</g>")
    end

    println(io, """<text transform="translate(23 166.5) rotate(-90)" text-anchor="middle" font-size="15">Specific humidity (g/kg)</text>""")
    label(521, 331, "Temperature (°C)"; anchor="middle")
    label(82, 365, "Japan minus US log weather multiplier"; weight=700)
    println(io, """<rect x="460" y="352" width="495" height="13" fill="url(#contrast)"/>""")
    for (pos, value) in zip(range(460, 955; length=3), (-limit, 0, limit))
        label(pos, 386, fmt(value); size=14, anchor="middle")
    end

    println(io, """<rect class="sparse" x="82" y="408" width="16" height="13"/>
        <rect x="364" y="408" width="16" height="13" fill="white" stroke="#82919d"/>
        <use href="#reference" x="536" y="414.5"/>
        <use href="#positive" x="748" y="414.5" stroke="#172d42" stroke-width="1.5"/>
        <use href="#negative" x="762" y="414.5" stroke="#172d42" stroke-width="1.5"/>""")
    label(106, 419, "1–$(minimum_days - 1) location-days in either country"; size=13)
    label(388, 419, "No shared weather"; size=13)
    label(548, 419, "Common weather reference"; size=13)
    label(775, 419, "Opposite fitted signs"; size=13)
    println(io, "</svg>")
end

function write_country_contrast_caption(io, reference, minimum_days)
    temperature = replace(@sprintf("%.2f", reference[1]), "-" => "−")
    humidity = @sprintf("%.2f", reference[2])
    println(io, """
        **Fitted Japan–US weather contrasts on shared training weather.** The
        country-mixed neural fit (A) and fixed-feature mixed fit (B) show the
        Japan-minus-US difference in fitted log weather multipliers, with both
        countries in each fit anchored to the same observed reference (dot,
        $temperature °C and $humidity g/kg). Colours use one zero-centred scale.
        Each 2 °C × 1 g/kg cell averages contrasts at the same observed weather pairs
        from the four pilot locations in 2013–2016, giving each country half the
        weight. Dashed outlines mark shared cells with fewer than $minimum_days
        location-days in at least one country. Blank cells lack shared weather.
        Plus and minus marks give each model's fitted sign where the signs differ.
        These are point estimates conditional on the training fits. Uncertainty
        and predictive relevance remain open.
        """)
end

function run_country_contrast_figure(source, output)
    ispath(output) && error("Choose a new output directory")
    started = now(UTC)
    inputs = Dict(filename => read(joinpath(source, filename)) for filename in keys(CONTRAST_FIGURE_INPUTS))
    for (filename, pin) in CONTRAST_FIGURE_INPUTS
        bytes2hex(sha256(inputs[filename])) == pin || error("Unexpected #556 digest for $filename")
    end
    upstream = TOML.parse(String(inputs["run.toml"]))
    rows = country_contrast_figure_rows(IOBuffer(inputs["cells.csv"]))
    reference = (upstream["reference_temperature_c"], upstream["reference_specific_humidity_g_kg"])
    _, minimum_days = upstream["minimum_days_per_country"]
    limit = country_contrast_limit(rows)

    root = dirname(@__DIR__)
    record = Dict(
        "commit" => readchomp(`git -C $root rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git -C $root --no-optional-locks status --porcelain --untracked-files=no`)),
        "julia" => string(VERSION), "started_at_utc" => started,
        "source_pr" => 556, "source_commit" => upstream["commit"],
        "input_sha256" => CONTRAST_FIGURE_INPUTS,
        "colour_limits_log_units" => [-limit, limit],
        "opposite_sign_markers" => "mark both panels when one contrast is strictly positive and the other strictly negative",
    )
    for key in ("synthetic", "locations", "training_bounds", "lag_days", "screen", "japan_law",
                "pcr_law", "variants", "weather_bin_widths_c_g_kg", "minimum_days_per_country",
                "reference_temperature_c", "reference_specific_humidity_g_kg", "weighting", "contrast")
        record[key] = upstream[key]
    end
    manifest = joinpath(dirname(Base.active_project()), "Manifest.toml")
    isfile(manifest) && (record["environment_manifest_sha256"] = bytes2hex(open(sha256, manifest)))

    destination = abspath(output)
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "figure"))
        open(joinpath(result, "figure.svg"), "w") do io
            write_country_contrast_svg(io, rows, reference, minimum_days, limit)
        end
        open(joinpath(result, "caption.md"), "w") do io
            write_country_contrast_caption(io, reference, minimum_days)
        end
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
    return destination
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 2 || error("usage: pilot_country_contrast_figure.jl AGREEMENT_DIR NEW_OUTPUT_DIR")
    println(run_country_contrast_figure(ARGS...))
end
