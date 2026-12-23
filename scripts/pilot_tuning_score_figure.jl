#!/usr/bin/env julia
using Dates, Printf, SHA, TOML

const TUNING_SCORE_REPORT = "reports/2026-12-15_will_pilot_retained_fold_fits.md"
const TUNING_SCORE_DECISIONS = "notes/decisions.md"
const TUNING_SCORE_PR_ROOT = "https://github.com/will-s-hart/rsv-seasonality/pull"
const TUNING_SCORE_WEEKS = 52
const TUNING_SCORE_REFERENCE = 6.14

# Published precision from the all-locations row of the 24-start comparison in #412.
const TUNING_SCORE_PANELS = (
    (; country="Japan", law="Sentinel-site offset NB2", color="#23576d", ticks=0:50:150,
       locations=(("Hokkaido", 132.53), ("Okinawa", 5.94))),
    (; country="United States", law="Beta-binomial PCR", color="#8a482b", ticks=0:20:60,
       locations=(("HHS Region 1", 48.76), ("HHS Region 5", 21.91))),
)

function write_tuning_score_svg(io)
    label(x, y, value; size=16, anchor="start", weight=400, color="#192b36") = println(io,
        """<text x="$x" y="$y" font-size="$size" text-anchor="$anchor" font-weight="$weight" fill="$color">$value</text>""")
    line(x1, y1, x2, y2; color="#dce3e7", width=1, dash="none") = println(io,
        """<line x1="$x1" y1="$y1" x2="$x2" y2="$y2" stroke="$color" stroke-width="$width" stroke-dasharray="$dash"/>""")
    reference_color = "#596872"
    location_gains = [@sprintf("%+.2f in %s", gain, location)
                      for panel in TUNING_SCORE_PANELS for (location, gain) in panel.locations]
    gain_summary = join(location_gains, ", ", ", and ")

    println(io, """<svg xmlns="http://www.w3.org/2000/svg" width="940" height="323" viewBox="0 0 940 323"
        role="img" aria-labelledby="title description" font-family="DejaVu Sans, sans-serif"
        font-variant-numeric="tabular-nums">
        <title id="title">Linear weather gains on 2017 tuning weeks</title>
        <desc id="description">Signed gains in log score for zero-lag linear weather versus the selected harmonics
        on $TUNING_SCORE_WEEKS matched weeks per location. The gains in log units were $gain_summary.
        Separate Japan and US axes use different ranges.
        A dashed line at $TUNING_SCORE_REFERENCE marks the descriptive reference on each axis.
        Okinawa is just below the reference. Hokkaido and both US regions exceed it.</desc>
        <rect width="940" height="323" fill="white"/>""")
    label(28, 40, "Linear weather gains on 2017 tuning weeks"; size=26, weight=700)
    label(28, 67, "$TUNING_SCORE_WEEKS matched native weeks per location · models fitted jointly in 2013–2016";
          color="#465560")
    line(477, 88, 477, 251)

    for (left, panel) in zip((28, 499), TUNING_SCORE_PANELS)
        start = left + 112
        position(value) = start + 278 * value / last(panel.ticks)
        label(left, 106, panel.country; size=19, weight=700)
        label(left, 129, panel.law; size=14, color="#465560")
        for tick in panel.ticks
            x = position(tick)
            line(x, 145, x, 229; color=tick == 0 ? "#9daab2" : "#dce3e7")
            label(x, 249, tick; size=14, anchor="middle", color="#465560")
        end
        line(start, 229, position(last(panel.ticks)), 229; color="#9daab2")
        reference = position(TUNING_SCORE_REFERENCE)
        line(reference, 145, reference, 229; color=reference_color, width=2, dash="4 4")
        for ((location, gain), y) in zip(panel.locations, (169, 207))
            x = position(gain)
            label(left, y + 5, location; size=15)
            line(start, y, x, y; color=panel.color, width=3)
            println(io, """<circle cx="$x" cy="$y" r="5" fill="$(panel.color)" stroke="white"/>""")
            label(x + 12, y + 5, @sprintf("%+.2f", gain); size=15, weight=700, color=panel.color)
            if gain < TUNING_SCORE_REFERENCE
                shortfall = @sprintf("%.2f below reference", TUNING_SCORE_REFERENCE - gain)
                label(x + 69, y + 5, shortfall; size=13, color="#465560")
            end
        end
    end

    label(470, 273, "Difference in summed log score (linear weather − harmonics)";
          anchor="middle", weight=700)
    line(298, 299, 326, 299; color=reference_color, width=2, dash="4 4")
    label(335, 304, "$TUNING_SCORE_REFERENCE-log-unit descriptive reference"; size=14, color="#465560")
    println(io, "</svg>")
end

function write_tuning_score_caption(io)
    println(io, """
        **Figure. 2017 tuning performance of the two simple RSV comparators.** Each point is the sum of weekly log predictive masses for zero-lag linear temperature and specific humidity minus the corresponding sum for location-specific annual and semiannual harmonics. The models were fitted jointly to the four pilot locations in 2013–2016 and scored with fixed parameters on the same $TUNING_SCORE_WEEKS complete native 2017 weeks within each location. The harmonic fit was selected on training likelihood from 24 starts. The observation model is negative-binomial (NB2) for Japanese case reports with a sentinel-site offset, and beta-binomial for US PCR positives conditional on test counts. Each observation scale has its own axis.

        The dashed line marks $TUNING_SCORE_REFERENCE log units per $TUNING_SCORE_WEEKS tuning weeks, the descriptive reference from the harmonic simulations used for local comparator preference. Linear weather scored higher at all four locations. Its gain in Okinawa was 0.20 log units below the reference, while Hokkaido and both US regions exceeded it. The figure describes tuning performance conditional on the selected fits. [Temporal comparison]($TUNING_SCORE_PR_ROOT/412) · [Reference simulations]($TUNING_SCORE_PR_ROOT/407)
        """)
end

function run_tuning_score_figure(output)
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
        "operation" => "render published tuning scores", "refit" => false, "rescore" => false,
        "training_bounds" => ["2013-01-01", "2016-12-31"], "tuning_year" => 2017,
        "matched_weeks_per_location" => TUNING_SCORE_WEEKS,
        "score" => "sum of weekly log predictive masses on matched complete native weeks",
        "variants" => ["linear", "no_climate"], "weather_lag_days" => 0,
        "harmonic_terms" => ["annual", "semiannual"], "observation_screen" => "baseline",
        "source_fit_seed" => 20261209, "source_linear_starts" => 8, "source_harmonic_starts" => 24,
        "reference_log_units" => TUNING_SCORE_REFERENCE, "reference_weeks" => TUNING_SCORE_WEEKS,
        "comparison_source" => "$TUNING_SCORE_PR_ROOT/412",
        "reference_source" => "$TUNING_SCORE_PR_ROOT/407",
        "source_sha256" => Dict(path => bytes2hex(open(sha256, joinpath(root, path)))
                                for path in (TUNING_SCORE_REPORT, TUNING_SCORE_DECISIONS)),
        "panels" => [Dict("country" => panel.country, "observation_law" => panel.law,
                          "axis_ticks_log_units" => collect(panel.ticks),
                          "linear_minus_harmonic" => Dict(panel.locations)) for panel in TUNING_SCORE_PANELS],
    )
    manifest = joinpath(dirname(project), "Manifest.toml")
    isfile(manifest) && (record["environment_manifest_sha256"] = bytes2hex(open(sha256, manifest)))
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "figure"))
        open(write_tuning_score_svg, joinpath(result, "figure.svg"), "w")
        open(write_tuning_score_caption, joinpath(result, "caption.md"), "w")
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 1 || error("usage: pilot_tuning_score_figure.jl NEW_OUTPUT_DIR")
    run_tuning_score_figure(only(ARGS))
end
