# Two quantities for each refit. The constrained pair stays fixed, while
# the extrema used for the last column are selected afresh on the same grid.
function write_cell_profile_svg(io, record)
    saved = record["source_fit"]["selected_fit"]
    span = record["saved_span"]
    common_support = haskey(record, "pair_selection")
    rows = [(; label="Saved", target=span, loss=0.0,
             range=get(record, "saved_reselected_span", span), passed=true)]
    for r in record["fits"]
        push!(rows, (; label=r["basis"] == "free" ? "Refitted" : "Fixed",
                      target=r["target"], loss=r["objective"] - saved["objective"],
                      range=r["reselected_span"],
                      passed=r["gradient_maximum"] <= record["gradient_tolerance"]))
    end
    fmt(v) = string(round(v; sigdigits=3))
    kind = record["synthetic"] ? "SYNTHETIC CHECK" : "PILOT TRAINING FIT"
    n = record["eligible_cells"]
    function bin(key)
        cell = record[key]
        t, q = cell["temperature_lower_c"], cell["humidity_lower_g_kg"]
        "[$t, $(t+2)) °C and [$q, $(q+1)) g/kg"
    end
    function label(x, y, value; size=15, weight=400, anchor="start")
        println(io, """<text x="$x" y="$y" font-size="$size" font-weight="$weight" text-anchor="$anchor">$value</text>""")
    end
    height = common_support ? 410 : 620
    println(io, """<svg xmlns="http://www.w3.org/2000/svg" width="1120" height="$height"
        viewBox="0 0 1120 $height" font-family="DejaVu Sans, sans-serif" fill="#142e40">
        <title>$kind · Neural country contrast on paired weather</title>
        <desc>Change in penalised training objective and the range of Japan minus US
        log weather multipliers over $n cells after constraining one pair of cells.</desc>
        <rect width="1120" height="$height" fill="white"/>""")
    label(40, 35, "$kind   /   2013–2016", weight=700)
    label(40, 76, "How much can the neural country contrast change?", size=28, weight=700)
    high_label, low_label = common_support ? ("Warmer", "Cooler") : ("High", "Low")
    separator = common_support ? " · " : "       "
    label(40, 108, "$high_label cell   $(bin("high"))$separator$low_label cell   $(bin("low"))", size=16)
    label(40, 153, "$high_label − $(lowercase(low_label))", weight=700)
    features_x = common_support ? 210 : 175
    label(features_x, 153, "Features", weight=700)
    label(332, 153, "Penalised loss vs saved fit", weight=700)
    label(732, 153, "Span over all $n cells", weight=700)
    for i in (2, 6)
        i <= length(rows) || continue
        println(io, """<rect x="24" y="$(175 + 42(i-1))" width="1072" height="$(42 * min(2, length(rows)-i+1))" fill="#f0f5f7"/>""")
    end
    for (i, row) in enumerate(rows)
        y = 196 + 42(i-1)
        label(40, y+5, fmt(row.target))
        label(features_x, y+5, row.label)
        colour = row.label == "Saved" ? "#142e40" : row.label == "Fixed" ? "#b64c17" : "#076d70"
        for (left, field) in ((332, :loss), (732, :range))
            low, high = extrema(r -> getproperty(r, field), rows)
            low, high = min(0, low), max(0.001, high)
            pos(x) = left + 240 * (x - low) / (high - low)
            value = getproperty(row, field)
            x = pos(value)
            println(io, """<path d="M$left $y h240" stroke="#ccd8df"/>
                <path d="M$(pos(0)) $(y-10) v20" stroke="#718895"/>""")
            if row.passed
                println(io, """<path d="M$(pos(0)) $y H$x" stroke="$colour" stroke-width="4"/>
                    <circle cx="$x" cy="$y" r="6" fill="$colour"/>""")
            else
                println(io, """<path d="M$(x-6) $(y-6) l12 12 m-12 0 l12 -12" stroke="#922548" stroke-width="3"/>""")
            end
            label(left+337, y+5, fmt(value), anchor="end")
        end
    end
    footer = common_support ? 295 : 505
    pair_note = common_support ? "Both cells were selected on training weather and have at least ten days in each location." :
        "High and low refer to the original extreme Japan minus US log ratios. The refits keep this pair fixed."
    label(40, footer, pair_note)
    label(40, footer+27, "The span uses each fit’s own extremes across cells with at least ten location-days per country.")
    label(40, footer+54, "The first and last columns use log units. Positive loss means a worse penalised training fit.")
    note = all(r -> r.passed, rows) ? "All selected fits passed the gradient check." :
        "Crosses mark fits above the gradient threshold. Treat them as diagnostics only."
    label(40, footer+81, note, weight=700)
    println(io, "</svg>")
end
