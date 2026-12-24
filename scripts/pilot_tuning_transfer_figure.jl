#!/usr/bin/env julia
# julia --startup-file=no --project=. scripts/pilot_tuning_transfer_figure.jl NEW_OUTPUT_DIR
using Dates, Printf, SHA, TOML

# Paired scores, rounded to two decimals in the published #452 table.
const TUNING_TRANSFER_SOURCE = "https://github.com/will-s-hart/rsv-seasonality/blob/ee3ab9f40ff614b8ecc7cd955d25e72bf0ac7f56/reports/2026-12-17_will_calibration_year_influence.md"
const TUNING_TRANSFER_SOURCE_SHA256 = "7c525d61a7164e671fe0ba450a1ec9a580742a60e351bf9b7e4d7a7d6903e11c"
const TUNING_TRANSFER_CONDITIONS = ("Blind", "All 2013–2016", "Omit 2013", "Omit 2014", "Omit 2015", "Omit 2016")
const TUNING_TRANSFER_PANELS = (
    (; country="Japan", observation="Sentinel-site NB2 reports", limits=(-150, 400), ticks=-100:100:400,
       targets=((name="Hokkaido", gains=(274.40, 334.59, 337.27, 324.54, 310.64, 359.74)),
                (name="Okinawa", gains=(-109.59, 141.26, 112.79, 137.30, 158.14, 159.11)))),
    (; country="US", observation="Beta-binomial PCR positivity", limits=(-25, 100), ticks=-25:25:100,
       targets=((name="HHS Region 1", gains=(-18.72, 15.26, 9.39, 15.45, 13.77, 22.21)),
                (name="HHS Region 5", gains=(88.15, 58.28, 71.33, 51.65, 53.36, 62.25)))),
)

function write_tuning_transfer_svg(io)
    label(x, y, value; size=15, weight=400, anchor="start", color="#192b36") = println(io,
        """<text x="$x" y="$y" font-size="$size" font-weight="$weight" text-anchor="$anchor" fill="$color">$value</text>""")
    minus_sign(value) = replace(string(value), "-" => "−")

    println(io, """<svg xmlns="http://www.w3.org/2000/svg" width="1000" height="638" viewBox="0 0 1000 638"
        role="img" aria-labelledby="title description" font-family="DejaVu Sans, sans-serif"
        font-variant-numeric="tabular-nums">
        <title id="title">Same-country transfer in 2017</title>
        <desc id="description">Paired log scores for linear weather minus harmonics on the same 52 native
        tuning weeks at each target. Japan and the US have separate horizontal scales. Linear weather leads
        in Hokkaido and HHS Region 5 under every calibration condition. In Okinawa and HHS Region 1,
        harmonics leads blind and linear weather leads after every calibration. Each omission point uses
        one of four overlapping calibration subsets.</desc>
        <rect width="1000" height="638" fill="white"/>""")
    label(30, 42, "Same-country transfer in 2017"; size=28, weight=700)
    label(30, 69, "2017 tuning data · 52 complete native weeks per target"; color="#465560")
    label(970, 69, "Different horizontal scales by country"; anchor="end", color="#465560")

    for heading_y in (143, 348), (index, condition) in enumerate(TUNING_TRANSFER_CONDITIONS)
        y = heading_y + 26 + 25 * (index - 1)
        label(30, y + 5, condition; size=14, weight=index == 2 ? 700 : 400)
    end

    for (left, panel) in zip((205, 620), TUNING_TRANSFER_PANELS)
        width = 320
        lower, upper = panel.limits
        x(value) = left + width * (value - lower) / (upper - lower)
        label(left, 106, panel.country; size=20, weight=700)
        label(left + width, 106, panel.observation; size=14, anchor="end", color="#465560")

        for (heading_y, target) in zip((143, 348), panel.targets)
            label(left, heading_y, target.name; size=17, weight=700)
            for tick in panel.ticks
                color = iszero(tick) ? "#74838d" : "#e2e9ed"
                dash = iszero(tick) ? "4 3" : "none"
                println(io, """<path d="M $(x(tick)) $(heading_y + 12) v 155" stroke="$color" stroke-dasharray="$dash"/>""")
            end
            for (index, (condition, gain)) in enumerate(zip(TUNING_TRANSFER_CONDITIONS, target.gains))
                y = heading_y + 26 + 25 * (index - 1)
                point = x(gain)
                value = minus_sign(@sprintf("%+.2f", gain))
                tooltip = "$(target.name) · $condition · $value log units"
                if index == 1
                    println(io, """<circle cx="$point" cy="$y" r="5" fill="white" stroke="#192b36"
                        stroke-width="1.7"><title>$tooltip</title></circle>""")
                elseif index == 2
                    println(io, """<path d="M $point $(y - 6) l 6 6 -6 6 -6 -6 Z" fill="#135c70">
                        <title>$tooltip</title></path>""")
                else
                    println(io, """<circle cx="$point" cy="$y" r="4.5" fill="#405969"><title>$tooltip</title></circle>""")
                end
                label(point + (gain < 0 ? -9 : 9), y + 5, value; size=13,
                      anchor=gain < 0 ? "end" : "start", weight=index == 2 ? 700 : 400)
            end
        end
        for tick in panel.ticks
            label(x(tick), 538, minus_sign(tick); size=13, anchor="middle", color="#465560")
        end
    end

    label(574, 568, "Paired log score (linear weather − harmonics)"; anchor="middle", weight=700)
    println(io, """<path d="M 30 586 H 970" stroke="#d8e0e5"/>""")
    label(30, 610, "Omissions use overlapping calibration subsets and the same 2017 tuning weeks.";
          size=14, color="#465560")
    println(io, "</svg>")
end

function write_tuning_transfer_caption(io)
    println(io, """
        **Supplementary figure. Same-country transfer in the 2017 tuning year.** Each dot or diamond shows the summed weekly log predictive score for zero-lag linear weather minus that for harmonics on the same 52 complete native weeks at that target. Positive values favour linear weather. The country panels have separate horizontal scales. Japan uses sentinel-site NB2 report counts and the US uses beta-binomial PCR positivity.

        Blind transfer uses each model’s uncalibrated target predictions. Full calibration estimates one multiplier per model from complete native target weeks in 2013–2016. Each omission drops every calibration week that touches the named calendar year, including weeks that cross a year boundary. Trajectories, each model's dispersion and the retained weather reference stay fixed. Calibration scales expected reports in Japan and positive-to-background PCR odds in the US. The four overlapping subsets describe sensitivity to the choice of calibration weeks on a shared tuning year. They provide no independent replicates or sampling intervals.

        Linear weather leads in Hokkaido and HHS Region 5 under all six conditions. In Okinawa and HHS Region 1 it trails harmonics blind and leads after full calibration and each omission. The positive difference in HHS Region 1 is a relative ranking. Both models score below their own blind predictions after every omission. The comparisons are conditional on the saved donor fits and each model's dispersion, and end at the 2017 tuning year. [Published empirical comparisons]($TUNING_TRANSFER_SOURCE)
        """)
end

function run_tuning_transfer_figure(output)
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
        "operation" => "render published 2017 tuning score comparisons", "refit" => false,
        "source_report" => TUNING_TRANSFER_SOURCE, "source_report_sha256" => TUNING_TRANSFER_SOURCE_SHA256,
        "score" => "sum of weekly linear weather minus harmonic log predictive scores",
        "tuning_bounds" => ["2017-01-01", "2017-12-31"], "tuning_weeks_per_target" => 52,
        "calibration_bounds" => ["2013-01-01", "2016-12-31"], "screen" => "baseline",
        "omitted_year_rule" => "Drop every complete native calibration week touching the named year.",
        "calibration" => "One target multiplier per model with trajectories, dispersion and weather reference fixed.",
        "assessed_models" => ["zero-lag linear weather", "harmonics"],
        "conditions" => collect(TUNING_TRANSFER_CONDITIONS),
        "panels" => [Dict(
            "country" => panel.country, "observation" => panel.observation,
            "horizontal_limits" => collect(panel.limits),
            "targets" => [Dict("name" => target.name, "paired_log_scores" => collect(target.gains))
                          for target in panel.targets],
        ) for panel in TUNING_TRANSFER_PANELS],
    )
    manifest = joinpath(dirname(project), "Manifest.toml")
    isfile(manifest) && (record["environment_sha256"] = bytes2hex(open(sha256, manifest)))
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "figure"))
        open(write_tuning_transfer_svg, joinpath(result, "figure.svg"), "w")
        open(write_tuning_transfer_caption, joinpath(result, "caption.md"), "w")
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 1 || error("usage: pilot_tuning_transfer_figure.jl NEW_OUTPUT_DIR")
    run_tuning_transfer_figure(only(ARGS))
end
