#!/usr/bin/env julia
# julia --startup-file=no --project=. scripts/pilot_evaluation_design_figure.jl NEW_OUTPUT_DIR
using Dates, SHA, TOML

const EVALUATION_DESIGN_SOURCES = (
    decisions="notes/decisions.md",
    freeze="configs/frozen/README.md",
    predictions="data/pilots/m5-blind/README.md",
)
const EVALUATION_DESIGN_SOURCE_ROOT = "https://github.com/will-s-hart/rsv-seasonality/blob/main"

# Counts are the published prediction support in data/pilots/m5-blind/README.md.
# The paired donor assignments are from configs/frozen/README.md.
const EVALUATION_TEMPORAL_WEEKS = 414
const EVALUATION_TRANSFER_FOLDS = (
    (; target="Hokkaido", donor="Okinawa", calibration_weeks=207, evaluation_weeks=104),
    (; target="Okinawa", donor="Hokkaido", calibration_weeks=207, evaluation_weeks=104),
    (; target="HHS Region 1", donor="HHS Region 5", calibration_weeks=208, evaluation_weeks=103),
    (; target="HHS Region 5", donor="HHS Region 1", calibration_weeks=208, evaluation_weeks=103),
)

function write_evaluation_design_svg(io)
    ink = "#182c3b"
    muted = "#465b69"
    navy = "#234b72"
    teal = "#1e6459"
    outline = "#d6e0e5"
    label(x, y, value; size=16, anchor="start", weight=400, color=ink) = println(io,
        """<text x="$x" y="$y" font-size="$size" text-anchor="$anchor" font-weight="$weight" fill="$color">$value</text>""")
    rect(x, y, width, height, fill; stroke="none") = println(io,
        """<rect x="$x" y="$y" width="$width" height="$height" fill="$fill" stroke="$stroke"/>""")
    rule(path; color=outline, thickness=1, dash="none") = println(io,
        """<path d="$path" fill="none" stroke="$color" stroke-width="$thickness" stroke-dasharray="$dash"/>""")

    println(io, """<svg xmlns="http://www.w3.org/2000/svg" width="950" height="584" viewBox="0 0 950 584"
        role="img" aria-labelledby="title description" font-family="DejaVu Sans, sans-serif"
        font-variant-numeric="tabular-nums">
        <title id="title">Frozen evaluation design for the four-location RSV pilot</title>
        <desc id="description">Fit in 2013–2016, tune in 2017 and evaluate in 2018–2019 on complete
        native reporting weeks. The temporal comparison fits all four locations and has 414 matched
        location-weeks. Each same-country transfer fold fits the three retained locations and takes
        target-local parameters from the one same-country donor. Hokkaido and Okinawa are paired
        and each has 104 evaluation weeks. HHS Regions 1 and 5 are paired and each has 103.
        The blind branch uses no target outcomes. The calibrated branch adjusts one reporting
        multiplier per model from 2013–2016 target outcomes. Both cross-country directions are
        unavailable in both modes.</desc>""")
    rect(0, 0, 950, 584, "white")
    label(30, 40, "Frozen evaluation design for the four-location RSV pilot"; size=27, weight=700)
    label(30, 67, "Seasonal harmonics and zero-lag linear weather"; color=muted)

    for (left, width, years, phase, fill, color) in (
        (30, 506, "2013–2016", "Fit", "#eaf1f7", navy),
        (540, 125, "2017", "Tune", "#edf1f3", muted),
        (669, 251, "2018–2019", "Evaluate", "#e6f2ef", teal),
    )
        rect(left, 88, width, 70, fill)
        rule("M $left 89 h $width"; color, thickness=2)
        mid = left + width / 2
        label(mid, 116, years; size=20, anchor="middle", weight=700, color)
        label(mid, 140, phase; anchor="middle", color)
    end
    label(30, 184, "Complete native reporting weeks with recorded counts and positive exposure"; color=muted)

    # Temporal evaluation and the separate decision on cross-country eligibility.
    rect(30, 211, 265, 227, "#f6f8fa"; stroke=outline)
    label(48, 246, "Temporal hold-out"; size=21, weight=700, color=navy)
    label(48, 276, "Fit all four locations")
    label(48, 299, "Evaluate all four locations")
    label(48, 353, EVALUATION_TEMPORAL_WEEKS; size=37, weight=700, color=navy)
    label(48, 378, "matched location-weeks"; size=15, color=muted)
    label(48, 414, "Primary comparison"; size=15, weight=700)

    rect(30, 451, 265, 105, "#f6f8fa"; stroke=outline)
    label(48, 480, "Cross-country transfer"; size=18, weight=700)
    label(48, 509, "Both directions unavailable"; size=15, color=muted)
    label(48, 532, "in both modes"; size=15, color=muted)

    # Each table row is a distinct fold, with the same support for both branches.
    rect(314, 211, 606, 345, "white"; stroke=outline)
    rect(314, 211, 606, 89, "#e6f2ef")
    label(334, 246, "Same-country transfer"; size=21, weight=700, color=teal)
    label(334, 272, "Hold out one target per fold. The shared fit uses all three")
    label(334, 292, "retained locations. The donor supplies target-local parameters.")

    label(334, 324, "Held-out target"; size=15, weight=700)
    label(523, 324, "Same-country donor"; size=15, weight=700)
    label(899, 324, "Matched weeks"; size=15, anchor="end", weight=700)
    rule("M 334 333 h 565")
    for (row, y) in zip(EVALUATION_TRANSFER_FOLDS, (355, 382, 409, 436))
        label(334, y, row.target)
        label(523, y, row.donor)
        label(899, y, row.evaluation_weeks; anchor="end", weight=700, color=teal)
    end
    rule("M 334 445 h 565")

    # Solid path keeps the blind prediction; dashed path adds calibration.
    rule("M 616 446 v 13 H 452 v 13"; color=teal, thickness=1.5)
    rule("M 616 459 H 741 v 13"; color=teal, thickness=1.5, dash="4 3")
    rect(334, 472, 236, 70, "#e6f2ef")
    rect(582, 472, 317, 70, "#f6f8fa"; stroke=outline)
    label(347, 495, "Blind"; weight=700, color=teal)
    label(347, 519, "No target reporting outcomes"; size=14)
    label(595, 495, "Optional calibration"; weight=700, color=teal)
    label(595, 515, "Fit one multiplier per model using"; size=14)
    label(595, 533, "2013–2016 target reporting outcomes"; size=14)
    println(io, "</svg>")
end

function write_evaluation_design_caption(io)
    sources = EVALUATION_DESIGN_SOURCES
    url(path) = "$EVALUATION_DESIGN_SOURCE_ROOT/$path"
    println(io, """
        **Figure. Frozen evaluation design for the four-location RSV pilot.** Seasonal harmonics and zero-lag linear weather are fitted on 2013–2016 outcomes, compared during 2017 tuning and evaluated in 2018–2019 with fixed parameters. The baseline screen uses complete native reporting weeks with recorded counts and positive exposure. The temporal hold-out fits and evaluates Hokkaido, Okinawa and US HHS Regions 1 and 5, with 414 matched evaluation location-weeks across the four locations.

        Each same-country fold holds out one target from fitting and tuning. All three retained locations contribute to the fit. The same-country donor supplies the target’s intercept, opening fractions, reporting scale and dispersion. Blind predictions use target weather, demography and outcome-free exposure. Optional calibration fits one reporting multiplier per model on target outcomes from 2013–2016 (207 complete weeks per Japan target, 208 per US target). It scales expected reports in Japan or PCR positivity odds in the US and keeps dynamics, opening states and dispersion fixed. Both modes are eligible for all four targets and use the same matched 2018–2019 weeks within each target. Both cross-country directions are unavailable in either mode because the freeze supplies no target observation rule for them.

        Counts describe the support of the published predictions. The release protocol requires both blind and eligible calibrated primary distributions to be pinned before evaluation outcomes are opened. [Pilot freeze and eligibility]($(url(sources.decisions))#pilot-freeze) · [Frozen fold settings]($(url(sources.freeze))) · [Prediction support and calibration eligibility]($(url(sources.predictions))) · [Release order]($(url(sources.decisions))#m5-production-on-wills-side-22-december-2026)
        """)
end

function run_evaluation_design_figure(output)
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
        "operation" => "render published evaluation design and prediction support",
        "held_out_outcomes_read" => false,
        "screen" => "baseline, complete native reporting weeks with recorded counts and positive exposure",
        "training_years" => [2013, 2016], "tuning_year" => 2017, "evaluation_years" => [2018, 2019],
        "models" => ["seasonal harmonics", "zero-lag linear weather"],
        "temporal_matched_location_weeks" => EVALUATION_TEMPORAL_WEEKS,
        "same_country_folds" => [
            Dict(string(key) => value for (key, value) in pairs(row)) for row in EVALUATION_TRANSFER_FOLDS
        ],
        "same_country_modes" => ["blind", "one reporting multiplier per target and model"],
        "cross_country_modes" => "unavailable in both directions",
        "source_sha256" => Dict(path => bytes2hex(open(sha256, joinpath(root, path)))
            for path in EVALUATION_DESIGN_SOURCES),
    )
    manifest = joinpath(dirname(project), "Manifest.toml")
    isfile(manifest) && (record["environment_manifest_sha256"] = bytes2hex(open(sha256, manifest)))
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "figure"))
        open(write_evaluation_design_svg, joinpath(result, "figure.svg"), "w")
        open(write_evaluation_design_caption, joinpath(result, "caption.md"), "w")
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 1 ||
        error("usage: julia --startup-file=no --project=. scripts/pilot_evaluation_design_figure.jl NEW_OUTPUT_DIR")
    run_evaluation_design_figure(only(ARGS))
end
