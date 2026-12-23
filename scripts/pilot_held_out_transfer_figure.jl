#!/usr/bin/env julia
# julia --startup-file=no --project=. scripts/pilot_held_out_transfer_figure.jl NEW_OUTPUT_DIR
using Dates, Printf, SHA, TOML

const HELD_OUT_TRANSFER_REPORT = "reports/2026-12-22_will_m5_held_out_evaluation.md"
const HELD_OUT_TRANSFER_PR = "https://github.com/will-s-hart/rsv-seasonality/pull/600"
const HELD_OUT_TRANSFER_MODES = ("Blind", "Calibrated")
const HELD_OUT_TRANSFER_PANELS = (
    (; country="Japan", law="Sentinel-site NB2 reports", left=32,
       limits=(-1450, 1750), ticks=-1000:500:1500, targets=("Hokkaido", "Okinawa")),
    (; country="US", law="Beta-binomial PCR positives", left=544,
       limits=(-155, 440), ticks=-100:100:400, targets=("HHS Region 1", "HHS Region 5")),
)

function read_held_out_transfer(report)
    lines = split(report, '\n')
    section = findfirst(==("## Same-country transfer"), lines)
    isnothing(section) && error("Missing same-country transfer section in $HELD_OUT_TRANSFER_REPORT")
    table_header = "| Target | Period | Weeks | Exposure | Harmonics | Linear weather | Linear minus harmonics |"
    targets = Set(target for panel in HELD_OUT_TRANSFER_PANELS for target in panel.targets)
    modes = map(HELD_OUT_TRANSFER_MODES) do mode
        heading = findnext(==("### $mode"), lines, section + 1)
        isnothing(heading) && error("Missing $mode transfer table")
        table = findnext(!isempty, lines, heading + 1)
        !isnothing(table) && lines[table] == table_header || error("Unexpected $mode table header")
        body = Iterators.takewhile(line -> startswith(line, '|'), lines[table + 2:end])
        rows = Dict()
        for line in body
            target, period, weeks, _, harmonics, linear, difference =
                strip.(split(line, '|'; keepempty=false))
            period == "All" || continue
            haskey(rows, target) && error("Duplicate $mode total for $target")
            # The report rounds each column separately. Take the published difference as printed.
            rows[target] = (; weeks=parse(Int, weeks), harmonics=parse(Float64, harmonics),
                            linear=parse(Float64, linear), difference=parse(Float64, difference))
        end
        Set(keys(rows)) == targets || error("Unexpected $mode transfer targets")
        return rows
    end
    blind, calibrated = modes
    return Dict(target => (; blind=blind[target], calibrated=calibrated[target],
                           weeks=matched_transfer_weeks(target, blind[target], calibrated[target]))
                for target in targets)
end

function matched_transfer_weeks(target, blind, calibrated)
    blind.weeks == calibrated.weeks && blind.weeks > 0 ||
        error("Expected matching positive week counts for $target")
    return blind.weeks
end

signed_transfer_score(value) = replace(@sprintf("%+.2f", value), "-" => "−")

function write_held_out_transfer_svg(io, scores)
    label(x, y, value; size=15, anchor="start", weight=400, color="#192b36") = println(io,
        """<text x="$x" y="$y" font-size="$size" font-weight="$weight" text-anchor="$anchor" fill="$color">$value</text>""")

    println(io, """<svg xmlns="http://www.w3.org/2000/svg" width="1040" height="446" viewBox="0 0 1040 446"
        role="img" aria-labelledby="title description" font-family="DejaVu Sans, sans-serif"
        font-variant-numeric="tabular-nums">
        <title id="title">Same-country transfer in 2018–2019</title>
        <desc id="description">Two-year sums of weekly log predictive scores for linear weather minus
        harmonics on matched native weeks. Positive values favor linear weather. The Japan and US panels
        have different horizontal scales.""")
    for panel in HELD_OUT_TRANSFER_PANELS, target in panel.targets
        row = scores[target]
        println(io, """In $target, the blind difference was $(signed_transfer_score(row.blind.difference))
            and the calibrated difference was $(signed_transfer_score(row.calibrated.difference))
            over $(row.weeks) matched weeks.""")
    end
    println(io, """The preferred model changes in Okinawa and HHS Region 1. Both models score lower
        after calibration in Region 1. Cross-country scores are unavailable in both directions.</desc>
        <rect width="1040" height="446" fill="white"/>""")

    label(32, 43, "Same-country transfer in 2018–2019"; size=28, weight=700)
    label(32, 70, "Each target uses one donor from the same country"; color="#465560")
    label(1008, 70, "Different horizontal scales by country"; anchor="end", color="#465560")
    println(io, """<path d="M 520 100 V 369 M 32 406 H 1008" fill="none" stroke="#d8e0e5"/>""")

    for panel in HELD_OUT_TRANSFER_PANELS
        left = panel.left
        lower, upper = panel.limits
        x(value) = left + 100 + 364 * (value - lower) / (upper - lower)
        label(left, 117, panel.country; size=20, weight=700)
        label(left + 464, 117, panel.law; size=14, anchor="end", color="#465560")

        for (heading_y, target) in zip((155, 256), panel.targets)
            row = scores[target]
            label(left, heading_y, target; size=17, weight=700)
            label(left + 464, heading_y, "$(row.weeks) matched weeks"; size=14, anchor="end", color="#465560")
            for tick in panel.ticks
                color = iszero(tick) ? "#74838d" : "#dfe7eb"
                dash = iszero(tick) ? "4 3" : "none"
                println(io, """<path d="M $(x(tick)) $(heading_y + 10) v 59" stroke="$color" stroke-dasharray="$dash"/>""")
            end
            for (index, (mode, score)) in enumerate(zip(HELD_OUT_TRANSFER_MODES, (row.blind, row.calibrated)))
                y = heading_y + 24 + 26 * (index - 1)
                gain = score.difference
                point = x(gain)
                label(left, y + 5, mode; size=14, weight=index == 2 ? 700 : 400)
                if index == 1
                    println(io, """<circle cx="$point" cy="$y" r="5" fill="white" stroke="#192b36" stroke-width="1.7"/>""")
                else
                    println(io, """<path d="M $point $(y - 6) l 6 6 -6 6 -6 -6 Z" fill="#135c70"/>""")
                end
                label(point + (gain < 0 ? -10 : 10), y + 5, signed_transfer_score(gain); size=14,
                      anchor=gain < 0 ? "end" : "start", weight=index == 2 ? 700 : 400)
            end
        end
        for tick in panel.ticks
            label(x(tick), 349, replace(string(tick), "-" => "−"); size=13, anchor="middle", color="#465560")
        end
    end

    label(520, 383, "Two-year log score difference (linear weather − harmonics)"; anchor="middle", weight=700)
    label(32, 430, "Positive values favor linear weather. Cross-country scores are unavailable in both directions.";
          size=14, color="#465560")
    println(io, "</svg>")
end

function write_held_out_transfer_caption(io, scores)
    region1 = scores["HHS Region 1"]
    println(io, """
        **Supplementary figure. Same-country transfer in the 2018–2019 hold-out.** Each mark is the sum of weekly log predictive scores for zero-lag linear weather minus that for harmonics on matched complete native weeks. Positive values favor linear weather. The Japanese folds use a site-offset negative binomial (NB2) model for sentinel reports on 104 weeks per target. The US folds use a beta-binomial model for PCR positives conditional on reported tests on 103 weeks per target. Each country has its own horizontal scale.

        Each fold excludes the target outcomes from the donor fits. The blind predictions inherit same-country donor parameters. Calibration estimates one multiplier per target and model from complete target weeks in 2013–2016, scaling expected reports in Japan or PCR odds in the US, with dynamics, opening states and dispersion fixed.

        Linear weather led in Hokkaido and HHS Region 5 in both modes. In Okinawa and HHS Region 1, harmonics led blind and linear weather led after calibration. In Region 1, the relative ranking improved for linear weather even though both calibrated models scored worse individually than their own blind predictions. The published linear score fell from $(signed_transfer_score(region1.blind.linear)) to $(signed_transfer_score(region1.calibrated.linear)), and the harmonic score fell from $(signed_transfer_score(region1.blind.harmonics)) to $(signed_transfer_score(region1.calibrated.harmonics)). The comparisons are conditional on the four pilot targets, their donor fits and the frozen observation laws. Both cross-country directions were unavailable under the freeze. [Published empirical scores]($HELD_OUT_TRANSFER_PR)
        """)
end

function run_held_out_transfer_figure(output)
    destination = abspath(output)
    ispath(destination) && error("Choose a new output directory")
    started = now(UTC)
    root = dirname(@__DIR__)
    project = Base.active_project()
    digest(path) = bytes2hex(open(sha256, path))
    source = read(joinpath(root, HELD_OUT_TRANSFER_REPORT), String)
    scores = read_held_out_transfer(source)
    record = Dict(
        "commit" => readchomp(`git -C $root rev-parse HEAD`),
        "uncommitted_changes" => !isempty(readchomp(`git -C $root --no-optional-locks status --porcelain`)),
        "julia" => string(VERSION), "script_sha256" => digest(@__FILE__),
        "environment_project_sha256" => digest(project),
        "started_at_utc" => started, "synthetic" => false, "refit" => false, "rescore" => false,
        "operation" => "render published 2018–2019 same-country transfer scores",
        "source_pr" => HELD_OUT_TRANSFER_PR, "source_report" => HELD_OUT_TRANSFER_REPORT,
        "source_report_sha256" => bytes2hex(sha256(source)),
        "evaluation_years" => [2018, 2019], "training_and_calibration_years" => [2013, 2014, 2015, 2016],
        "screen" => "baseline", "lag_days" => 0, "variants" => ["harmonics", "linear weather"],
        "contrast" => "Linear weather minus harmonics, summed over matched complete native weeks",
        "calibration" => "One target multiplier per model; scale expected reports in Japan or PCR odds in the US.",
        "cross_country" => "unavailable in both directions",
        "panels" => [Dict(
            "country" => panel.country, "observation_law" => panel.law,
            "horizontal_limits" => collect(panel.limits),
            "targets" => [Dict("target" => target, "matched_weeks" => scores[target].weeks,
                               "blind_difference" => scores[target].blind.difference,
                               "calibrated_difference" => scores[target].calibrated.difference)
                          for target in panel.targets],
        ) for panel in HELD_OUT_TRANSFER_PANELS],
    )
    manifest = joinpath(dirname(project), "Manifest.toml")
    isfile(manifest) && (record["environment_manifest_sha256"] = digest(manifest))
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "figure"))
        open(io -> write_held_out_transfer_svg(io, scores), joinpath(result, "figure.svg"), "w")
        open(io -> write_held_out_transfer_caption(io, scores), joinpath(result, "caption.md"), "w")
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 1 ||
        error("usage: julia --startup-file=no --project=. scripts/pilot_held_out_transfer_figure.jl NEW_OUTPUT_DIR")
    run_held_out_transfer_figure(only(ARGS))
end
