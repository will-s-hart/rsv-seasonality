# Dependency-free plots for the training-weather maps. Cell titles give
# exact support counts and the plotted value.
function weather_contrast_colour(value, limit)
    fraction = min(1, abs(value) / limit)
    endpoint = value < 0 ? (31, 88, 143) : (172, 59, 13)
    rgb = round.(Int, (1 - fraction) .* (244, 240, 223) .+ fraction .* endpoint)
    return "rgb($(join(rgb, ',')))"
end

function write_mixed_weather_svg(io, rows, reference, synthetic)
    kind = synthetic ? "SYNTHETIC CHECK" : "PILOT TRAINING WEATHER"
    write_training_weather_svg(io, rows, reference;
        kind, title="Climate multipliers at the same temperature and humidity",
        description="Three maps compare fitted daily reproduction multipliers on common weather. The fourth shows the smaller of the two country counts in each cell.",
        subtitle=mark -> "Relative to the marked weather pair $mark. Each country supplies half the weight in a shared cell.",
        panels=((:japan, "A   Japan"), (:us, "B   United States"),
                (:paired, "C   Japan / United States")),
        format_value=v -> "×$(round(exp(v); sigdigits=4))",
        footer=("A–C show geometric means on observed points in 2 °C × 1 g/kg cells occupied by both countries. Blank cells lack paired support.",
                "D counts location-days. A shared cell can contain different weather in each country. The maps show point estimates only."))
end

function write_training_weather_svg(io, rows, reference;
                                    kind, title, description, subtitle, panels, format_value, footer)
    t0, t1 = extrema(r -> r.key[1], rows)
    q0, q1 = extrema(r -> r.key[2], rows)
    t1 += 2
    q1 += 1
    x(t) = 464 * (t - t0) / (t1 - t0)
    y(q) = 238 * (q1 - q) / (q1 - q0)
    fmt(v) = round(v; sigdigits=4)
    label(x, y, text; size=14, anchor="start", weight=400) = println(io,
        """<text x="$x" y="$y" font-size="$size" text-anchor="$anchor" font-weight="$weight">$text</text>""")
    # A single symmetric log scale makes the response panels comparable.
    limit = maximum(abs(getproperty(row.contrast, field))
                    for row in rows if row.support > 0 for (field, _) in panels)
    limit = max(0.01, round(limit, RoundUp; sigdigits=2))
    colour(v) = weather_contrast_colour(v, limit)
    support_colours = ("#d9e0e7", "#bbdfd4", "#53ab9c", "#095d5e")
    support_index(n) = n == 0 ? 1 : n < 5 ? 2 : n < 20 ? 3 : 4
    println(io, """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1160 950" width="1160" height="950"
        font-family="DejaVu Sans, sans-serif" fill="#172d42">
        <title>$title</title>
        <desc>$description</desc>
        <defs><linearGradient id="multipliers">
          <stop offset="0%" stop-color="$(colour(-limit))"/>
          <stop offset="50%" stop-color="$(colour(0))"/>
          <stop offset="100%" stop-color="$(colour(limit))"/>
        </linearGradient></defs>
        <rect width="1160" height="950" fill="white"/>
        <style>.cell:hover { stroke: #172d42; stroke-width: 2; }</style>""")
    label(48, 34, "$kind   /   2013–2016", size=14, weight=700)
    label(48, 74, title, size=29, weight=700)
    mark = "($(fmt(reference[1])) °C, $(fmt(reference[2])) g/kg)"
    label(48, 103, subtitle(mark), size=16)
    for (i, (field, heading)) in enumerate((panels..., (:support, "D   Days in the less represented country")))
        left = isodd(i) ? 86 : 644
        top = i <= 2 ? 164 : 544
        println(io, """<g transform="translate($left $top)">""")
        label(0, -20, heading, size=19, weight=700)
        println(io, """<rect width="464" height="238" fill="white" stroke="#a6b4bf"/>""")
        for row in rows
            field != :support && row.support == 0 && continue
            t, q = row.key
            if field == :support
                fill = support_colours[support_index(row.support)]
                detail = "Minimum $(row.support)"
            else
                v = getproperty(row.contrast, field)
                fill = colour(v)
                detail = format_value(v)
            end
            jp, us = sum(row.counts[1:2]), sum(row.counts[3:4])
            println(io, """<rect class="cell" x="$(x(t))" y="$(y(q+1))" width="$(x(t0+2))" height="$(y(q1-1))"
                fill="$fill" stroke="#ffffff" stroke-width="0.55"><title>[$t, $(t+2)) °C · [$q, $(q+1)) g/kg · Japan $jp / US $us · $detail</title></rect>""")
        end
        println(io, """<circle cx="$(x(reference[1]))" cy="$(y(reference[2]))" r="4" fill="#172d42" stroke="white" stroke-width="1.5" pointer-events="none"/>""")
        for t in t0:(2 * cld(t1 - t0, 16)):t1
            label(x(t), 258, t, anchor="middle", size=13)
        end
        for q in q0:cld(q1 - q0, 6):q1
            label(-10, y(q) + 4, q, anchor="end", size=13)
        end
        label(232, 280, "Temperature (°C)", anchor="middle")
        println(io, """<text transform="translate(-45 119) rotate(-90)" text-anchor="middle" font-size="14">Specific humidity (g/kg)</text>""")
        if field == :support
            for (k, caption) in enumerate(("One country", "1–4", "5–19", "20 or more"))
                pos = (0, 152, 234, 326)[k]
                println(io, """<rect x="$pos" y="297" width="18" height="15" fill="$(support_colours[k])"/>""")
                label(pos+24, 310, caption, size=13)
            end
        else
            println(io, """<rect y="294" width="464" height="10" fill="url(#multipliers)"/>""")
            for (pos, v) in ((0, -limit), (232, 0.0), (464, limit))
                label(pos, 323, format_value(v), anchor="middle", size=13)
            end
        end
        println(io, "</g>")
    end
    for (y, text) in zip((903, 927), footer)
        label(48, y, text)
    end
    println(io, "</svg>")
end
