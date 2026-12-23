#!/usr/bin/env julia
using Dates, Printf, SHA, TOML

const GRID_SOURCE = "https://github.com/will-s-hart/rsv-seasonality/pull/408"
const RULE_SOURCE = "https://github.com/will-s-hart/rsv-seasonality/blob/main/notes/decisions.md#neural-promotion-and-setting"

# Published paired differences from the 2017 tuning grid, in log units.
const NEURAL_TUNING_GRID = (
    (; width=2, l2=0.1, japan=(-5.508, -68.545), us=(-23.138, -12.538)),
    (; width=2, l2=1.0, japan=(-28.425, -21.604), us=(-21.669, -7.253)),
    (; width=4, l2=0.1, japan=(62.606, -67.750), us=(-11.040, -2.556)),
    (; width=4, l2=1.0, japan=(14.424, -15.594), us=(-38.220, -2.619)),
)
const NEURAL_PROMOTION_FLOOR = 0.0

promotion_gain(setting) = min(maximum(setting.japan), maximum(setting.us))
signed_value(value) = replace(@sprintf("%+.3f", value), "-" => "−")

function write_neural_tuning_svg(io)
    ink = "#202c33"
    muted = "#4c5c64"
    grid = "#dce4e8"
    blue = "#126280"
    orange = "#a34b26"
    purple = "#68508d"
    label(x, y, value; size=15, weight=400, color=ink, anchor="start") =
        println(io, """<text x="$x" y="$y" fill="$color" font-size="$size" font-weight="$weight" text-anchor="$anchor">$value</text>""")
    line(x1, y1, x2, y2; color=grid, width=1, dash="none") =
        println(io, """<line x1="$x1" y1="$y1" x2="$x2" y2="$y2" stroke="$color" stroke-width="$width" stroke-dasharray="$dash"/>""")
    function mark(x, y, shape, color)
        if shape == :circle
            println(io, """<circle cx="$x" cy="$y" r="4.5" fill="$color"/>""")
        else
            println(io, """<rect x="$(x - 4)" y="$(y - 4)" width="8" height="8" fill="$color"/>""")
        end
    end

    println(io, """<svg xmlns="http://www.w3.org/2000/svg" width="1152" height="385" viewBox="0 0 1152 385"
         role="img" aria-labelledby="title description" font-family="DejaVu Sans,sans-serif"
         font-variant-numeric="tabular-nums">
      <title id="title">Shared neural tuning grid</title>
      <desc id="description">Paired 2017 log-score changes for four neural settings relative to linear weather.
      The four-unit setting with L2 0.1 improves on linear weather in Hokkaido and has the highest
      two-country statistic, minus 2.556, below the zero reference.</desc>
      <rect width="1152" height="385" fill="white"/>
      <rect x="24" y="217" width="1104" height="45" fill="#eff3f7"/>""")

    label(24, 37, "Shared neural tuning grid"; size=28, weight=700)
    label(24, 62, "Neural minus linear weather · log units on 52 matched 2017 weeks per location";
          color=muted)

    panels = (
        (; title="A   Japan", left=155, right=460, bounds=(-75, 75),
           ticks=(-60, -30, 0, 30, 60), names=("Hokkaido", "Okinawa"), field=:japan),
        (; title="B   United States", left=515, right=820, bounds=(-42, 4),
           ticks=(-40, -30, -20, -10, 0), names=("HHS Region 1", "HHS Region 5"), field=:us),
        (; title="C   Two-country statistic", left=872, right=1114, bounds=(-25, 4),
           ticks=(-25, -20, -15, -10, -5, 0), names=(), field=:joint),
    )
    row_centers = (143, 191, 239, 287)
    label(35, 112, "Units"; color=muted, weight=700)
    label(92, 112, "L2"; color=muted, weight=700)
    for (setting, y) in zip(NEURAL_TUNING_GRID, row_centers)
        label(52, y + 5, setting.width; anchor="middle", weight=700)
        label(108, y + 5, @sprintf("%.1f", setting.l2); anchor="middle")
    end

    for panel in panels
        lo, hi = panel.bounds
        x_at(value) = panel.left + (value - lo) / (hi - lo) * (panel.right - panel.left)
        label(panel.left, 90, panel.title; size=17, weight=700)
        if isempty(panel.names)
            label(panel.left, 112, "Smaller of the two country bests"; size=13, color=muted)
        else
            mark(panel.left + 5, 108, :circle, blue)
            label(panel.left + 16, 112, panel.names[1]; size=13, color=muted)
            mark(panel.left + 156, 108, :square, orange)
            label(panel.left + 167, 112, panel.names[2]; size=13, color=muted)
        end

        for tick in panel.ticks
            x = x_at(tick)
            line(x, 121, x, 315; color=tick == 0 ? muted : grid, dash=tick == 0 ? "4 4" : "none")
            label(x, 335, replace(string(tick), "-" => "−"); anchor="middle", size=13, color=muted)
        end
        line(panel.left, 315, panel.right, 315)

        for (setting, y) in zip(NEURAL_TUNING_GRID, row_centers)
            if panel.field == :joint
                value = promotion_gain(setting)
                x = x_at(value)
                mark(x, y, :circle, purple)
                left_of_point = x >= panel.left + 58
                label(x + (left_of_point ? -8 : 8), y + 4, signed_value(value);
                      anchor=left_of_point ? "end" : "start", size=12, weight=700, color=purple)
            else
                values = getproperty(setting, panel.field)
                for (value, offset, shape, color) in zip(values, (-9, 9), (:circle, :square), (blue, orange))
                    x = x_at(value)
                    mark(x, y + offset, shape, color)
                    left_of_point = value < 0 && x >= panel.left + 58
                    label(x + (left_of_point ? -8 : 8), y + offset + 4, signed_value(value);
                          anchor=left_of_point ? "end" : "start", size=12, color)
                end
            end
        end
    end
    label(24, 365, "The best setting (shaded) reached −2.556. Promotion required a strictly positive statistic.";
          color=muted, weight=700)
    println(io, "</svg>")
end

function write_neural_tuning_caption(io)
    println(io, """
        **Figure. Empirical tuning of the shared neural weather response.** The two widths and two L2 penalties were fitted on complete native 2013–2016 weeks across all four pilot locations. All selected endpoints met the maximum absolute gradient criterion of 10⁻⁴. Points in A and B show the paired change in summed weekly log predictive mass on 52 matched native 2017 weeks in each location. Zero-lag linear weather was the stronger of the two simple fits in every location. Japan scores use site-offset NB2 cases and US scores use beta-binomial PCR positives given reported tests. The panels have different axes.

        For each setting, C takes the higher gain within each country, then the smaller of the two country gains. The statistic uses the same network setting in both countries and makes no sum across countries. The four-unit, L2 0.1 setting maximized it at −2.556 log units. Hokkaido gained 62.606, and Region 5 had the smaller US loss of 2.556. The shaded setting missed the strictly positive threshold. The freeze also required a separate synthetic recovery criterion. Values describe one retrospective tuning year and the four tested settings. [Empirical score grid]($GRID_SOURCE) · [Frozen promotion rule]($RULE_SOURCE)
        """)
end

function run_neural_tuning_grid_figure(output)
    destination = abspath(output)
    ispath(destination) && error("Choose a new output directory")
    started = now(UTC)
    root = dirname(@__DIR__)
    project = Base.active_project()
    record = Dict{String,Any}(
        "commit" => readchomp(`git -C $root rev-parse HEAD`),
        "uncommitted_changes" => !isempty(readchomp(`git -C $root --no-optional-locks status --porcelain`)),
        "julia" => string(VERSION),
        "script_sha256" => bytes2hex(open(sha256, @__FILE__)),
        "environment_project_sha256" => bytes2hex(open(sha256, project)),
        "started_at_utc" => started,
        "synthetic" => false,
        "operation" => "render published empirical tuning scores",
        "training_years" => collect(2013:2016),
        "tuning_year" => 2017,
        "tuning_weeks_per_location" => 52,
        "weather_lag_days" => 0,
        "score_difference" => "shared neural minus linear weather",
        "promotion_floor" => NEURAL_PROMOTION_FLOOR,
        "source" => GRID_SOURCE,
        "promotion_rule_source" => RULE_SOURCE,
        "locations" => ["Hokkaido", "Okinawa", "HHS Region 1", "HHS Region 5"],
        "grid" => [Dict("units" => setting.width, "l2" => setting.l2,
                       "location_gains_log_units" => [setting.japan..., setting.us...],
                       "two_country_statistic" => promotion_gain(setting))
                   for setting in NEURAL_TUNING_GRID],
    )
    manifest = joinpath(dirname(project), "Manifest.toml")
    isfile(manifest) && (record["environment_sha256"] = bytes2hex(open(sha256, manifest)))

    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "figure"))
        open(write_neural_tuning_svg, joinpath(result, "figure.svg"), "w")
        open(write_neural_tuning_caption, joinpath(result, "caption.md"), "w")
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 1 || error("usage: pilot_neural_tuning_grid_figure.jl NEW_OUTPUT_DIR")
    run_neural_tuning_grid_figure(only(ARGS))
end
