#!/usr/bin/env julia
using Dates, Printf, SHA, TOML

const SIGN_PR_ROOT = "https://github.com/will-s-hart/rsv-seasonality/pull"
const SIGN_SOURCES = (partial_slopes="$SIGN_PR_ROOT/579", daily_changes="$SIGN_PR_ROOT/582")

# Each pair gives the published opposite-sign count and its denominator.
const SIGN_COUNTS = (
    (; location="Hokkaido",
       slopes=((1063, 1448), (964, 1448)), changes=((936, 1436), (241, 467))),
    (; location="Okinawa",
       slopes=((701, 911), (624, 911)), changes=((401, 868), (244, 532))),
    (; location="HHS Region 1",
       slopes=((1057, 1373), (936, 1373)), changes=((746, 1305), (380, 717))),
    (; location="HHS Region 5",
       slopes=((1086, 1402), (983, 1402)), changes=((824, 1365), (327, 613))),
)

function write_shared_response_sign_svg(io)
    label(x, y, value; size=16, anchor="start", weight=400, color="#1f2933") = println(io,
        """<text x="$x" y="$y" font-size="$size" text-anchor="$anchor" font-weight="$weight" fill="$color">$value</text>""")
    box(x, y, width, height, color) = println(io,
        """<rect x="$x" y="$y" width="$width" height="$height" fill="$color"/>""")

    println(io, """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1080 476"
        width="1080" height="476" role="img" aria-labelledby="title description"
        font-family="DejaVu Sans, sans-serif" font-variant-numeric="tabular-nums">
        <title id="title">Opposite signs in fitted weather responses</title>
        <desc id="description">Bars compare the saved shared linear and four-unit neural fits
        across four locations. The partial-slope panel evaluates single days in shared weather
        cells. The day-to-day panel uses consecutive days with both endpoints in shared cells
        and shows two thresholds for the magnitude of both changes. Each bar is labeled with
        the percentage and the opposite-sign count out of its own denominator.</desc>""")
    box(0, 0, 1080, 476, "white")
    label(30, 44, "Opposite signs in fitted weather responses"; size=26, weight=700)
    label(30, 72, "Shared linear and four-unit neural fits on paired 2013–2016 training weather";
          color="#465560")
    for (i, row) in enumerate(SIGN_COUNTS)
        label(30, 206 + 59 * (i - 1), row.location; size=15, weight=700)
    end

    panels = (
        (x=166, heading="A   Partial slopes", support="Single days in shared cells",
         field=:slopes, entries=(("Temperature", "#23648b"), ("Specific humidity", "#267b6d"))),
        (x=622, heading="B   Day-to-day changes", support="Both consecutive days in shared cells",
         field=:changes, entries=(("Both > 10⁻⁷ log units", "#92521f"), ("Both > 0.01 log units", "#665086"))),
    )
    width = 270
    for panel in panels
        x = panel.x
        label(x, 110, panel.heading; size=19, weight=700)
        label(x, 133, panel.support; size=14, color="#465560")
        for (offset, (name, color)) in zip((0, 205), panel.entries)
            box(x + offset, 150, 13, 13, color)
            label(x + offset + 20, 162, name; size=14)
        end
        for tick in 0:25:100
            tick_x = x + width * tick / 100
            stroke = tick == 50 ? "#7a858e" : "#dce2e7"
            dash = tick == 50 ? "4 4" : "none"
            println(io, """<path d="M $tick_x 179 V 408" stroke="$stroke" stroke-dasharray="$dash"/>""")
            label(tick_x, 429, "$tick%"; size=13, anchor="middle", color="#465560")
        end
        for (i, row) in enumerate(SIGN_COUNTS)
            first_y = 184 + 59 * (i - 1)
            counts = getproperty(row, panel.field)
            for (j, ((opposite, eligible), (_, color))) in enumerate(zip(counts, panel.entries))
                percent = 100 * opposite / eligible
                bar_width = width * percent / 100
                y = first_y + 23 * (j - 1)
                box(x, y, bar_width, 16, color)
                value = @sprintf("%.1f%% (%d/%d)", percent, opposite, eligible)
                label(x + bar_width + 7, y + 13, value; size=14)
            end
        end
    end
    label(30, 457, "Labels give opposite-sign counts over eligible days or transitions.";
          size=14, color="#465560")
    println(io, "</svg>")
end

function write_shared_response_sign_caption(io)
    println(io, """
        **Figure. Sign disagreement between fitted shared weather terms.** The empirical comparison uses the saved zero-lag shared linear and four-unit shared neural fits (L2 penalty 0.1) on their paired 2013–2016 training weather. Shared cells are zero-origin, lower-inclusive 2 °C by 1 g/kg bins containing at least one location-day from each country. The dashed line marks 50%. Labels give the percentage and the opposite-sign count over the eligible total.

        **A.** At each eligible location-day, compare the two fitted temperature slopes at fixed specific humidity and the two specific-humidity slopes at fixed temperature. Every day in a shared cell counts once for each coordinate. All compared slopes exceed 10⁻⁷ in absolute value in their respective physical units.

        **B.** In each fit, subtract the previous day's weather term from the current day's term. Both weather coordinates can vary. Both consecutive days must fall in shared cells, and both fitted changes must exceed the stated threshold in absolute magnitude, in natural-log units of daily reproduction potential. Each eligible transition counts once, and consecutive transitions can share a day. The 0.01 threshold selects a smaller set of transitions.

        Partial-slope signs differ on most eligible days at every location. With the 0.01 threshold, the day-to-day shares are 45.9–53.3%. The figure describes two fitted point estimates over their observed training weather. [Partial slopes]($(SIGN_SOURCES.partial_slopes)) · [Day-to-day changes]($(SIGN_SOURCES.daily_changes))
        """)
end

function run_shared_response_sign_figure(output)
    destination = abspath(output)
    ispath(destination) && error("Choose a new output directory")
    started_at = now(UTC)
    root = dirname(@__DIR__)
    record = Dict(
        "commit" => readchomp(`git -C $root rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git -C $root --no-optional-locks status --porcelain --untracked-files=no`)),
        "julia" => string(VERSION), "script_sha256" => bytes2hex(open(sha256, @__FILE__)),
        "environment_project_sha256" => bytes2hex(open(sha256, Base.active_project())),
        "started_at_utc" => started_at, "synthetic" => false,
        "training_bounds" => ["2013-01-01", "2016-12-31"],
        "variants" => ["linear", "shared_neural"], "hidden_units" => 4, "l2_penalty" => 0.1,
        "lag_days" => 0, "bin_widths_c_g_kg" => [2, 1], "shared_cells" => 87,
        "support" => "zero-origin, half-open bins occupied by both countries",
        "slope_zero_tolerance" => 1e-7, "daily_change_absolute_thresholds" => [1e-7, 0.01],
        "sources" => Dict(pairs(SIGN_SOURCES)),
        "locations" => [Dict("location" => row.location,
                             "temperature_opposite_and_eligible" => collect(row.slopes[1]),
                             "humidity_opposite_and_eligible" => collect(row.slopes[2]),
                             "change_above_1e_7_opposite_and_eligible" => collect(row.changes[1]),
                             "change_above_0_01_opposite_and_eligible" => collect(row.changes[2]))
                        for row in SIGN_COUNTS],
    )
    manifest = joinpath(dirname(Base.active_project()), "Manifest.toml")
    isfile(manifest) && (record["environment_manifest_sha256"] = bytes2hex(open(sha256, manifest)))
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "figure"))
        open(write_shared_response_sign_svg, joinpath(result, "figure.svg"), "w")
        open(write_shared_response_sign_caption, joinpath(result, "caption.md"), "w")
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 1 || error("usage: pilot_shared_response_sign_figure.jl NEW_OUTPUT_DIR")
    run_shared_response_sign_figure(only(ARGS))
end
