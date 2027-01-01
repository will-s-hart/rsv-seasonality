# Vector artwork at 180 mm. Use distinct shapes and line styles in greyscale.
const INK = "#203341"
const GRID = "#d9e1e6"
const BLUE = "#095f80"
const RUST = "#aa4621"
const GREEN = "#11654f"
const PURPLE = "#684684"
const GREY = "#91989e"
const START = Date(2013, 1, 1)
const STOP = Date(2018, 1, 1)  # exclusive right edge

fmt(x) = replace(@sprintf("%.3g", x), "-" => "−")
pos(x) = round(x; digits=2)
escape_text(s) = replace(string(s), "&" => "&amp;", "<" => "&lt;", ">" => "&gt;")

function label(io, x, y, text; align="middle", size=18, bold=false, colour=INK)
    weight = bold ? 700 : 400
    println(io, """<text x="$x" y="$y" text-anchor="$align" font-size="$size" font-weight="$weight" fill="$colour">$(escape_text(text))</text>""")
end
function line(io, x, y, u, v; colour=GRID, width=1, dash="none")
    println(io, """<path d="M$x $y L$u $v" fill="none" stroke="$colour" stroke-width="$width" stroke-dasharray="$dash"/>""")
end
function axis_title(io, x, y, title)
    println(io, """<text transform="translate($x $y) rotate(-90)" text-anchor="middle">$title</text>""")
end
function box(io, x, y, w, h, colour)
    println(io, """<rect x="$x" y="$y" width="$w" height="$h" fill="$colour"/>""")
end
function heading(io, y, title)
    label(io, 12, y, title; size=23, bold=true, align="start")
end

function fill_colour(value, radius)
    f = min(abs(log(value)) / radius, 1)
    # Luminance increases from navy through grey to gold in monochrome too.
    target = value < 1 ? (13, 48, 89) : (255, 225, 131)
    rgb = map((a, b) -> round(Int, a + f * (b - a)), (137, 158, 163), target)
    return "rgb($(join(rgb, ',')))"
end

function maps(io, d)
    heading(io, 70, "A   Climate multiplier over observed weather")
    radius = maximum((abs(log(c.multiplier)) for c in d.cells); init=0.05)
    for i in 0:99
        box(io, 780 + 3i, 54, 3.1, 15, fill_colour(exp(radius * (2i / 99 - 1)), radius))
    end
    label(io, 770, 68, fmt(exp(-radius)); align="end")
    label(io, 930, 49, "1")
    label(io, 1090, 68, fmt(exp(radius)); align="start")
    tmin = 10floor(Int, minimum((c.temperature_c for c in d.cells); init=0) / 10)
    tmax = 10ceil(Int, maximum((c.temperature_c + 2 for c in d.cells); init=30) / 10)
    qmax = 5ceil(Int, maximum((c.humidity_g_kg + 1 for c in d.cells); init=15) / 5)
    axis_title(io, 22, 204, "Specific humidity (g/kg)")
    for (j, (name, id, title)) in enumerate(((NAMES.free, "", "Shared"), (NAMES.monotonic, "", "Monotonic"),
            (NAMES.varying, d.ids[1], "Local · " * d.ids[1]), (NAMES.varying, d.ids[2], "Local · " * d.ids[2])))
        left = 80 + (j - 1) * 284
        x(t) = left + 244 * (t - tmin) / (tmax - tmin)
        y(q) = 292 - 170q / qmax
        label(io, left + 122, 108, title; bold=true, size=20)
        for q in (0, qmax / 2, qmax)
            line(io, left, y(q), left + 244, y(q))
            j == 1 && label(io, left - 9, y(q) + 6, fmt(q); align="end")
        end
        for t in tmin:10:tmax
            label(io, x(t), 316, fmt(t); size=17)
        end
        cells = filter(c -> c.series == name && c.location_id == id, d.cells)
        isempty(cells) && label(io, left + 122, 189, "Fit unavailable")
        for c in cells
            box(io, x(c.temperature_c), y(c.humidity_g_kg + 1), 488 / (tmax - tmin) + 0.1,
                170 / qmax + 0.1, fill_colour(c.multiplier, radius))
        end
    end
    label(io, 625, 343, "Temperature (°C)")
end

# Do not join lines or fill intervals across a gap in surveillance.
function time_path(io, rows, x, y, field, colour; width=2.5, dash="none", band=nothing)
    selected = filter(r -> !ismissing(r[field]) &&
                      (isnothing(band) || (!ismissing(r[band[1]]) && !ismissing(r[band[2]]))), rows)
    isempty(selected) && return
    point(r, key) = "$(pos(x(r.date))),$(pos(y(r[key])))"
    cuts = findall(i -> i == 1 || selected[i].date - selected[i-1].date != Day(7), eachindex(selected))
    push!(cuts, length(selected) + 1)
    for (a, b) in zip(cuts, cuts[2:end])
        segment = view(selected, a:b-1)
        if !isnothing(band)
            lo, hi = band
            points = join([point(r, lo) for r in segment], " ") * " " *
                     join([point(r, hi) for r in reverse(segment)], " ")
            println(io, """<polygon points="$points" fill="$colour" fill-opacity="0.22"/>""")
        elseif length(segment) == 1
            mark(io, x(first(segment).date), y(first(segment)[field]), 1, colour, 2)
        else
            points = join([point(r, field) for r in segment], " ")
            println(io, """<polyline points="$points" stroke="$colour" stroke-width="$width" stroke-dasharray="$dash" fill="none"/>""")
        end
    end
end

function line_key(io, x, y, colour, dash, name)
    line(io, x, y - 6, x + 38, y - 6; colour, dash, width=3)
    label(io, x + 48, y, name; align="start")
end

function series_panels(io, d)
    heading(io, 385, "B   Climate multiplier through time")
    line_key(io, 482, 385, BLUE, "none", "Shared")
    line_key(io, 625, 385, PURPLE, "9 5", "Eight units")
    line_key(io, 803, 385, GREY, "none", "Similar likelihood, unsmoothed")
    heading(io, 622, "C   Climate multiplier by location")
    line_key(io, 482, 622, GREEN, "none", "Local")
    box(io, 625, 607, 38, 15, "#bed9e1")
    label(io, 673, 622, "95% interval for the solid line in B–D"; align="start")
    heading(io, 825, "D   Weekly surveillance")
    mark(io, 408, 819, 1, INK, 3)
    label(io, 423, 825, "Reports"; align="start")
    line_key(io, 553, 825, BLUE, "none", "Shared")
    line_key(io, 727, 825, RUST, "9 5", "Monotonic")
    line_key(io, 940, 825, GREEN, "2 4", "Local")
    values = [v for r in d.weekly if r.series != NAMES.monotonic
              for v in (r.multiplier, r.climate_lower, r.climate_upper) if !ismissing(v)]
    append!(values, [r.multiplier for r in d.curves])
    low, high = min(0.98, minimum(values; init=1.0)), max(1.02, maximum(values; init=1.0))
    for (j, id) in enumerate(d.ids)
        left = 92 + 586 * (j - 1)
        x(date) = left + 492 * Dates.value(date - START) / Dates.value(STOP - START)
        title = length(d.names[j]) == 1 ? id * (j == 1 ? " · Japan" : " · US") : "$(d.names[j]) · $id"
        label(io, left + 246, 423, title; size=20, bold=true)
        rows(m) = filter(r -> r.location_id == id && r.series == NAMES[m], d.weekly)
        for (model, base, colour) in ((:free, 564, BLUE), (:varying, 767, GREEN))
            y(v) = base - 122 * (v - low) / (high - low)
            for v in (low, (low+high)/2, high)
                line(io, left, y(v), left + 492, y(v))
                label(io, left - 9, y(v) + 6, fmt(v); align="end")
            end
            line(io, left, y(1), left + 492, y(1); colour="#8b9aa3", dash="4 5")
            main = rows(model)
            time_path(io, main, x, y, :multiplier, colour; band=(:climate_lower, :climate_upper))
            alternatives = filter(r -> r.location_id == id && r.series == NAMES[model], d.curves)
            for start in unique(r.start for r in alternatives)
                time_path(io, filter(r -> r.start == start, alternatives), x, y, :multiplier, GREY; width=1.5)
            end
            time_path(io, main, x, y, :multiplier, colour)
            model == :free && time_path(io, rows(:larger), x, y, :multiplier, PURPLE; dash="9 5")
        end
        main = rows(:free)
        factor = j == 1 ? 1 : 100
        peak = maximum((factor * v for m in (:free, :monotonic, :varying) for r in rows(m)
                        for v in (r.reported, r.activity, r.upper) if !ismissing(v)); init=0.01)
        limit = round(peak, RoundUp; sigdigits=2)
        yy(v) = 995 - 135 * factor * v / limit
        axis_title(io, left - 70, 926, j == 1 ? "Cases per site" : "PCR positive (%)")
        for tick in (0, limit / 2, limit)
            line(io, left, yy(tick / factor), left + 492, yy(tick / factor))
            label(io, left - 9, yy(tick / factor) + 6, fmt(tick); align="end")
        end
        time_path(io, main, x, yy, :activity, BLUE; band=(:lower, :upper))
        for r in main
            mark(io, x(r.date), yy(r.reported), 1, INK, 2.1)
        end
        time_path(io, main, x, yy, :activity, BLUE)
        time_path(io, rows(:monotonic), x, yy, :activity, RUST; dash="9 5")
        time_path(io, rows(:varying), x, yy, :activity, GREEN; dash="2 4")
        for yr in 2013:2017, base in (564, 767, 995)
            label(io, x(Date(yr, 7, 1)), base + 22, yr; size=17)
        end
    end
end

function mark(io, x, y, shape, colour, r)
    x, y = pos(x), pos(y)
    if shape == 1
        println(io, """<circle cx="$x" cy="$y" r="$r" fill="$colour"/>""")
    elseif shape == 2
        box(io, x-r, y-r, 2r, 2r, colour)
    else
        points = shape == 3 ? "$x,$(y-r) $(x+r),$(y+r) $(x-r),$(y+r)" :
                 shape == 4 ? "$x,$(y+r) $(x+r),$(y-r) $(x-r),$(y-r)" :
                 "$x,$(y-r) $(x+r),$y $x,$(y+r) $(x-r),$y"
        println(io, """<polygon points="$points" fill="$colour"/>""")
    end
end

function humidity_panels(io, rows, ids)
    heading(io, 1064, "E   Change in reproduction potential per 1 g/kg rise in specific humidity")
    groups = ((NAMES.free, "", BLUE), (NAMES.monotonic, "", RUST), (NAMES.larger, "", PURPLE),
              (NAMES.varying, ids[1], GREEN), (NAMES.varying, ids[2], INK))
    for (j, (name, id, colour)) in enumerate(groups)
        left = 70 + 223 * (j - 1)
        mark(io, left, 1095, j, colour, 5.4)
        label(io, left + 14, 1101, isempty(id) ? name : "Local · $id"; align="start")
    end
    # Original-week fits and block refits can fail independently.
    has_interval(r) = !ismissing(r.lower) && !ismissing(r.upper)
    visible = filter(r -> (isempty(r.location_id) || r.location_id in ids) &&
                     (!ismissing(r.change_percent) || has_interval(r)), rows)
    extent = maximum((abs(v) for r in visible for v in (r.change_percent, r.lower, r.upper)
                      if !ismissing(v)); init=0.1)
    limit = round(extent, RoundUp; sigdigits=2)
    y(v) = 1230 - 73v / limit
    axis_title(io, 22, 1230, "Change (%)")
    for (j, t) in enumerate(H.FIXED_TEMPERATURES_C)
        left = 91 + (j - 1) * 372
        label(io, left + 165, 1139, "$t °C"; bold=true, size=20)
        for v in (-limit, 0, limit)
            line(io, left, y(v), left + 330, y(v); colour=iszero(v) ? GREY : GRID)
            j == 1 && label(io, left - 8, y(v) + 6, fmt(v); align="end")
        end
        points = filter(r -> r.temperature_c == t, visible)
        if isempty(points)
            reason = any(r -> r.temperature_c == t, rows) ? "No estimate" : "No qualifying increment"
            label(io, left + 165, 1214, reason)
            continue
        end
        a, b = extrema(r.lower_humidity_g_kg for r in points)
        step = 330 / (b - a + 1)
        x(q) = left + (q - a) * step
        for q in a:max(1, ceil(Int, 34 / step)):b+1
            label(io, x(q), 1328, q; size=17)
        end
        for (k, (series, id, colour)) in enumerate(groups), r in points
            r.series == series && r.location_id == id || continue
            offset = min(10, step / 5.5)
            xx = x(r.lower_humidity_g_kg + 0.5) + offset * (k - 3)
            if has_interval(r)
                line(io, xx, y(r.lower), xx, y(r.upper); colour, width=2.3)
                for bound in (r.lower, r.upper)
                    line(io, xx - 0.32offset, y(bound), xx + 0.32offset, y(bound); colour, width=2)
                end
            end
            ismissing(r.change_percent) || mark(io, xx, y(r.change_percent), k, colour, min(4.5, 0.45offset))
        end
    end
    label(io, 625, 1362, "Specific humidity (g/kg)   ·   Points within each increment are offset for clarity")
end

function draw_figure(io, d, label_text)
    println(io, """<svg xmlns="http://www.w3.org/2000/svg" width="180mm" height="214.5mm" viewBox="0 0 1200 1430">
    <rect width="1200" height="1430" fill="white"/>
    <g font-family="DejaVu Sans" font-size="18" fill="$INK">""")
    label(io, 12, 28, "$label_text   ·   2013–2017"; align="start", bold=true, colour=BLUE, size=20)
    maps(io, d)
    series_panels(io, d)
    humidity_panels(io, d.humidity, d.ids)
    counts = join(["$(NAMES[m]) $(d.usable[string(m)])/$(d.planned)" for m in R.PAIRED_MODELS], "    ·    ")
    label(io, 600, 1407, "95% intervals from usable refits    |    $counts"; bold=true)
    println(io, "</g></svg>")
end
