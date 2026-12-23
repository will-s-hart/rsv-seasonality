#!/usr/bin/env julia
# julia --startup-file=no --project=. scripts/pilot_country_dispersion_figure.jl NEW_OUTPUT_DIR
using Dates, Printf, SHA, TOML

const DISPERSION_LOCATIONS = (
    (name="Hokkaido", weeks=207),
    (name="Okinawa", weeks=207),
    (name="HHS Region 1", weeks=208),
    (name="HHS Region 5", weeks=208),
)
const DISPERSION_PANELS = (
    (; label="Refitted shared shape", gains=(47.22, 4.16, 0.11, -0.95), total=50.53, pr=550),
    (; label="Fixed shared shape", gains=(35.12, 9.27, 0.26, -0.71), total=43.93, pr=553),
    (; label="Refitted location-specific shapes", gains=(48.51, 9.75, 0.70, 0.15), total=59.11, pr=589),
)
const DISPERSION_PR_ROOT = "https://github.com/will-s-hart/rsv-seasonality/pull"
const DISPERSION_FIXED_SHAPE = 3.6173641885385144

function write_country_dispersion_svg(io)
    label(x, y, value; size=15, anchor="middle", weight=400, color="#1f2933") = println(io,
        """<text x="$x" y="$y" font-size="$size" text-anchor="$anchor" font-weight="$weight" fill="$color">$value</text>""")
    fmt_gain(gain) = replace(@sprintf("%+.2f", gain), "-" => "−")
    weeks = sum(location.weeks for location in DISPERSION_LOCATIONS)

    println(io, """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1078 490"
        width="1078" height="490" role="img" aria-labelledby="title description"
        font-family="DejaVu Sans, sans-serif" font-variant-numeric="tabular-nums">
        <title id="title">Training gain from freeing the Japan–US contrast</title>
        <desc id="description">Three panels show signed gains in training log likelihood
        by location under different Japan negative binomial shape treatments. In each
        panel the gain compares a free country contrast with equality on the same 830
        training weeks. Hokkaido contributes the largest gain under each treatment.</desc>
        <rect width="1078" height="490" fill="white"/>""")
    label(30, 43, "Training gain from freeing the Japan–US contrast"; size=26, anchor="start", weight=700)
    label(30, 72, "The same $weeks native surveillance weeks in 2013–2016";
          anchor="start", color="#465560")

    row_positions = (188, 242, 296, 350)
    for (y, location) in zip(row_positions, DISPERSION_LOCATIONS)
        label(30, y + 5, location.name; anchor="start")
    end

    label(587, 110, "Japan NB2 shape"; weight=700)
    println(io, """<path d="M 150 121 H 1024" stroke="#a8b4bf"/>""")
    for (left, panel) in zip((150, 448, 746), DISPERSION_PANELS)
        x(gain) = left + 23 + 4.15 * gain
        zero = x(0)
        center = left + 139
        label(center, 146, panel.label; weight=700)
        for tick in 0:10:50
            tick_x = x(tick)
            stroke = tick == 0 ? "#82939f" : "#e3e9ed"
            println(io, """<path d="M $tick_x 162 V 377" stroke="$stroke"/>""")
            label(tick_x, 398, tick; size=13, color="#465560")
        end
        for (y, location, gain) in zip(row_positions, DISPERSION_LOCATIONS, panel.gains)
            edge = x(gain)
            color = gain < 0 ? "#a34b1d" : "#12628a"
            println(io, """<rect x="$(min(edge, zero))" y="$(y - 9)" width="$(abs(edge - zero))"
                height="18" fill="$color"><title>$(location.name) · $(panel.label) · $(fmt_gain(gain)) log units</title></rect>""")
            label(max(edge, zero) + 7, y + 5, fmt_gain(gain); anchor="start", color)
        end
        label(center, 465, "Joint gain $(fmt_gain(panel.total))"; weight=700)
    end
    label(587, 429, "Training log-likelihood gain (free contrast minus equality)")
    println(io, "</svg>")
end

function write_country_dispersion_caption(io)
    sources = join(("[$(panel.label)]($DISPERSION_PR_ROOT/$(panel.pr))" for panel in DISPERSION_PANELS), " · ")
    weeks = sum(location.weeks for location in DISPERSION_LOCATIONS)
    println(io, """
        **Figure. Training likelihood gain for the fixed-feature country contrast under three treatments of Japan observation dispersion.** Each panel shows an empirical comparison on the same $weeks complete native surveillance weeks in 2013–2016. The equality fit shares the coefficient for the fixed joint temperature–specific-humidity feature. The free-contrast fit estimates one such coefficient per country. Both endpoints fit one shared temperature coefficient and one beta-binomial concentration shared by the US regions. The Japan sentinel-site-offset negative binomial (NB2) shape is estimated jointly across Hokkaido and Okinawa in each fit, held at $DISPERSION_FIXED_SHAPE from the refitted shared-shape equality fit, or estimated separately by location in each fit.

        Bars give the free-contrast minus equality log likelihood in each location within the indicated dispersion treatment. Negative values favour equality. The reported joint gains and the location gains are rounded separately. Hokkaido contributes the largest training gain in all three comparisons. The gains describe fit to the four surveillance histories for this feature. Predictive benefit and transmission mechanisms remain open. $sources
        """)
end

function run_country_dispersion_figure(output)
    destination = abspath(output)
    ispath(destination) && error("Choose a new output directory")
    started = now(UTC)
    root = dirname(@__DIR__)
    project = Base.active_project()
    record = Dict(
        "commit" => readchomp(`git -C $root rev-parse HEAD`),
        "uncommitted_changes" => !isempty(readchomp(`git -C $root --no-optional-locks status --porcelain`)),
        "julia" => string(VERSION), "script_sha256" => bytes2hex(open(sha256, @__FILE__)),
        "environment_project_sha256" => bytes2hex(open(sha256, project)),
        "started_at_utc" => started, "synthetic" => false, "training_only" => true,
        "training_bounds" => ["2013-01-01", "2016-12-31"], "variant" => "fixed_mixed",
        "comparison" => "free contrast minus equality within each Japan dispersion treatment",
        "japan_law" => "sentinel-site-offset NB2", "us_law" => "beta-binomial conditional on reported tests",
        "fixed_shared_japan_shape" => DISPERSION_FIXED_SHAPE, "refit" => false,
        "weeks_by_location" => Dict(location.name => location.weeks for location in DISPERSION_LOCATIONS),
        "panels" => [Dict("japan_shape" => panel.label, "source" => "$DISPERSION_PR_ROOT/$(panel.pr)")
                     for panel in DISPERSION_PANELS],
    )
    manifest = joinpath(dirname(project), "Manifest.toml")
    isfile(manifest) && (record["environment_sha256"] = bytes2hex(open(sha256, manifest)))
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "figure"))
        open(write_country_dispersion_svg, joinpath(result, "figure.svg"), "w")
        open(write_country_dispersion_caption, joinpath(result, "caption.md"), "w")
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 1 || error("usage: pilot_country_dispersion_figure.jl NEW_OUTPUT_DIR")
    run_country_dispersion_figure(only(ARGS))
end
