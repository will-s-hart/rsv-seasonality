#!/usr/bin/env julia
using Dates, Printf, SHA, TOML

const EARLIER_ORIGINS_REPORT = "reports/2026-12-18_will_earlier_temporal_common_dispersion.md"
const EARLIER_ORIGINS_PR = "https://github.com/will-s-hart/rsv-seasonality/pull/461"
const EARLIER_ORIGINS_LOCATIONS = ("Hokkaido", "Okinawa", "HHS Region 1", "HHS Region 5")
const EARLIER_ORIGINS_DISPERSIONS = ("Own dispersion", "Common harmonic dispersion", "Common linear dispersion")
const EARLIER_ORIGINS_COLUMNS = (
    (; year=2016, cutoff=2014, x=320, horizon="2nd forecast year"),
    (; year=2016, cutoff=2015, x=446, horizon="1st forecast year"),
    (; year=2017, cutoff=2014, x=591, horizon="3rd forecast year"),
    (; year=2017, cutoff=2015, x=717, horizon="2nd forecast year"),
    (; year=2015, cutoff=2014, x=868, horizon="1st forecast year"),
)

function read_earlier_origin_gains(report)
    lines = split(report, '\n')
    header = "| Fitted through | Score year | Location | Weeks | Own dispersion | Common harmonic dispersion | Common linear dispersion |"
    header_row = findfirst(==(header), lines)
    isnothing(header_row) && error("Missing paired gains table in $EARLIER_ORIGINS_REPORT")

    # Skip the Markdown header and divider, then keep only the body of this table.
    body = Iterators.takewhile(line -> startswith(line, '|'), lines[header_row + 2:end])
    rows = map(collect(body)) do line
        cutoff, year, location, weeks, own, harmonic, linear = strip.(split(line, '|'; keepempty=false))
        key = (parse(Int, year), parse(Int, cutoff), String(location))
        scores = map(value -> parse(Float64, value), (own, harmonic, linear))
        return key => (; weeks=parse(Int, weeks), scores)
    end
    gains = Dict(rows)
    expected = Set((column.year, column.cutoff, location)
                   for column in EARLIER_ORIGINS_COLUMNS for location in EARLIER_ORIGINS_LOCATIONS)
    length(rows) == length(expected) && Set(keys(gains)) == expected ||
        error("Expected the 20 published location, score year and training cutoff combinations")
    return gains
end

function write_earlier_temporal_origins_svg(io, gains)
    label(x, y, value; size=15, anchor="start", weight=400, color="#192d3b") = println(io,
        """<text x="$x" y="$y" font-size="$size" text-anchor="$anchor" font-weight="$weight" fill="$color">$value</text>""")
    box(x, y, width, height, fill) = println(io,
        """<rect x="$x" y="$y" width="$width" height="$height" rx="3" fill="$fill"/>""")
    linear_fill, harmonic_fill = "#d9edf3", "#f4e4d7"

    println(io, """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 952 692" width="952" height="692"
        role="img" aria-labelledby="title description" font-family="DejaVu Sans, sans-serif">
        <title id="title">Linear weather versus harmonics at earlier forecast origins</title>
        <desc id="description">Signed differences in the sum of weekly log predictive masses. The 2016 and
        2017 score years each pair fits trained through 2014 and through 2015. The 2015 scores are available
        only from the fit through 2014. Each location shows scores at model-specific dispersion, common
        harmonic dispersion and common linear dispersion. Positive values favor linear weather.</desc>
        <rect width="952" height="692" fill="white"/>""")
    label(32, 44, "Linear weather versus harmonics at earlier forecast origins"; size=24, weight=700)
    label(32, 73, "Log score difference (linear weather − harmonics)"; color="#526273")
    box(33, 92, 18, 15, linear_fill)
    label(60, 104, "Favors linear weather (+)"; size=13)
    box(249, 92, 18, 15, harmonic_fill)
    label(276, 104, "Favors harmonics (−)"; size=13)

    label(383, 147, "2016 scores"; size=16, anchor="middle", weight=700)
    label(654, 147, "2017 scores"; size=16, anchor="middle", weight=700)
    label(868, 147, "2015 · Unpaired"; size=16, anchor="middle", weight=700)
    for column in EARLIER_ORIGINS_COLUMNS
        label(column.x, 172, "Fit through $(column.cutoff)"; size=14, anchor="middle")
        label(column.x, 191, column.horizon; size=12, anchor="middle", color="#526273")
    end
    println(io, """<path d="M 32 205 H 925 M 516 132 V 667 M 793 132 V 667" fill="none" stroke="#d5dfe5"/>""")

    for (index, location) in enumerate(EARLIER_ORIGINS_LOCATIONS)
        top = 228 + 116 * (index - 1)
        label(32, top, location; size=16, weight=700)
        for (i, dispersion) in enumerate(EARLIER_ORIGINS_DISPERSIONS)
            y = top + 25 * i
            label(32, y, dispersion; size=14)
            for column in EARLIER_ORIGINS_COLUMNS
                row = gains[(column.year, column.cutoff, location)]
                score = row.scores[i]
                fill = iszero(score) ? "#eef2f5" : score > 0 ? linear_fill : harmonic_fill
                signed = replace(@sprintf("%+.2f", score), "-" => "−")
                println(io, """<g><title>$location, $(column.year), fit through $(column.cutoff),
                    $dispersion: $signed log units over $(row.weeks) matched weeks</title>""")
                box(column.x - 57, y - 17, 114, 22, fill)
                label(column.x, y, signed; size=14, anchor="middle", weight=700)
                println(io, "</g>")
            end
        end
    end
    println(io, "</svg>")
end

function write_earlier_temporal_origins_caption(io)
    println(io, """
        **Supplementary figure. Earlier temporal forecasts under model-specific and common observation dispersion.** Values sum the linear-weather minus harmonic weekly log predictive masses over matched complete native weeks within each location and score year. Fits trained from 2013 through either 2014 or 2015 are paired within the 2016 and 2017 score years. The 2015 score year is shown separately because only the through-2014 fits forecast it. There are 51 weeks per location in 2015, 51 per Japanese location and 52 per US region in 2016, and 52 per location in 2017.

        Japan uses site-offset negative binomial (NB2) case counts, and the US uses beta-binomial PCR positives conditional on tests. With own dispersion, each model uses its own training estimate. With common dispersion, the original forecasts are rescored at the NB2 shape or PCR concentration estimated by the harmonic or linear model at that same training cutoff. The rescoring keeps the original trajectories and fitted means or probabilities. The separate constrained-refit comparison allows those predictions to change. The scores here describe the two shorter training windows and their forecast years. The frozen held-out evaluation uses models trained through 2016. [Published earlier-origin comparison]($EARLIER_ORIGINS_PR) · [Constrained refits](https://github.com/will-s-hart/rsv-seasonality/pull/455) · [Pilot freeze](https://github.com/will-s-hart/rsv-seasonality/pull/411)
        """)
end

function run_earlier_temporal_origins_figure(output)
    destination = abspath(output)
    ispath(destination) && error("Choose a new output directory")
    started = now(UTC)
    root = dirname(@__DIR__)
    project = Base.active_project()
    digest(path) = bytes2hex(open(sha256, path))
    source = read(joinpath(root, EARLIER_ORIGINS_REPORT), String)
    gains = read_earlier_origin_gains(source)
    rows = map(sort!(collect(keys(gains)))) do key
        year, cutoff, location = key
        row = gains[key]
        return Dict("score_year" => year, "fitted_through" => cutoff, "location" => location,
                    "matched_weeks" => row.weeks, "linear_minus_harmonic" => collect(row.scores))
    end
    record = Dict(
        "commit" => readchomp(`git -C $root rev-parse HEAD`),
        "uncommitted_changes" => !isempty(readchomp(`git -C $root --no-optional-locks status --porcelain`)),
        "julia" => string(VERSION), "script_sha256" => digest(@__FILE__),
        "environment_project_sha256" => digest(project),
        "started_at_utc" => started, "synthetic" => false, "refit" => false, "rescore" => false,
        "source_pr" => EARLIER_ORIGINS_PR, "source_report" => EARLIER_ORIGINS_REPORT,
        "source_report_sha256" => bytes2hex(sha256(source)),
        "training_start" => "2013-01-01", "training_cutoffs" => ["2014-12-31", "2015-12-31"],
        "paired_score_years" => [2016, 2017], "unpaired_score_year" => 2015,
        "screen" => "baseline", "lag_days" => 0, "variants" => ["harmonics", "linear weather"],
        "japan_law" => "site-offset NB2", "us_law" => "beta-binomial PCR",
        "dispersion_order" => collect(EARLIER_ORIGINS_DISPERSIONS),
        "contrast" => "Linear weather minus harmonics, summed over matched complete native weeks",
        "rows" => rows,
    )
    manifest = joinpath(dirname(project), "Manifest.toml")
    isfile(manifest) && (record["environment_manifest_sha256"] = digest(manifest))
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "figure"))
        open(io -> write_earlier_temporal_origins_svg(io, gains), joinpath(result, "figure.svg"), "w")
        open(write_earlier_temporal_origins_caption, joinpath(result, "caption.md"), "w")
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 1 ||
        error("usage: julia --startup-file=no --project=. scripts/pilot_earlier_temporal_origins_figure.jl NEW_OUTPUT_DIR")
    run_earlier_temporal_origins_figure(only(ARGS))
end
