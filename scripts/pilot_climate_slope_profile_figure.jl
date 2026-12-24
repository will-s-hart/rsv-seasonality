#!/usr/bin/env julia
using Printf, TOML

function read_slope_profile_grid(path)
    rows = readlines(path)
    startswith(first(rows), "i,j,temperature,specific_humidity,drop,") ||
        throw(ArgumentError("expected the C5 profile grid CSV"))
    return Dict(map(rows[2:end]) do row
        i, j, temperature, humidity, drop = split(row, ',')[1:5]
        (parse(Int, i), parse(Int, j)) =>
            (raw=parse.(Float64, [temperature, humidity]), drop=parse(Float64, drop))
    end)
end

function slope_contour_segments(grid, level)
    segment_type = Tuple{Vector{Float64},Vector{Float64}}
    segments = segment_type[]
    # Split each quadrilateral at its centre and interpolate the drops within
    # each triangle. The shared centre resolves four-edge crossings.
    for (i, j) in sort(collect(keys(grid)))
        corners = ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))
        all(key -> haskey(grid, key), corners) || continue
        cell = map(key -> grid[key], corners)
        centre = (raw=sum(point -> point.raw, cell) / 4, drop=sum(point -> point.drop, cell) / 4)
        for k in eachindex(cell)
            triangle = (cell[k], cell[mod1(k + 1, 4)], centre)
            crossings = Vector{Float64}[]
            for t in eachindex(triangle)
                a, b = triangle[t], triangle[mod1(t + 1, 3)]
                if (a.drop < level) != (b.drop < level)
                    weight = (level - a.drop) / (b.drop - a.drop)
                    push!(crossings, a.raw + weight .* (b.raw - a.raw))
                end
            end
            length(crossings) == 2 && push!(segments, Tuple(crossings))
        end
    end
    return segments
end

function slope_tick_range(values)
    lo, hi = extrema(values)
    span = hi - lo
    step = 10.0^floor(log10(span / 4))
    step = first(m * step for m in (1, 2, 5, 10) if m * step >= span / 4)
    return floor(Int, (lo - 0.04span) / step) * step:step:ceil(Int, (hi + 0.04span) / step) * step
end

function write_slope_profile_svg(io, panels)
    vertices = [[0., 0.]]
    for panel in panels
        append!(vertices, [panel.centre, panel.other])
        for segments in panel.contours, segment in segments
            append!(vertices, segment)
        end
    end
    x_ticks, y_ticks = [slope_tick_range(getindex.(vertices, k)) for k in 1:2]
    ink, muted, rule = "#182f45", "#425b6c", "#d5dfe4"
    colours = ("#126782", "#b74b1e")
    println(io, """<svg xmlns="http://www.w3.org/2000/svg" width="990" height="530"
        viewBox="0 0 990 530" role="img" aria-labelledby="title description" font-family="Arial, sans-serif">
        <title id="title">Joint profile likelihood of the temperature and specific humidity slopes</title>
        <desc id="description">Contours for drops of 1.15 and 3.00 log units, using complete 2013–2016 training weeks with all local parameters and both dispersions refitted.</desc>
        <rect width="990" height="530" fill="white"/>""")
    label(x, y, value; size=15, colour=ink, anchor="start", bold=false) =
        println(io, """<text x="$x" y="$y" font-size="$size" fill="$colour" text-anchor="$anchor"
            font-weight="$(bold ? 700 : 400)">$value</text>""")
    line(x1, y1, x2, y2; colour=rule, width=1, dash="none") =
        println(io, """<line x1="$x1" y1="$y1" x2="$x2" y2="$y2" stroke="$colour"
            stroke-width="$width" stroke-dasharray="$dash"/>""")
    dot(x, y) = println(io, """<circle cx="$x" cy="$y" r="5" fill="$ink"/>""")
    diamond(x, y) =
        println(io, """<path d="M $(x-6) $y L $x $(y-6) L $(x+6) $y L $x $(y+6) Z"
            fill="white" stroke="$ink" stroke-width="1.6"/>""")
    cross(x, y) = begin
        line(x - 5, y - 5, x + 5, y + 5; colour=ink, width=1.5)
        line(x - 5, y + 5, x + 5, y - 5; colour=ink, width=1.5)
    end
    tick(value) = replace(@sprintf("%.3f", value == 0 ? 0 : value), "-" => "−")

    label(24, 34, "Joint profile likelihood of climate slopes"; size=24, bold=true)
    label(24, 58, "Complete 2013–2016 training weeks · Empirical post hoc sensitivity"; colour=muted)
    label(24, 91, "Log-likelihood drop"; size=14, bold=true)
    for (x, value, colour) in zip((158, 242), ("1.15", "3.00"), colours)
        line(x, 86, x + 24, 86; colour, width=2.5)
        label(x + 31, 91, value; size=14)
    end
    dot(375, 86)
    label(387, 91, "Panel estimate"; size=14)
    diamond(520, 86)
    label(532, 91, "Other panel’s estimate"; size=14)
    cross(722, 86)
    label(734, 91, "Zero weather slopes"; size=14)
    label(905, 91, "Zero humidity"; size=14, anchor="middle")
    line(845, 103, 968, 103; colour=muted, dash="5 4")

    for (left, panel) in zip((112, 574), panels)
        right, top, bottom = left + 380, 145, 418
        x(v) = left + (right - left) * (v - first(x_ticks)) / (last(x_ticks) - first(x_ticks))
        y(v) = bottom - (bottom - top) * (v - first(y_ticks)) / (last(y_ticks) - first(y_ticks))
        label(left, 127, panel.label; size=18, bold=true)
        for v in x_ticks
            line(x(v), top, x(v), bottom)
            label(x(v), bottom + 21, tick(v); anchor="middle")
        end
        for v in y_ticks
            line(left, y(v), right, y(v))
            label(left - 8, y(v) + 5, tick(v); anchor="end")
        end
        line(left, y(0), right, y(0); colour=muted, dash="5 4")
        for (segments, colour) in zip(panel.contours, colours), (a, b) in segments
            line(x(a[1]), y(a[2]), x(b[1]), y(b[2]); colour, width=2.2)
        end
        dot(x(panel.centre[1]), y(panel.centre[2]))
        diamond(x(panel.other[1]), y(panel.other[2]))
        cross(x(0), y(0))
        label((left + right) / 2, 465, "Temperature slope (per °C)"; anchor="middle")
    end
    println(io, """<text transform="translate(29,282) rotate(-90)" font-size="15"
        fill="$ink" text-anchor="middle">Specific humidity slope (per g/kg)</text>""")
    label(24, 503, "Dependence between weeks makes these regions too narrow."; colour=muted)
    println(io, "</svg>")
end

function render_slope_profile_figure(directory, output)
    panels = map((("temporal", "Full panel"), ("hold-okinawa", "Without Okinawa"))) do (fold, label)
        profile = TOML.parsefile(joinpath(directory, fold, "profile.toml"))
        grid = read_slope_profile_grid(joinpath(directory, fold, "grid.csv"))
        return (; label, centre=profile["centre"], other=profile["marks"]["other_estimate"]["slopes"],
                contours=map(level -> slope_contour_segments(grid, level), (1.15, 3.0)))
    end
    open(io -> write_slope_profile_svg(io, panels), output, "w")
    return nothing
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 2 || error("usage: pilot_climate_slope_profile_figure.jl PROFILE_DIRECTORY OUTPUT.svg")
    render_slope_profile_figure(ARGS...)
end
