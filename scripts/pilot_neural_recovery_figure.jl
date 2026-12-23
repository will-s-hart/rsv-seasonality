#!/usr/bin/env julia
# From the repository root:
# julia --startup-file=no --project=. scripts/pilot_neural_recovery_figure.jl NEW_OUTPUT_DIR
using Dates, SHA, TOML

# Published aggregate counts from M3. One positive-control draw gives four
# location–draw comparisons. One null draw gives one four-setting grid.
const NEURAL_RECOVERY_PR_ROOT = "https://github.com/will-s-hart/rsv-seasonality/pull"
const NEURAL_RECOVERY_REPORTS = (
    positive_control="reports/2026-12-15_will_pilot_four_unit_recovery.md",
    null_grids="reports/2026-12-15_will_pilot_neural_promotion.md",
)
const NEURAL_RECOVERY_POSITIVE_CONTROL = (
    qualified_draws=9, locations_per_draw=4, score_wins=32, response_error_wins=36,
)
const NEURAL_RECOVERY_NULLS = (
    (; name="Harmonic null", complete_grids=10, any_location=2, both_countries=0,
       fully_converged_grids=7, fully_converged_both_countries=0),
    (; name="Japan reporting shift", complete_grids=10, any_location=6, both_countries=0,
       fully_converged_grids=7, fully_converged_both_countries=0),
)

function write_neural_recovery_svg(io)
    ink, muted = "#192b36", "#445561"
    recovery_color, null_color = "#23576d", "#8a482b"
    label(x, y, value; size=16, anchor="start", weight=400, color=ink) = println(io,
        """<text x="$x" y="$y" font-size="$size" text-anchor="$anchor" font-weight="$weight" fill="$color">$value</text>""")
    rect(x, y, width, height, color) = println(io,
        """<rect x="$x" y="$y" width="$width" height="$height" fill="$color"/>""")
    function count_bar(x, y, width, numerator, denominator, color)
        rect(x, y, width, 10, "#e5ebee")
        rect(x, y, width * numerator / denominator, 10, color)
        label(x + width, y - 9, "$numerator/$denominator"; anchor="end", weight=700, color)
    end

    println(io, """<svg xmlns="http://www.w3.org/2000/svg" width="960" height="350" viewBox="0 0 960 350"
        role="img" aria-labelledby="title description" font-family="DejaVu Sans, sans-serif"
        font-variant-numeric="tabular-nums">
        <title id="title">Shared neural fits in synthetic recovery and null tests</title>
        <desc id="description">A. At the fixed teacher setting, shared neural had the highest score in 32 of
        36 location–draw comparisons and the lowest centered response error in 36 of 36. B. Across
        four settings per draw, at least one location gained in 2 of 10 harmonic-null grids and 6 of
        10 Japan reporting-shift grids. A single setting gained in both countries in 0 of 10 grids
        in each scenario.</desc>""")
    rect(0, 0, 960, 350, "white")
    label(28, 41, "Shared neural fits in synthetic recovery and null tests"; size=27, weight=700)
    rect(28, 67, 360, 3, recovery_color)
    rect(417, 67, 515, 3, null_color)

    label(28, 99, "A  Neural positive control"; size=20, weight=700)
    label(28, 123, "Fixed teacher setting · 4 units, L2 = 0.1"; size=15, color=muted)
    positive = NEURAL_RECOVERY_POSITIVE_CONTROL
    comparisons = positive.qualified_draws * positive.locations_per_draw
    label(28, 145, "$(positive.qualified_draws) convergence-qualified draws × $(positive.locations_per_draw) locations";
          size=15, color=muted)
    label(28, 193, "Highest tuning log score")
    count_bar(28, 202, 360, positive.score_wins, comparisons, recovery_color)
    label(28, 252, "Lowest centered response error")
    count_bar(28, 261, 360, positive.response_error_wins, comparisons, recovery_color)

    label(417, 99, "B  Harmonic null tests"; size=20, weight=700)
    label(417, 123, "Four neural settings per draw · one grid per draw"; size=15, color=muted)
    label(417, 145, "Each gain compares with the better simple score"; size=15, color=muted)
    label(417, 200, "Gain in any location"; size=15)
    label(417, 250, "Gain in both countries"; size=15)
    label(417, 269, "at the same setting"; size=14, color=muted)
    for (x, scenario) in zip((632, 790), NEURAL_RECOVERY_NULLS)
        label(x, 175, scenario.name; size=12, weight=700)
        count_bar(x, 202, 142, scenario.any_location, scenario.complete_grids, null_color)
        count_bar(x, 261, 142, scenario.both_countries, scenario.complete_grids, null_color)
    end

    rect(28, 296, 904, 1, "#bcc8ce")
    label(28, 320, "Tuning scores use 52 complete 2017-equivalent weeks per location in each draw.";
          size=14, color=muted)
    println(io, "</svg>")
end

function write_neural_recovery_caption(io)
    println(io, """
        **Figure. Shared neural fits in synthetic recovery and null tests.** All plotted counts use published M3 synthetic results. The simple comparators are harmonics and zero-lag linear weather. Scores use the same 52 complete 2017-equivalent weeks per location within a draw.

        **A. Neural positive control.** The generating shared neural response and neural refits used four hidden units and L2 = 0.1. All three model fits met the maximum absolute gradient criterion of 10⁻⁴ in nine draws, yielding 36 location–draw comparisons across Hokkaido, Okinawa, and US HHS Regions 1 and 5. The shared neural model had the highest tuning log score in 32 comparisons and the lowest RMSE between fitted and generating log responses, centered within location over the training-weather days, in 36. The frozen recovery gate requires a strictly lower matched-draw median RMSE than each simple comparator at every location. This setting passed at all four locations. [Positive-control report]($NEURAL_RECOVERY_PR_ROOT/416)

        **B. Harmonic null tests.** Both nulls used harmonic forcing. The reporting-shift scenario also multiplied expected Japan reports by 1.5 starting in July 2016. Each draw returned both simple fits and four shared neural settings (2 or 4 units, L2 = 0.1 or 1). A gain means a strictly higher tuning score than the better simple model at a location. The first row counts grids with a gain at any location. The second requires a single neural setting to gain in at least one location in each country. Each scenario returned 10 grids. Among the seven per scenario in which all six fits met the gradient criterion, zero cleared the both-country criterion. These counts describe the simulated draws. The prospective false-promotion rate and sampling uncertainty remain undetermined. [Null report]($NEURAL_RECOVERY_PR_ROOT/413)

        The pilot freeze used the larger of zero and the best fully converged null statistic, yielding a prediction threshold of zero log units. The published empirical 2017 grid statistic (−2.556 log units) missed that threshold, so the freeze kept harmonics and zero-lag linear weather as the primary models. [Freeze decision](https://github.com/will-s-hart/rsv-seasonality/blob/main/notes/decisions.md#neural-promotion-and-setting)
        """)
end

function run_neural_recovery_figure(output)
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
        "operation" => "render published synthetic recovery and null counts",
        "synthetic" => true, "refit" => false,
        "sources" => Dict(
            String(name) => Dict("path" => path, "sha256" => bytes2hex(open(sha256, joinpath(root, path))))
            for (name, path) in pairs(NEURAL_RECOVERY_REPORTS)
        ),
        "positive_control_unit" => "location–draw comparison",
        "positive_control" => Dict(pairs(NEURAL_RECOVERY_POSITIVE_CONTROL)),
        "positive_control_hidden_units" => 4, "positive_control_l2" => 0.1,
        "null_unit" => "complete four-setting grid per draw",
        "null_hidden_units" => [2, 4], "null_l2" => [0.1, 1.0],
        "null_scenarios" => [Dict(pairs(scenario)) for scenario in NEURAL_RECOVERY_NULLS],
        "simple_comparators" => ["harmonics", "zero-lag linear weather"],
        "absolute_gradient_threshold" => 1e-4, "tuning_weeks_per_location_draw" => 52,
    )
    manifest = joinpath(dirname(project), "Manifest.toml")
    isfile(manifest) && (record["environment_manifest_sha256"] = bytes2hex(open(sha256, manifest)))
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "figure"))
        open(write_neural_recovery_svg, joinpath(result, "figure.svg"), "w")
        open(write_neural_recovery_caption, joinpath(result, "caption.md"), "w")
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 1 || error("usage: pilot_neural_recovery_figure.jl NEW_OUTPUT_DIR")
    run_neural_recovery_figure(only(ARGS))
end
