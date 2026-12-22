# The range marks encode rounding limits only. Do not imply a midpoint estimate.
function write_partition_svg(io, rows, rounded)
    names = Dict("JP-01" => "Hokkaido", "JP-47" => "Okinawa",
                 "hhs1" => "HHS Region 1", "hhs5" => "HHS Region 5")
    panels = ((:within_shared, "Within shared weather", "#126860"),
              (:within_single, "Within one-country weather", "#365897"),
              (:between, "Between group means", "#a3401a"))
    label(x, y, text; size=15, weight=400, anchor="start", colour="#192f43") =
        println(io, """<text x="$x" y="$y" font-size="$size" font-weight="$weight" text-anchor="$anchor" fill="$colour">$text</text>""")
    function percent(limits)
        a, b = limits
        rounded || return @sprintf("%.1f%%", 100a)
        lo, hi = floor(Int, 1000a) / 10, ceil(Int, 1000b) / 10
        return @sprintf("%.1f–%.1f%%", lo, hi)
    end
    note = rounded ? "Intervals allow for rounding of the published RMSEs to 0.001. They do not measure sampling uncertainty." :
                     "Points use the original paired daily responses. They do not measure sampling uncertainty."
    println(io, """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1100 526" width="1100" height="526" font-family="DejaVu Sans, sans-serif">
        <title>How weather coverage divides disagreement between fitted RSV responses</title>
        <desc>Each row splits the variance of the neural minus linear weather term at one location into two within-group shares and a between-group share. $note</desc>
        <rect width="1100" height="526" fill="white"/>""")
    label(32, 41, "Where do the shared neural and linear responses differ?", size=27, weight=700)
    label(32, 72, "Share of squared disagreement after removing each location’s mean difference   ·   2013–2016", size=17)
    label(32, 121, "Training days", weight=700, size=17)
    label(32, 146, "Shared / one country", colour="#455d71")
    for (i, row) in enumerate(rows)
        y = 190 + (i - 1) * 72
        println(io, """<path d="M32 $(y - 29)H1068" stroke="#dae2e6"/>""")
        label(32, y, names[row.id], size=17, weight=700)
        label(32, y + 22, "$(row.shared) / $(length(REFERENCE) - row.shared)", colour="#455d71")
    end
    for (j, (field, title, colour)) in enumerate(panels)
        left = 235 + (j - 1) * 289
        width = 245
        label(left + width/2, 121, title, weight=700, anchor="middle", colour=colour, size=16)
        for tick in (0, 50, 100)
            x = left + width * tick / 100
            label(x, 146, "$tick%", size=13, anchor="middle", colour="#455d71")
            println(io, """<path d="M$x 161V436" stroke="#dfe6ea" stroke-dasharray="3 4"/>""")
        end
        for (i, row) in enumerate(rows)
            y = 185 + (i - 1) * 72
            limits = row.bounds[field]
            x1, x2 = left .+ width .* Float64.(limits)
            println(io, """<path d="M$left $y h$width" stroke="#dfe6ea" stroke-width="3"/>""")
            if rounded
                println(io, """<path d="M$x1 $y H$x2 M$x1 $(y-6)v12 M$x2 $(y-6)v12" stroke="$colour" stroke-width="3"/>""")
            else
                println(io, """<circle cx="$x1" cy="$y" r="5" fill="$colour"/>""")
            end
            label(left + width/2, y + 26, percent(limits), size=16, anchor="middle", weight=700, colour=colour)
        end
    end
    println(io, """<path d="M32 447H1068" stroke="#a8b9c3"/>""")
    label(32, 476, "Shared weather means both countries contributed days to a 2 °C × 1 g/kg cell. Each group has one mean per location.")
    label(32, 502, note, colour="#455d71")
    println(io, "</svg>")
end
