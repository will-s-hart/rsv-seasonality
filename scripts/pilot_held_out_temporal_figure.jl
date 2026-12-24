#!/usr/bin/env julia
using Dates, Printf, SHA, TOML

const TEMPORAL_FIGURE_REPORT = "reports/2026-12-22_will_m5_held_out_evaluation.md"
const TEMPORAL_FIGURE_DECISIONS = "notes/decisions.md"
const TEMPORAL_FIGURE_ADDENDUM = "freeze-addendum-20-december-2026"
const TEMPORAL_FIGURE_REPORT_PR = "https://github.com/will-s-hart/rsv-seasonality/pull/600"
const TEMPORAL_FIGURE_BENCHMARK = 6.14
const TEMPORAL_FIGURE_PANELS = (
    (; country="Japan", stream="NESID cases · site-offset NB2",
       locations=("Hokkaido", "Okinawa"), ticks=-40:40:200),
    (; country="United States", stream="NREVSS PCR positives · beta-binomial, conditional on tests",
       locations=("HHS Region 1", "HHS Region 5"), ticks=0:30:180),
)
const TEMPORAL_FIGURE_PERIODS = ("2018", "2019", "2018–2019")
const TEMPORAL_FIGURE_KEYS = [(location, period) for panel in TEMPORAL_FIGURE_PANELS
                              for location in panel.locations for period in TEMPORAL_FIGURE_PERIODS]

function read_held_out_temporal_gains(report)
    lines = split(report, '\n')
    section = findfirst(==("## Primary temporal fold"), lines)
    isnothing(section) && error("Missing primary temporal section in $TEMPORAL_FIGURE_REPORT")
    primary = collect(Iterators.takewhile(line -> !startswith(line, "## "), lines[section + 1:end]))
    header = "| Location | Period | Weeks | Exposure | Harmonics | Linear weather | D | B |"
    table = findfirst(==(header), primary)
    isnothing(table) && error("Missing primary temporal score table in $TEMPORAL_FIGURE_REPORT")
    rows = map(collect(Iterators.takewhile(line -> startswith(line, '|'), primary[table + 2:end]))) do line
        cells = strip.(split(line, '|'))
        location, period, weeks, _, _, _, difference, benchmark = cells[2:end-1]
        combined = period == "All"
        combined == !isempty(benchmark) || error("Expected a benchmark only for the combined period")
        key = (String(location), combined ? "2018–2019" : String(period))
        count = parse(Int, weeks)
        gain = parse(Float64, difference)
        reference = combined ? parse(Float64, benchmark) : nothing
        count > 0 && isfinite(gain) || error("Invalid temporal score row for $key")
        if combined
            expected = round(TEMPORAL_FIGURE_BENCHMARK * count / 52; digits=2)
            reference == expected || error("Unexpected week-scaled benchmark for $key")
        end
        return key => (; weeks=count, gain, benchmark=reference)
    end
    gains = Dict(rows)
    length(rows) == length(TEMPORAL_FIGURE_KEYS) && Set(keys(gains)) == Set(TEMPORAL_FIGURE_KEYS) ||
        error("Expected one published score per temporal location and period")
    for panel in TEMPORAL_FIGURE_PANELS, location in panel.locations
        annual_weeks = gains[(location, "2018")].weeks + gains[(location, "2019")].weeks
        annual_weeks == gains[(location, "2018–2019")].weeks ||
            error("Annual matched weeks do not sum to the combined count for $location")
    end
    return gains
end

signed_temporal_gain(value) = replace(@sprintf("%+.2f", value), "-" => "−")

function write_held_out_temporal_svg(io, gains)
    ink, muted, accent, reference_color = "#192d3b", "#48606e", "#116675", "#7b3c70"
    label(x, y, value; size=13, anchor="start", weight=400, color=ink) = println(io,
        """<text x="$x" y="$y" font-size="$size" text-anchor="$anchor" font-weight="$weight" fill="$color">$value</text>""")
    function reference_marker(x, y)
        println(io, """<path d="M $x $(y-4) l 4 4 -4 4 -4 -4 Z" fill="white"
            stroke="$reference_color" stroke-width="1.8"/>""")
    end
    println(io, """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 966 648" width="966" height="648"
        role="img" aria-labelledby="title description" font-family="DejaVu Sans, sans-serif">
        <title id="title">Held-out RSV log scores for linear weather and harmonics</title>
        <desc id="description">Retrospective evaluation of 2018 and 2019 with realized weather and recorded
        surveillance exposure. Each panel uses its own horizontal scale. Points give paired linear-weather
        minus harmonic log-score differences on matched weeks for each year and both years combined.
        Positive values favor linear weather. An outlined diamond marks the descriptive benchmark on
        each combined row. All combined gains are positive. Hokkaido and both US regions exceed
        their benchmarks. Okinawa favors harmonics in 2018 and linear weather in 2019.</desc>
        <rect width="966" height="648" fill="white"/>""")
    label(28, 39, "Held-out RSV log scores for linear weather and harmonics"; size=25, weight=700)
    label(28, 66, "Paired log score difference (linear weather − harmonics)"; size=15)
    label(28, 88, "Retrospective evaluation with realized weather and recorded exposure"; color=muted)
    println(io, """<path d="M 29 103 v 15" stroke="$ink" stroke-width="1.4"/>""")
    label(42, 115, "Equal log scores")
    reference_marker(186, 111)
    label(198, 115, "Descriptive benchmark B (combined period)")
    label(936, 115, "Positive differences favor linear weather"; anchor="end", color=muted)

    left, right = 276, 693
    for (i, panel) in enumerate(TEMPORAL_FIGURE_PANELS)
        top = 145 + 248 * (i - 1)
        low, high = extrema(panel.ticks)
        x(value) = left + (value - low) * (right - left) / (high - low)
        println(io, """<g aria-label="$(panel.country)">""")
        label(28, top + 17, panel.country; size=19, weight=700)
        label(28, top + 38, panel.stream; color=muted)
        label(772, top + 38, "Difference"; anchor="end", color=muted, weight=700)
        label(848, top + 38, "Weeks"; anchor="end", color=muted, weight=700)
        label(932, top + 38, "B"; anchor="end", color=reference_color, weight=700)

        for center in (top + 106, top + 191)
            println(io, """<rect x="140" y="$(center-11)" width="799" height="23" rx="4" fill="#eff5f6"/>""")
        end
        for tick in panel.ticks
            color, thickness = iszero(tick) ? (ink, 1.4) : ("#d9e3e9", 1)
            println(io, """<path d="M $(x(tick)) $(top+46) V $(top+205)" stroke="$color" stroke-width="$thickness"/>""")
            label(x(tick), top + 225, replace(string(tick), "-" => "−"); anchor="middle", color=muted)
        end
        println(io, """<path d="M 28 $(top+120) H 939" stroke="#d9e3e9"/>""")
        for (j, location) in enumerate(panel.locations)
            first_row = top + 58 + 85 * (j - 1)
            label(28, first_row + 5, location; weight=700)
            for (k, period) in enumerate(TEMPORAL_FIGURE_PERIODS)
                row = gains[(location, period)]
                y = first_row + 24 * (k - 1)
                combined = !isnothing(row.benchmark)
                weight = combined ? 700 : 400
                label(149, y + 5, combined ? "$period total" : period; weight)
                difference = signed_temporal_gain(row.gain)
                baseline = combined ? y + 4 : y
                println(io, """<path d="M $(x(0)) $baseline H $(x(row.gain))" stroke="$accent"
                    stroke-width="$(combined ? 3 : 1.5)" opacity="$(combined ? 0.65 : 0.5)"/>""")
                println(io, """<circle cx="$(x(row.gain))" cy="$baseline" r="$(combined ? 4.5 : 3.7)"
                    fill="$(combined ? accent : "white")" stroke="$accent" stroke-width="1.8"/>""")
                label(772, y + 5, difference; anchor="end", weight)
                label(848, y + 5, row.weeks; anchor="end", weight)
                if combined
                    reference_marker(x(row.benchmark), y - 5)
                    label(932, y + 5, @sprintf("%.2f", row.benchmark); anchor="end", color=reference_color)
                end
            end
        end
        println(io, "</g>")
    end
    println(io, "</svg>")
end

function write_held_out_temporal_caption(io, gains)
    println(io, """
        **Primary temporal evaluation of the frozen RSV pilot.** Points show the linear-weather minus harmonic log score, summed over identical complete native surveillance weeks at each location. Annual scores group weeks by midpoint. Shaded rows show the combined 2018–2019 scores. The solid zero line marks equal performance, and diamonds mark the descriptive two-year benchmark of 6.14 log units per 52 matched weeks. Japan uses site-offset NB2 case counts. The United States uses beta-binomial PCR positives conditional on reported tests. The panels use separate log-score scales.

        The comparison pairs zero-lag linear effects of temperature and specific humidity with location-specific annual and semiannual harmonics. The models were fitted on 2013–2016 observations with 2017 reserved for tuning. The 2018–2019 evaluation was retrospective and used realized weather and recorded surveillance exposure. The combined gains were positive at all four locations, and Hokkaido and both US regions exceeded their benchmarks. This met the registered temporal rule for supporting the shared climate response. In Okinawa the combined gain fell below the benchmark, with harmonics ahead in 2018 and linear weather ahead in 2019. [Published primary temporal scores]($TEMPORAL_FIGURE_REPORT_PR) · [Freeze addendum](https://github.com/will-s-hart/rsv-seasonality/blob/main/$TEMPORAL_FIGURE_DECISIONS#$TEMPORAL_FIGURE_ADDENDUM)

        | Location | Period | Matched weeks | Difference (log units) | Descriptive benchmark |
        | --- | --- | ---: | ---: | ---: |""")
    for (location, period) in TEMPORAL_FIGURE_KEYS
        row = gains[(location, period)]
        benchmark = isnothing(row.benchmark) ? "—" : @sprintf("%.2f", row.benchmark)
        println(io, "| $location | $period | $(row.weeks) | $(signed_temporal_gain(row.gain)) | $benchmark |")
    end
end

function run_held_out_temporal_figure(output)
    destination = abspath(output)
    ispath(destination) && error("Choose a new output directory")
    started = now(UTC)
    root = dirname(@__DIR__)
    project = Base.active_project()
    digest(path) = bytes2hex(open(sha256, path))
    source = read(joinpath(root, TEMPORAL_FIGURE_REPORT), String)
    gains = read_held_out_temporal_gains(source)
    rows = map(TEMPORAL_FIGURE_KEYS) do key
        location, period = key
        row = gains[key]
        entry = Dict{String,Any}("location" => location, "period" => period,
                                "matched_weeks" => row.weeks, "linear_minus_harmonic" => row.gain)
        isnothing(row.benchmark) || (entry["descriptive_benchmark"] = row.benchmark)
        return entry
    end
    record = Dict(
        "commit" => readchomp(`git -C $root rev-parse HEAD`),
        "uncommitted_changes" => !isempty(readchomp(`git -C $root --no-optional-locks status --porcelain`)),
        "julia" => string(VERSION), "script_sha256" => digest(@__FILE__),
        "environment_project_sha256" => digest(project),
        "started_at_utc" => started, "synthetic" => false, "refit" => false, "rescore" => false,
        "source_pr" => TEMPORAL_FIGURE_REPORT_PR, "source_report" => TEMPORAL_FIGURE_REPORT,
        "source_report_sha256" => bytes2hex(sha256(source)),
        "freeze_addendum" => "$TEMPORAL_FIGURE_DECISIONS#$TEMPORAL_FIGURE_ADDENDUM",
        "decisions_sha256" => digest(joinpath(root, TEMPORAL_FIGURE_DECISIONS)),
        "evaluation" => "retrospective temporal hold-out with realized weather and recorded exposure",
        "training_years" => collect(2013:2016), "tuning_year" => 2017, "held_out_years" => [2018, 2019],
        "variants" => ["harmonics", "linear weather"], "screen" => "baseline", "lag_days" => 0,
        "japan_law" => "site-offset NB2", "us_law" => "beta-binomial PCR conditional on tests",
        "contrast" => "Published paired difference on matched complete native weeks",
        "year_assignment" => "native week midpoint", "benchmark_per_52_weeks" => TEMPORAL_FIGURE_BENCHMARK,
        "rows" => rows,
    )
    manifest = joinpath(dirname(project), "Manifest.toml")
    isfile(manifest) && (record["environment_manifest_sha256"] = digest(manifest))
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "figure"))
        open(io -> write_held_out_temporal_svg(io, gains), joinpath(result, "figure.svg"), "w")
        open(io -> write_held_out_temporal_caption(io, gains), joinpath(result, "caption.md"), "w")
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 1 ||
        error("usage: julia --startup-file=no --project=. scripts/pilot_held_out_temporal_figure.jl NEW_OUTPUT_DIR")
    run_held_out_temporal_figure(only(ARGS))
end
