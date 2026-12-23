#!/usr/bin/env julia
# julia --startup-file=no --project=. scripts/pilot_tuning_dispersion_figure.jl NEW_OUTPUT_DIR
using Dates, Printf, SHA, TOML

const TUNING_DISPERSION_SOURCE = "reports/2026-12-18_will_temporal_constrained_dispersion.md"
const TUNING_DISPERSION_URL = "https://github.com/will-s-hart/rsv-seasonality/pull/455"
const TUNING_FIXED_FORECAST_URL = "https://github.com/will-s-hart/rsv-seasonality/pull/451"
const TUNING_DISPERSION_WEEKS = 52

# Published precision from the paired tuning scores in #455.
# Both gain tuples follow the order of the two training-estimated anchors.
const TUNING_DISPERSION_PANELS = (
    (; title="Japan · NB2 shape", law="sentinel-site-offset negative binomial (NB2)",
       anchors=(8.698, 3.719),
       locations=(
           (; name="Hokkaido", own=132.53, fixed=(-8.13, -3.27), refit=(-18.09, 4.79)),
           (; name="Okinawa", own=5.94, fixed=(-1.78, 1.68), refit=(-0.41, 1.48)),
       )),
    (; title="US · beta-binomial concentration", law="beta-binomial conditional on reported PCR tests",
       anchors=(175.474, 84.044),
       locations=(
           (; name="HHS Region 1", own=48.76, fixed=(13.83, 15.14), refit=(12.54, 10.97)),
           (; name="HHS Region 5", own=21.91, fixed=(16.45, 14.39), refit=(11.95, 8.30)),
       )),
)
const TUNING_DISPERSION_MODELS = ("Harmonics", "Linear weather")

function write_tuning_dispersion_svg(io)
    label(x, y, value; size=15, anchor="start", weight=400, color="#22313b") = println(io,
        """<text x="$x" y="$y" font-size="$size" text-anchor="$anchor" font-weight="$weight" fill="$color">$value</text>""")
    line(x1, y1, x2, y2; color="#d8e0e4", width=1) = println(io,
        """<path d="M $x1 $y1 L $x2 $y2" stroke="$color" stroke-width="$width"/>""")
    fixed_color = "#4b5966"
    refit_color = "#096474"
    fixed_mark(x, y) = println(io,
        """<circle cx="$x" cy="$y" r="4" fill="white" stroke="$fixed_color" stroke-width="1.7"/>""")
    refit_mark(x, y) = println(io,
        """<path d="M $x $(y - 5) l 5 5 -5 5 -5 -5 Z" fill="$refit_color"/>""")
    gain_text(gain) = replace(@sprintf("%+.2f", gain), "-" => "−")
    own_x(gain) = 198 + 1.63 * gain
    common_x(gain) = 810 + 8.75 * gain

    println(io, """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1040 730"
        width="1040" height="730" role="img" aria-labelledby="title description"
        font-family="DejaVu Sans, sans-serif" font-variant-numeric="tabular-nums">
        <title id="title">2017 tuning scores across dispersion treatments</title>
        <desc id="description">Japan and US panels show linear weather minus location-specific
        harmonics in total log predictive mass over 52 matched complete 2017 weeks per location.
        The left plots use each model's training-estimated dispersion. The right plots compare
        original forecasts and constrained refits at each model's training-estimated value
        of the Japan negative binomial shape or the US beta-binomial concentration.</desc>
        <rect width="1040" height="730" fill="white"/>""")
    label(30, 42, "2017 tuning scores across dispersion treatments"; size=27, weight=700)
    label(30, 69, "Linear weather minus location-specific harmonics · $TUNING_DISPERSION_WEEKS matched complete native weeks per location";
          color="#465560")

    label(312, 111, "Model-specific dispersion"; size=17, anchor="middle", weight=700)
    label(810, 111, "Common dispersion"; size=17, anchor="middle", weight=700)
    fixed_mark(610, 135)
    label(622, 140, "Original forecasts"; size=14, color=fixed_color)
    refit_mark(818, 135)
    label(830, 140, "Constrained refit"; size=14, color=refit_color)
    label(722, 164, "Harmonics higher"; size=13, anchor="middle", color="#465560")
    label(898, 164, "Linear weather higher"; size=13, anchor="middle", color="#465560")

    for (top, panel) in zip((177, 440), TUNING_DISPERSION_PANELS)
        line(30, top, 1010, top; color="#a8b4bf")
        label(30, top + 25, panel.title; size=17, weight=700)
        for (x_position, ticks) in ((own_x, (0, 50, 100, 140)), (common_x, -20:10:20))
            for tick in ticks
                x = x_position(tick)
                line(x, top + 41, x, top + 223; color=tick == 0 ? "#84949e" : "#e4e9ec")
                label(x, top + 241, replace(string(tick), "-" => "−"); size=13, anchor="middle")
            end
        end

        for (row, location) in zip((top + 82, top + 178), panel.locations)
            label(30, row + 5, location.name; weight=700)
            x = own_x(location.own)
            line(own_x(0), row, x, row; color=fixed_color, width=3)
            println(io, """<rect x="$(x - 3)" y="$(row - 3)" width="6" height="6" fill="$fixed_color"/>""")
            label(x, row - 9, gain_text(location.own); size=13, anchor="middle", weight=700)
            for (y, model, anchor, fixed, refit) in zip((row - 23, row + 23), TUNING_DISPERSION_MODELS,
                                                       panel.anchors, location.fixed, location.refit)
                label(473, y + 5, "$model · $(@sprintf("%.3f", anchor))"; size=13)
                # Offset marks vertically so close scores stay individually visible.
                fixed_x, refit_x = common_x(fixed), common_x(refit)
                line(fixed_x, y - 4, refit_x, y + 4; color="#92a2aa", width=1.4)
                fixed_mark(fixed_x, y - 4)
                refit_mark(refit_x, y + 4)
                label(fixed_x, y - 12, gain_text(fixed); size=12, anchor="middle", color=fixed_color)
                label(refit_x, y + 19, gain_text(refit); size=12, anchor="middle", color=refit_color)
            end
        end
    end
    line(456, 195, 456, 688)
    label(520, 713, "Difference in total log predictive mass (log units)"; anchor="middle", size=14)
    println(io, "</svg>")
end

function write_tuning_dispersion_caption(io)
    println(io, """
        **Supplementary figure. Sensitivity of the 2017 tuning comparison to observation dispersion.** Each point is linear weather minus location-specific harmonics in total log predictive mass over the same $TUNING_DISPERSION_WEEKS matched complete native surveillance weeks at that location. Positive differences favour linear weather. Separate horizontal scales show the model-specific comparisons and the common-dispersion comparisons. Japan uses a sentinel-site offset with a negative binomial (NB2) observation law. The US uses a beta-binomial law for positive PCR tests conditional on the reported tests.

        The model-specific comparison uses each model's own dispersion estimated on 2013–2016. The labels in each panel identify those same two estimates used as common dispersion values. The original forecasts keep their trained means in Japan and PCR positivity probabilities in the US, with both forecasts scored at the labelled common value. At the same value, the constrained comparison pairs the original fit that supplied the dispersion with the other model refitted on 2013–2016 at that fixed value. Dispersion for the other observation family remains estimated.

        Hokkaido's constrained comparison favours harmonics at the higher NB2 shape and linear weather at the lower shape. Linear weather retains a positive score difference in both US regions at both concentrations. These empirical differences describe predictive rankings for the reported fits in one tuning year. Causal effects of weather are outside the scope of the comparison. [Paired comparison]($TUNING_DISPERSION_URL) · [Original forecasts]($TUNING_FIXED_FORECAST_URL)
        """)
end

function run_tuning_dispersion_figure(output)
    destination = abspath(output)
    ispath(destination) && error("Choose a new output directory")
    started = now(UTC)
    root = dirname(@__DIR__)
    project = Base.active_project()
    record = Dict{String,Any}(
        "commit" => readchomp(`git -C $root rev-parse HEAD`),
        "uncommitted_changes" => !isempty(readchomp(`git -C $root --no-optional-locks status --porcelain`)),
        "julia" => string(VERSION), "script_sha256" => bytes2hex(open(sha256, @__FILE__)),
        "environment_project_sha256" => bytes2hex(open(sha256, project)),
        "started_at_utc" => started, "synthetic" => false,
        "operation" => "render published tuning comparisons", "refit" => false, "score" => false,
        "training_years" => [2013, 2014, 2015, 2016], "tuning_year" => 2017,
        "matched_complete_native_weeks_per_location" => TUNING_DISPERSION_WEEKS,
        "score_difference" => "linear weather minus location-specific harmonics total log predictive mass",
        "source_report" => TUNING_DISPERSION_SOURCE,
        "source_report_sha256" => bytes2hex(open(sha256, joinpath(root, TUNING_DISPERSION_SOURCE))),
        "source_pr" => TUNING_DISPERSION_URL, "fixed_forecast_pr" => TUNING_FIXED_FORECAST_URL,
        "common_dispersion_anchor_order" => collect(TUNING_DISPERSION_MODELS),
        "panels" => [Dict(
            "observation_law" => panel.law, "anchors" => collect(panel.anchors),
            "locations" => [Dict("name" => location.name, "model_specific_gain" => location.own,
                                 "fixed_forecast_gains" => collect(location.fixed),
                                 "constrained_refit_gains" => collect(location.refit))
                            for location in panel.locations],
        ) for panel in TUNING_DISPERSION_PANELS],
    )
    manifest = joinpath(dirname(project), "Manifest.toml")
    isfile(manifest) && (record["environment_sha256"] = bytes2hex(open(sha256, manifest)))
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "figure"))
        open(write_tuning_dispersion_svg, joinpath(result, "figure.svg"), "w")
        open(write_tuning_dispersion_caption, joinpath(result, "caption.md"), "w")
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 1 || error("usage: pilot_tuning_dispersion_figure.jl NEW_OUTPUT_DIR")
    run_tuning_dispersion_figure(only(ARGS))
end
