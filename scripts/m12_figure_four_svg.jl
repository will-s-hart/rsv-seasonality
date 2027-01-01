# Drawing routines for FigureFour. Coordinates are in the SVG view box.
const INK = "#26343D"
const TEAL = "#165969"
const RUST = "#8D5034"
const GRID = "#D8E1E5"
const MUTED = "#485F6B"

function label(io, x, y, text; anchor="middle", size=17, bold=false, colour=INK)
    weight = bold ? 700 : 400
    println(io, """<text x="$x" y="$y" font-size="$size" fill="$colour" text-anchor="$anchor" font-weight="$weight">$text</text>""")
end

function line(io, x1, y1, x2, y2; colour=GRID, width=1, dash="none")
    println(io, """<path d="M$x1 $y1 L$x2 $y2" stroke="$colour" stroke-width="$width" stroke-dasharray="$dash"/>""")
end

tick(value) = replace(@sprintf("%.3g", value), "-" => "−")

function draw_curve(io, xs, ys, colour, dash)
    # A blank marks a gap in the weather path. Do not join across it.
    path = IOBuffer()
    for i in eachindex(xs, ys)
        ismissing(ys[i]) && continue
        start = i == firstindex(ys) || ismissing(ys[i-1])
        if start && (i == lastindex(ys) || ismissing(ys[i+1]))
            println(io, """<circle cx="$(xs[i])" cy="$(ys[i])" r="1.6" fill="$colour"/>""")
        else
            print(path, start ? "M" : "L", xs[i], " ", ys[i], " ")
        end
    end
    data = String(take!(path))
    isempty(data) || println(io, """<path d="$data" fill="none" stroke="$colour" stroke-width="3.2" stroke-dasharray="$dash"/>""")
end

function example_panels(io, weather)
    label(io, 16, 32, "A   Recovery of a warm, humid peak"; anchor="start", size=24, bold=true)
    for (x, name, colour, dash) in ((520, "True effect", INK, "8 5"), (700, "Fitted effect", TEAL, "none"))
        line(io, x, 25, x + 45, 25; colour, width=3.2, dash)
        label(io, x + 56, 31, name; anchor="start", size=19)
    end
    println(io, """<text transform="translate(20 155) rotate(-90)" text-anchor="middle">Multiplier</text>""")
    a, b = extrema(weather.x)
    radius = maximum(abs(z - 1) for curve in weather.curves for z in skipmissing(curve); init=0.05)
    extent = round(radius, RoundUp; sigdigits=1)
    y(z) = 154 - 70 * (z - 1) / extent
    # Leave space between the endpoint labels of neighbouring axes at print size.
    panel_width = 168
    for (j, name) in enumerate(MODEL_NAMES)
        centre = 171 + (j-1) * 219
        left = centre - panel_width / 2
        x(z) = left + panel_width * (z - a) / (b - a)
        label(io, centre, 65, name; bold=true, size=19)
        for z in (1 - extent, 1, 1 + extent)
            line(io, left, y(z), left + panel_width, y(z); colour=z == 1 ? "#869CA5" : GRID)
            j == 1 && label(io, left - 8, y(z) + 6, tick(z); anchor="end")
        end
        for z in range(a, b; length=3)
            label(io, x(z), 246, tick(z))
        end
        estimate = weather.curves[j+1]
        draw_curve(io, x.(weather.x), y.(estimate), TEAL, "none")
        draw_curve(io, x.(weather.x), y.(weather.curves[1]), INK, "8 5")
        all(ismissing, estimate) && label(io, centre, 110, "No estimate"; colour=RUST)
    end
    label(io, 610, 274, "Temperature and specific humidity together (standard deviations from their means)"; size=18)
end

function error_panel(io, rows, measure, left, title, units, row_y)
    label(io, left, 319, title; anchor="start", size=22, bold=true)
    label(io, left, 346, units; anchor="start", size=17)
    centre = left + 115
    limits = [max(abs(r[measure].low), abs(r[measure].high)) for r in rows if r[measure].n > 1]
    append!(limits, [abs(r[measure].mid) for r in rows if r[measure].n == 1])
    span = round(maximum(limits; init=0.001), RoundUp; sigdigits=1)
    x(d) = centre + 91 * d / span
    for d in (-span, 0, span)
        line(io, x(d), 430, x(d), last(row_y) + 14; colour=d == 0 ? "#8599A4" : GRID)
        label(io, x(d), 418, tick(d); colour=MUTED)
    end
    label(io, centre, 391, "Network − formula"; bold=true, colour=TEAL)
    label(io, left + 282, 391, "Medians"; bold=true)
    label(io, left + 256, 418, "N"; colour=MUTED)
    label(io, left + 309, 418, "F"; colour=MUTED)
    label(io, left + 354, 418, "Pairs"; colour=MUTED)
    for (r, y) in zip(rows, row_y)
        stats = r[measure]
        label(io, left + 354, y + 6, stats.n)
        if stats.n == 0
            label(io, centre, y + 6, "Unavailable"; colour=RUST)
            label(io, left + 282, y + 6, "—")
            continue
        end
        stats.n > 1 && line(io, x(stats.low), y, x(stats.high), y; colour=TEAL, width=2.4)
        println(io, """<circle cx="$(x(stats.mid))" cy="$y" r="5.7" fill="$TEAL" stroke="white" stroke-width="1.1"/>""")
        label(io, left + 256, y + 6, @sprintf("%.3f", stats.network))
        label(io, left + 309, y + 6, @sprintf("%.3f", stats.formula))
    end
end

function write_svg(io, rows, weather, mock)
    println(io, """<svg xmlns="http://www.w3.org/2000/svg" width="180mm" height="209mm"
        viewBox="0 0 1160 1348" font-family="Liberation Sans, sans-serif" font-size="17" fill="$INK">
        <title>$(mock ? "Mock data. " : "")Recovery of climate effects and annual outbreak counts</title>
        <desc>Dashed true and solid fitted multipliers, followed by paired error differences by generating scenario.
        Negative differences favour the network. The table includes missing or failed fits.</desc>
        <rect width="1160" height="1348" fill="white"/>""")
    mock && label(io, 1141, 32, "MOCK DATA"; anchor="end", size=23, bold=true, colour=RUST)
    example_panels(io, weather)
    line(io, 16, 291, 1144, 291; colour=MUTED)
    label(io, 16, 319, "Paired errors"; anchor="start", size=22, bold=true)
    label(io, 16, 346, "Negative values favour the network."; anchor="start")
    label(io, 16, 391, "True scenario"; anchor="start", bold=true)
    label(io, 16, 418, "Planned datasets"; anchor="start", colour=MUTED)
    label(io, 184, 418, "Formula"; anchor="start", bold=true)
    label(io, 1108, 391, "Failed"; bold=true, colour=RUST)
    label(io, 1091, 418, "N"; colour=MUTED)
    label(io, 1125, 418, "F"; colour=MUTED)
    row_y = [448 + 106 * div(i, 4) + 24 * mod(i, 4) for i in 0:length(rows)-1]
    for (i, (row, y)) in enumerate(zip(rows, row_y))
        if mod1(i, 4) == 1
            line(io, 16, y - 18, 1144, y - 18)
            names = SHAPES[row.scenario]
            top = y + 41 - 11 * length(names)
            for (j, part) in enumerate(names)
                label(io, 16, top + 22*(j-1), part; anchor="start", bold=true)
            end
            label(io, 16, top + 22length(names), "$(row.planned) datasets"; anchor="start", colour=MUTED)
        end
        label(io, 184, y + 6, MODEL_NAMES[findfirst(==(row.model), MODELS)]; anchor="start")
        for (x, failures) in ((1091, row.network_failed), (1125, row.formula_failed))
            label(io, x, y + 6, failures; colour=iszero(failures) ? MUTED : RUST, bold=failures > 0)
        end
    end
    error_panel(io, rows, :effect, 305, "B   Daily climate effect",
                "Root mean square error in centred log effect", row_y)
    error_panel(io, rows, :outbreaks, 704, "C   Outbreaks per year",
                "Mean absolute error per location and year", row_y)
    line(io, 16, 1282, 1144, 1282; colour=MUTED)
    label(io, 16, 1307, "Dots show median paired differences. Lines span the middle 95% of differences across datasets. Zero means equal errors."; anchor="start")
    label(io, 16, 1333, "N = network. F = formula. T×H = temperature × humidity. Failed includes missing fits. Pairs count datasets with both errors."; anchor="start")
    println(io, "</svg>")
end
