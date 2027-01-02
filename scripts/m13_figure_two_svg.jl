# Coordinates in the view box of the 180 mm print figure.
const INK = "#203442"
const GRID = "#d6e0e4"
const BLUE = "#005b89"
const RED = "#ad4518"
const GREEN = "#12694f"
const PALE_BLUE = "#b6d9ec"
const PALE_GREEN = "#c2e3d4"
const GREY = "#8a8e94"
const WIDE = "#64468e"
const STYLE = Dict(:free => (BLUE, "none"), :monotonic => (RED, "9 5"),
                   :varying => (GREEN, "none"), :free8 => (WIDE, "3 4"),
                   :varying8 => (WIDE, "3 4"))

fmt(v) = replace(@sprintf("%.3g", v), "-" => "−")
coord(v) = round(v; digits=2)
escape_text(s) = replace(string(s), "&"=>"&amp;", "<"=>"&lt;", ">"=>"&gt;")
function label(io, x, y, s; size=17, anchor="middle", bold=false, colour=INK)
    weight = bold ? 700 : 400
    println(io, """<text x="$x" y="$y" font-size="$size" font-weight="$weight" text-anchor="$anchor" fill="$colour">$(escape_text(s))</text>""")
end

function line(io, x, y, u, v; colour=GRID, width=1, dash="none")
    println(io, """<path d="M$x $y L$u $v" stroke="$colour" stroke-width="$width" stroke-dasharray="$dash"/>""")
end

function dot(io, x, y, r, colour)
    println(io, """<circle cx="$x" cy="$y" r="$r" fill="$colour"/>""")
end

# Use separate predicates for a curve and its band. Check dates as well as
# blank cells because absent native weeks need not have rows in the export.
function segments(draw, rows, available)
    i = 1
    while i <= length(rows)
        if !available(rows[i])
            i += 1
            continue
        end
        j = i
        while j < length(rows) && rows[j+1].date == rows[j].date + Week(1) && available(rows[j+1])
            j += 1
        end
        draw(view(rows, i:j))
        i = j + 1
    end
end

function band(io, rows, lo, hi, x, y, colour)
    segments(rows, r -> !ismissing(r[lo]) && !ismissing(r[hi])) do part
        start, stop = first(part).date, last(part).date
        println(io, """<g class="band" data-start="$start" data-end="$stop" data-weeks="$(length(part))">""")
        if length(part) == 1
            row = only(part)
            line(io, x(start), y(row[lo]), x(start), y(row[hi]); colour, width=3)
        else
            upper = join(("$(x(r.date)),$(y(r[hi]))" for r in part), ' ')
            lower = join(("$(x(r.date)),$(y(r[lo]))" for r in Iterators.reverse(part)), ' ')
            println(io, """<polygon points="$upper $lower" fill="$colour" stroke="$colour" stroke-width="0.8"/>""")
        end
        println(io, "</g>")
    end
end

function curve(io, rows, key, x, y, colour, dash; width=2.5)
    segments(rows, r -> !ismissing(r[key])) do part
        if length(part) == 1
            r = only(part)
            dot(io, x(r.date), y(r[key]), width, colour)
        else
            points = join(("$(x(r.date)),$(y(r[key]))" for r in part), ' ')
            println(io, """<polyline points="$points" stroke="$colour" stroke-width="$width" stroke-dasharray="$dash" fill="none"/>""")
        end
    end
end

function humidity_panel(io, rows)
    label(io, 16, 31, "A   Change in reproduction potential for 1 g/kg more specific humidity (%)";
          anchor="start", bold=true, size=21)
    shown = filter(r -> r.series in (:free, :monotonic), rows)
    span = maximum((abs(v) for r in shown for v in skipmissing((r.change_percent, r.lower, r.upper))); init=0.1)
    span = round(span, RoundUp; sigdigits=1)
    y(v) = coord(146 - 64v / span)
    for (j, t) in enumerate(H.FIXED_TEMPERATURES_C)
        left = 78 + 350(j-1)
        label(io, left+132, 62, "$t °C"; bold=true, size=19)
        data = filter(r -> r.temperature_c == t, shown)
        for v in (-span, 0, span)
            line(io, left, y(v), left+264, y(v); colour=iszero(v) ? "#819599" : GRID)
            label(io, left-9, y(v)+5, fmt(v); anchor="end")
        end
        if isempty(data)
            label(io, left+132, 123, "No supported change")
            continue
        end
        a, b = extrema(r.lower_humidity_g_kg for r in data)
        step = 264 / (b - a + 1)
        x(q) = coord(left + (q - a + 0.5) * step)
        for q in a:max(1, cld(b-a+1, 7)):b
            label(io, x(q), 233, q)
        end
        for r in data
            colour = first(STYLE[r.series])
            u = x(r.lower_humidity_g_kg) + (r.series == :free ? -1 : 1) * min(6, step/5)
            if !ismissing(r.lower) && !ismissing(r.upper)
                println(io, """<g class="humidity-interval" data-series="$(r.series)">""")
                line(io, u, y(r.lower), u, y(r.upper); colour, width=2.4)
                for v in (r.lower, r.upper)
                    line(io, u-3, y(v), u+3, y(v); colour, width=1.8)
                end
                println(io, "</g>")
            end
            ismissing(r.change_percent) && continue
            if r.series == :free
                dot(io, u, y(r.change_percent), 4, colour)
            else
                println(io, """<rect x="$(u-3.5)" y="$(y(r.change_percent)-3.5)" width="7" height="7" fill="$colour"/>""")
            end
        end
    end
    label(io, 540, 259, "Starting specific humidity (g/kg)")
end

function climate_limits(summary, ids)
    values = [1.0]
    for r in summary.weekly
        r.location_id in ids || continue
        push!(values, collect(skipmissing((r.multiplier, r.climate_lower, r.climate_upper)))...)
    end
    append!(values, (r.value for r in summary.similar if r.id in ids))
    low, high = extrema(values)
    return (min(0.95, floor(low; sigdigits=2)), max(1.05, ceil(high; sigdigits=2)))
end

function weekly_panel(io, summary, site, panel, left, top, limits)
    climate = panel != "D"
    model = panel == "C" ? :varying : :free
    models = panel == "B" ? (:free8, :monotonic, :free) :
             panel == "C" ? (:varying8, :varying) : (:monotonic, :free)
    series = Dict(m => [r for r in summary.weekly if r.location_id == site.id && r.series == m]
                  for m in models)
    rows = series[model]
    key, lo, hi = climate ? (:multiplier, :climate_lower, :climate_upper) :
                            (:activity, :activity_lower, :activity_upper)
    factor = !climate && site.country_code == "US" ? 100 : 1
    if !climate
        maximum_value = maximum((v for r in rows for v in skipmissing((r.reported, r.activity, r[hi]))); init=0.0)
        maximum_value = maximum((r.activity for r in series[:monotonic] if !ismissing(r.activity)); init=maximum_value)
        limits = (0, round(max(0.01, maximum_value * factor), RoundUp; sigdigits=2))
    end
    a, b = limits
    x(date) = coord(left + 444 * Dates.value(date - Date(2013,1,1)) / length(H.DATES))
    y(v) = coord(top + 146 * (b - v*factor) / (b-a))
    println(io, """<g id="$panel-$(site.id)">""")
    ticks = climate ? (a, 1, b) : (0, b/2, b)
    for tick in ticks
        pos = y(tick/factor)
        line(io, left, pos, left+444, pos; colour=climate && tick == 1 ? "#819599" : GRID)
        label(io, left-9, pos+6, fmt(tick); anchor="end")
    end
    for yr in 2013:2017
        yr > 2013 && line(io, x(Date(yr)), top, x(Date(yr)), top+146)
        label(io, x(Date(yr,7,1)), top+169, yr)
    end
    band(io, rows, lo, hi, x, y, model == :free ? PALE_BLUE : PALE_GREEN)
    if climate
        near = [r for r in summary.similar if r.id == site.id && r.model == model]
        for index in unique(r.index for r in near)
            curve(io, filter(r -> r.index == index, near), :value, x, y, GREY, "none"; width=1.3)
        end
    else
        for r in rows
            dot(io, x(r.date), y(r.reported), 2.1, INK)
        end
    end
    for m in models
        curve(io, series[m], key, x, y, STYLE[m]...)
    end
    println(io, "</g>")
end

function legend(io)
    for (x, model, name) in ((26,:free,"Shared"), (205,:monotonic,"Monotonic"),
                             (406,:varying,"Local"), (554,:free8,"Eight units"))
        colour, dash = STYLE[model]
        line(io, x, 301, x+40, 301; colour, dash, width=3)
        model == :free && dot(io, x+20, 301, 4, colour)
        model == :monotonic && println(io, """<rect x="$(x+16)" y="297" width="8" height="8" fill="$colour"/>""")
        label(io, x+51, 307, name; anchor="start")
    end
    line(io, 737, 301, 777, 301; colour=GREY, width=1.5)
    label(io, 787, 307, "Similar likelihood"; anchor="start")
    dot(io, 955, 301, 3, INK)
    label(io, 968, 307, "Reports"; anchor="start")
    for (x, colour, name) in ((26, PALE_BLUE, "Shared band (B and D)"),
                               (386, PALE_GREEN, "Local band (C)"))
        println(io, """<rect x="$x" y="326" width="40" height="15" fill="$colour"/>""")
        label(io, x+51, 340, name; anchor="start")
    end
    label(io, 1042, 340, "Bars and bands show 95% refit intervals"; anchor="end")
end

function render(io, summary)
    println(io, """<svg xmlns="http://www.w3.org/2000/svg" width="180mm" height="196mm"
        viewBox="0 0 1080 1176" font-family="Liberation Sans, sans-serif" fill="$INK">
        <title>Climate effects and weekly RSV surveillance, 2013–2017</title>
        <rect width="1080" height="1176" fill="white"/>""")
    humidity_panel(io, summary.humidity)
    legend(io)
    limits = climate_limits(summary, [s.id for s in summary.selected])
    for (panel, top, title) in (("B", 430, "Shared and monotonic climate multipliers"),
                                ("C", 682, "Local climate multiplier"),
                                ("D", 934, "Reported and fitted weekly surveillance"))
        label(io, 16, top-48, "$panel   $title"; anchor="start", bold=true, size=21)
        for (j, site) in enumerate(summary.selected)
            left = 71 + (j-1)*533
            units = site.country_code == "JP" ? "cases per sentinel site" : "PCR positivity (%)"
            location = summary.synthetic ? site.id : site.name
            name = panel == "D" ? "$location · $units" : location
            label(io, left+222, top-16, name; bold=true)
            weekly_panel(io, summary, site, panel, left, top, limits)
        end
    end
    line(io, 24, 1115, 1056, 1115)
    counts = map((:free, :varying, :monotonic), ("shared", "local", "monotonic")) do m, name
        r = first(r for r in summary.weekly if r.series == m)
        "$name $(r.usable)/$(r.planned)"
    end
    label(io, 24, 1139, "Usable refits     " * join(counts, "  ·  "); anchor="start", bold=true)
    summary.synthetic && label(io, 1056, 1139, "Synthetic surveillance"; anchor="end", bold=true, colour=RED)
    missing_models = [name for (model, name) in ((:free, "shared"), (:varying, "local"),
                      (:monotonic, "monotonic")) if all(ismissing(r.multiplier)
                      for r in summary.weekly if r.series == model)]
    footer = isempty(missing_models) ? "Lines use original weeks. Intervals use resampled blocks of weeks." :
             "Original estimates unavailable for the " * join(missing_models, " and ") * " model" *
             (length(missing_models) == 1 ? "." : "s.")
    label(io, 24, 1160, footer; anchor="start")
    println(io, "</svg>")
end
