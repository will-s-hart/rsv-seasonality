#!/usr/bin/env julia
using Dates, Printf, SHA, TOML

# Transcribed from the empirical endpoint tables in #581 and #585. Keep each
# source's published precision and use the refitted-hidden-features row at zero.
const PAIR_PROFILE_PR_ROOT = "https://github.com/will-s-hart/rsv-seasonality/pull"
const PAIR_PROFILE_LOCATIONS = ("Hokkaido", "Okinawa", "HHS Region 1", "HHS Region 5")
const PAIR_PROFILE_PANELS = (
    (; pr=581, title="Pair chosen from fitted extrema", color="#23576d",
       selection="Highest and lowest saved log ratios among 59 eligible cells",
       direction="High − low", digits=3, gap=1.562, raw_loss=38.550,
       objective_increase=41.629, remaining_span=0.771,
       cells=((; name="High", temperature=(14, 16), humidity=(5, 6), days=(0, 10, 5, 7)),
              (; name="Low", temperature=(10, 12), humidity=(7, 8), days=(16, 0, 6, 8)))),
    (; pr=585, title="Pair chosen from weather alone", color="#8a482b",
       selection="Two separated cells among 7 with ≥10 days per location",
       direction="Warmer − cooler", digits=5, gap=-0.04714, raw_loss=0.44732,
       objective_increase=0.45166, remaining_span=1.61744,
       cells=((; name="Warmer", temperature=(22, 24), humidity=(14, 15), days=(15, 29, 12, 31)),
              (; name="Cooler", temperature=(18, 20), humidity=(10, 11), days=(22, 35, 18, 28)))),
)

function write_neural_pair_selection_svg(io)
    label(x, y, value; size=16, anchor="start", weight=400, color="#192b36") = println(io,
        """<text x="$x" y="$y" font-size="$size" text-anchor="$anchor" font-weight="$weight" fill="$color">$value</text>""")
    rect(x, y, width, height, color) = println(io,
        """<rect x="$x" y="$y" width="$width" height="$height" fill="$color"/>""")
    rule(x, y, width; color="#bcc8ce", thickness=1) = println(io,
        """<path d="M $x $y h $width" stroke="$color" stroke-width="$thickness"/>""")
    interval(bounds) = "[$(first(bounds)), $(last(bounds)))"

    println(io, """<svg xmlns="http://www.w3.org/2000/svg" width="960" height="504" viewBox="0 0 960 504"
        role="img" aria-labelledby="title description" font-family="DejaVu Sans, sans-serif"
        font-variant-numeric="tabular-nums">
        <title id="title">Pair selection in the Japan–US weather contrast</title>
        <desc id="description">Two panels use the same saved country-mixed neural training fit.
        Panel A selects its highest and lowest cell log ratios. Panel B selects cells using training
        weather coverage. Both show selected cell ranges and weather-day counts, the signed saved gap,
        the cost of setting the gap to zero with hidden features refitted, and the remaining span
        of log ratios across the same 59 cells.</desc>""")
    rect(0, 0, 960, 504, "white")
    label(28, 39, "Pair selection in the Japan–US weather contrast"; size=27, weight=700)
    label(28, 66, "Same saved four-unit country-mixed neural fit · 830 training weeks, 2013–2016";
          color="#465560")
    println(io, """<path d="M 480 87 v 348" stroke="#dce3e7"/>""")

    for (left, letter, panel) in zip((28, 498), ("A", "B"), PAIR_PROFILE_PANELS)
        right = left + 434
        rule(left, 88, 434; color=panel.color, thickness=3)
        label(left, 117, letter; size=19, weight=700, color=panel.color)
        label(left + 28, 117, panel.title; size=19, weight=700)
        label(left, 141, panel.selection; size=14, color="#465560")

        label(left + 323, 168, "Training weather days"; size=14, anchor="middle", weight=700)
        rule(left + 209, 176, 225)
        columns = left .+ (0, 95, 162, 229, 299, 357, 412)
        headings = ("Cell", "T (°C)", "q (g/kg)", "Hokkaido", "Okinawa", "HHS 1", "HHS 5")
        for (index, (x, heading)) in enumerate(zip(columns, headings))
            label(x, 195, heading; size=12, anchor=index == 1 ? "start" : "middle", weight=700)
        end
        for (cell, y) in zip(panel.cells, (220, 244))
            values = (cell.name, interval(cell.temperature), interval(cell.humidity), cell.days...)
            for (index, (x, value)) in enumerate(zip(columns, values))
                label(x, y, value; size=15, anchor=index == 1 ? "start" : "middle")
            end
        end

        rect(left, 261, 434, 55, "#eef3f5")
        label(left + 12, 281, "Saved gap (log units)"; size=14, weight=700)
        label(left + 12, 301, panel.direction; size=15)
        gap = replace(@sprintf("%+.*f", panel.digits, panel.gap), "-" => "−")
        label(right - 12, 296, gap; size=22, anchor="end", weight=700, color=panel.color)

        label(left, 344, "Equality refit (gap = 0)"; weight=700)
        label(right, 344, "Hidden features refitted"; size=14, anchor="end", color="#465560")
        rule(left, 354, 434)
        metrics = (("Raw training log-likelihood loss", panel.raw_loss),
                   ("Penalized objective increase", panel.objective_increase),
                   ("Remaining span across 59 cells (log units)", panel.remaining_span))
        for ((name, value), y) in zip(metrics, (375, 401, 427))
            label(left, y, name)
            label(right, y, @sprintf("%.*f", panel.digits, value); anchor="end", weight=700)
        end
    end
    rule(28, 446, 904)
    label(28, 467, "Both costs are relative to the saved fit. Each refit’s span is its maximum minus minimum log ratio";
          size=14, color="#465560")
    label(28, 485, "across the same 59 cells with ≥10 training location-days per country."; size=14, color="#465560")
    println(io, "</svg>")
end

function write_neural_pair_selection_caption(io)
    println(io, """
        **Figure. Two pair selections for the Japan–US weather contrast.** Both panels use the same saved four-unit country-mixed neural fit to 830 complete native training weeks in 2013–2016. Each half-open cell spans 2 °C in temperature (T) and 1 g/kg in specific humidity (q). Cell counts give training weather days for Hokkaido, Okinawa, and US HHS Regions 1 and 5. The within-cell contrast is the log of the Japan-to-US weather multiplier ratio. Both responses are evaluated at the same observed temperature and humidity pairs, with equal total weight for each country’s weather. The common reference weather cancels in the between-cell difference.

        **A.** Among 59 cells with at least ten location-days per country, take the highest and lowest saved log ratios and subtract low from high. **B.** Among seven cells with at least ten days in every location, rank by descending minimum location count, then descending total count, then ascending temperature and humidity lower edges. Pair the first cell with the highest-ranked cell whose lower edges differ from it by at least 4 °C and 2 g/kg. Subtract cooler from warmer.

        Each equality refit holds its selected cells fixed and sets their log ratio difference to zero while re-estimating all four hidden units, the readout parameters allowed by the constraint, and the nuisance parameters. Raw loss is the saved minus refitted training log likelihood. The penalized objective increase adds the change in the L2 penalty, whose coefficients are 0.1 for hidden and shared-readout weights and 0.4 for country-deviation weights. The remaining span uses each refit’s own extrema across the same 59 originally eligible cells, so the extrema can move. The cost and span describe two distinct in-sample constraints conditional on their selected pairs, the four-location panel, and the penalized model. Sampling uncertainty, a general Japan–US contrast, and performance on independent data remain open. [Fitted extrema]($PAIR_PROFILE_PR_ROOT/581) · [Weather-only pair]($PAIR_PROFILE_PR_ROOT/585)
        """)
end

function run_neural_pair_selection_figure(output)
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
        "started_at_utc" => started, "synthetic" => false, "training_only" => true,
        "operation" => "render published training profile results", "refit" => false,
        "training_bounds" => ["2013-01-01", "2016-12-31"], "training_weeks" => 830,
        "variant" => "country_mixed_neural", "hidden_units" => 4, "lag_days" => 0,
        "locations" => collect(PAIR_PROFILE_LOCATIONS), "observation_screen" => "baseline",
        "observation_laws" => ["Japan site-offset NB2", "US beta-binomial PCR"],
        "source_fit" => "$PAIR_PROFILE_PR_ROOT/410", "cell_widths_c_g_kg" => [2, 1],
        "span_minimum_location_days_per_country" => 10, "span_eligible_cell_count" => 59,
        "l2_penalty" => 0.1, "deviation_l2_penalty" => 0.4,
        "panels" => [Dict(
            "source" => "$PAIR_PROFILE_PR_ROOT/$(panel.pr)", "selection" => panel.selection,
            "signed_gap_direction" => panel.direction, "saved_signed_gap" => panel.gap,
            "equality_target" => 0, "hidden_features_refitted" => true,
            "raw_training_log_likelihood_loss" => panel.raw_loss,
            "penalized_objective_increase" => panel.objective_increase,
            "remaining_span_log_units" => panel.remaining_span,
            "cells" => [Dict("name" => cell.name, "temperature_c" => collect(cell.temperature),
                             "specific_humidity_g_kg" => collect(cell.humidity),
                             "weather_days_in_location_order" => collect(cell.days)) for cell in panel.cells],
        ) for panel in PAIR_PROFILE_PANELS],
    )
    manifest = joinpath(dirname(project), "Manifest.toml")
    isfile(manifest) && (record["environment_sha256"] = bytes2hex(open(sha256, manifest)))
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "figure"))
        open(write_neural_pair_selection_svg, joinpath(result, "figure.svg"), "w")
        open(write_neural_pair_selection_caption, joinpath(result, "caption.md"), "w")
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 1 || error("usage: pilot_neural_pair_selection_figure.jl NEW_OUTPUT_DIR")
    run_neural_pair_selection_figure(only(ARGS))
end
