#!/usr/bin/env julia
using Dates, Printf, SHA, TOML

# Published to the precision used in the M6 results summary. Source PRs also
# report the separately rounded joint totals, which can differ from row sums.
const OMISSION_LOCATIONS = ("Hokkaido", "Okinawa", "HHS Region 1", "HHS Region 5")
const OMISSION_PANELS = (
    (; omitted="None (full panel)", weeks=830, gains=(47.22, 4.16, 0.11, -0.95),
       total=50.53, weight=0.15546, rms=0.03822, pr=550),
    (; omitted="Hokkaido", weeks=623, gains=(nothing, 23.96, -5.89, -7.51),
       total=10.56, weight=0.41683, rms=0.05847, pr=557),
    (; omitted="Okinawa", weeks=623, gains=(23.57, nothing, 0.52, 1.53),
       total=25.62, weight=0.08518, rms=0.02651, pr=562),
    (; omitted="HHS Region 1", weeks=622, gains=(41.12, 5.22, nothing, 5.12),
       total=51.45, weight=0.16651, rms=0.03931, pr=591),
    (; omitted="HHS Region 5", weeks=622, gains=(27.17, 4.98, 16.37, nothing),
       total=48.52, weight=0.17940, rms=0.04155, pr=591),
)
const OMISSION_PR_ROOT = "https://github.com/will-s-hart/rsv-seasonality/pull"

function omission_gain_fill(gain)
    isnothing(gain) && return "#f1f2f3"
    endpoint = gain < 0 ? (196, 103, 55) : (58, 126, 167)
    opacity = 0.62 * sqrt(min(abs(gain) / 50, 1))
    channels = round.(Int, 255 .+ opacity .* (endpoint .- 255))
    return @sprintf("#%02x%02x%02x", channels...)
end

function write_country_location_omission_svg(io)
    label(x, y, value; size=16, anchor="middle", weight=400, color="#1f2933") = println(io,
        """<text x="$x" y="$y" font-size="$size" text-anchor="$anchor" font-weight="$weight" fill="$color">$value</text>""")
    cell(x, y, width, height, color) = println(io,
        """<rect x="$x" y="$y" width="$width" height="$height" fill="$color"/>""")
    line(x1, x2, y) = println(io, """<path d="M $x1 $y H $x2" stroke="#a8b4bf"/>""")
    fmt_gain(gain) = isnothing(gain) ? "—" : replace(@sprintf("%+.2f", gain), "-" => "−")

    println(io, """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1152 470"
        width="1152" height="470" role="img" aria-labelledby="title description"
        font-family="DejaVu Sans, sans-serif" font-variant-numeric="tabular-nums">
        <title id="title">Fixed-feature Japan–US contrast by location omission</title>
        <desc id="description">Five rows compare the full training panel with each single-location
        omission. The table shows native week counts and changes in training log likelihood
        from freeing a country difference in a single joint feature. The fitted coefficient
        difference is positive on each panel's own weather support.</desc>
        <rect width="1152" height="470" fill="white"/>""")
    label(32, 43, "Fixed-feature Japan–US contrast by location omission"; size=26, anchor="start", weight=700)
    label(32, 72, "2013–2016 training fits"; anchor="start", color="#465560")

    location_xs = (333, 453, 573, 693)
    joint_x, weight_x, rms_x = 812, 948, 1066
    label(570, 117, "Training log-likelihood gain"; weight=700)
    label(1007, 117, "US minus Japan"; weight=700)
    line(277, 863, 128)
    line(895, 1118, 128)
    label(32, 153, "Location omitted"; anchor="start", weight=700)
    label(229, 145, "Native"; size=14, weight=700)
    label(229, 163, "weeks"; size=14, weight=700)
    for (x, name) in zip(location_xs, OMISSION_LOCATIONS)
        label(x, 153, name; size=14, weight=700)
    end
    label(joint_x, 153, "Joint"; size=14, weight=700)
    label(weight_x, 153, "Coefficient"; size=14, weight=700)
    label(rms_x, 145, "Signed"; size=14, weight=700)
    label(rms_x, 163, "daily RMS"; size=14, weight=700)

    for (index, panel) in enumerate(OMISSION_PANELS)
        y = 169 + 41 * (index - 1)
        panel_color = isodd(index) ? "#f6f8fa" : "#ffffff"
        cell(26, y, 1092, 37, panel_color)
        label(32, y + 24, panel.omitted; anchor="start", weight=index == 1 ? 700 : 400)
        label(229, y + 24, panel.weeks)
        for (x, gain) in zip(location_xs, panel.gains)
            cell(x - 56, y, 112, 37, omission_gain_fill(gain))
            label(x, y + 24, fmt_gain(gain))
        end
        label(joint_x, y + 24, fmt_gain(panel.total); weight=700)
        label(weight_x, y + 24, @sprintf("%+.5f", panel.weight))
        label(rms_x, y + 24, @sprintf("%+.5f", panel.rms))
    end

    cell(32, 391, 18, 16, omission_gain_fill(-12))
    label(57, 404, "Loss"; size=14, anchor="start")
    cell(115, 391, 18, 16, omission_gain_fill(30))
    label(140, 404, "Gain"; size=14, anchor="start")
    cell(197, 391, 18, 16, omission_gain_fill(nothing))
    label(222, 404, "Location omitted"; size=14, anchor="start")
    label(32, 438, "Each panel uses its own retained locations, weather scaling and contrast geometry.";
          size=14, anchor="start", color="#465560")
    println(io, "</svg>")
end

function write_country_location_omission_caption(io)
    sources = join(("[$name]($OMISSION_PR_ROOT/$pr)" for (name, pr) in
        (("Four-location fit", 550), ("Hokkaido omission", 557), ("Okinawa omission", 562),
         ("US region omissions", 591))), " · ")
    println(io, """
        **Figure. Location omissions in the fixed-feature country contrast.** The empirical comparison uses complete native surveillance weeks from 2013–2016. Each row compares two fits to the same retained weeks. The equality fit shares the joint temperature–specific-humidity coefficient. The unrestricted fit estimates one joint coefficient per country. Both fits estimate a shared temperature coefficient and refit reporting parameters, dispersions and other nuisance terms. Location cells give the unrestricted minus equality log likelihood. The joint column gives the reported pooled gain, with all entries rounded separately. A dash marks a location omitted from the pair of fits.

        The US-minus-Japan joint coefficient is positive in all five fits. Hokkaido contributes the largest gain whenever retained. When Hokkaido is omitted, Okinawa gains likelihood and both US regions lose likelihood. The signed daily RMS is the root-mean-square change in the daily log weather contribution after centering within location and minimizing over the common weights. Its sign follows the coefficient difference. Each panel recalculates the feature scaling and contrast geometry using its own retained training weather. Contrast magnitudes therefore describe different weather support. The comparison describes in-sample fits to these surveillance histories. Predictive benefit, sampling uncertainty and country-wide generalisation remain open. $sources
        """)
end

function run_country_location_omission_figure(output)
    destination = abspath(output)
    ispath(destination) && error("Choose a new output directory")
    started = now(UTC)
    root = dirname(@__DIR__)
    record = Dict(
        "commit" => readchomp(`git -C $root rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git -C $root --no-optional-locks status --porcelain --untracked-files=no`)),
        "julia" => string(VERSION), "script_sha256" => bytes2hex(open(sha256, @__FILE__)),
        "environment_project_sha256" => bytes2hex(open(sha256, Base.active_project())),
        "started_at_utc" => started, "synthetic" => false, "training_only" => true,
        "training_bounds" => ["2013-01-01", "2016-12-31"], "variant" => "fixed_mixed",
        "comparison" => "unrestricted minus equality", "refit" => false,
        "panels" => [Dict("omitted_location" => panel.omitted, "native_weeks" => panel.weeks,
                          "source" => "$OMISSION_PR_ROOT/$(panel.pr)") for panel in OMISSION_PANELS],
    )
    manifest = joinpath(dirname(Base.active_project()), "Manifest.toml")
    isfile(manifest) && (record["environment_sha256"] = bytes2hex(open(sha256, manifest)))
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "figure"))
        open(write_country_location_omission_svg, joinpath(result, "figure.svg"), "w")
        open(write_country_location_omission_caption, joinpath(result, "caption.md"), "w")
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 1 || error("usage: pilot_country_location_omission_figure.jl NEW_OUTPUT_DIR")
    run_country_location_omission_figure(only(ARGS))
end
