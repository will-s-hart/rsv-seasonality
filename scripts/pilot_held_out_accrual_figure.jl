#!/usr/bin/env julia
using Dates, SHA, TOML

module AccrualScoreInputs
include("pilot_evaluation_score.jl")
end
using .AccrualScoreInputs: SCORE_KEY_HEADER, SCORE_TARGETS, read_score_input,
                           read_scoring_weeks, score_week_key

include("pilot_held_out_temporal_figure.jl")

const ACCRUAL_SOURCE_COMMIT = "2a553d5aa8748a83acadd2486f9e5183ec530328"
const ACCRUAL_YEARS = (
    (year=2018, color="#a34b1d", dash="6 4"),
    (year=2019, color="#116675", dash="none"),
)

function read_accrual_role(temporal, role)
    dir = joinpath(temporal, role)
    run = read(joinpath(dir, "run.toml"), String)
    producer = TOML.parse(run)
    settings = Dict("target" => "none", "screen" => "baseline", "role" => role, "mode" => "blind")
    producer["commit"] == ACCRUAL_SOURCE_COMMIT && producer["synthetic"] === false &&
        producer["tracked_changes"] === false && producer["run_configuration"] == settings ||
        error("Expected the original empirical M5 temporal $role scorer record")
    key_sha = producer["evaluation_keys_sha256"]
    score_sha = producer["evaluation_scores_sha256"]

    function native_key(fields)
        target, id, start, stop = fields[1:4]
        target == "none" || error("Expected the four-location temporal fold")
        return score_week_key(id, start, stop, SCORE_TARGETS[target])
    end
    key_bytes = read_score_input(joinpath(dir, "keys.csv"), key_sha)
    support = read_scoring_weeks(key_bytes, SCORE_KEY_HEADER, "$role keys") do fields
        return native_key(fields), nothing
    end
    score_bytes = read_score_input(joinpath(dir, "weekly-scores.csv"), score_sha)
    scores = read_scoring_weeks(score_bytes, "$SCORE_KEY_HEADER,log_mass", "$role weekly scores") do fields
        key = native_key(fields)
        mass = parse(Float64, last(fields))
        isfinite(mass) && mass <= 0 || error("Invalid $role log mass for $key")
        return key, mass
    end
    keys(scores) == keys(support) || error("$role scores and keys have different native weeks")

    provenance = Dict("settings" => settings, "run_sha256" => bytes2hex(sha256(run)),
                      "keys_sha256" => key_sha, "weekly_scores_sha256" => score_sha,
                      "observations_sha256" => producer["evaluation_observations_sha256"],
                      "exposure_sha256" => producer["evaluation_exposure_sha256"],
                      "prediction_sha256" => producer["prediction_sha256"],
                      "prediction_run_sha256" => producer["prediction_run_sha256"])
    return (; scores, provenance)
end

function temporal_accrual(baseline, comparison, report)
    keys(baseline.scores) == keys(comparison.scores) ||
        error("The temporal roles cover different native weeks")
    for key in ("observations_sha256", "exposure_sha256")
        baseline.provenance[key] == comparison.provenance[key] ||
            error("The temporal roles use different $key")
    end
    published = read_held_out_temporal_gains(report)
    return map(SCORE_TARGETS["none"], ("Hokkaido", "Okinawa", "HHS Region 1", "HHS Region 5")) do id, location
        weeks = sort!([key for key in keys(baseline.scores) if first(key) == id])
        function check_endpoint(period, n, gain)
            expected = published[(location, period)]
            n == expected.weeks && round(gain; digits=2) == expected.gain ||
                error("$location $period endpoint differs from the published M5 result")
        end
        series = map(ACCRUAL_YEARS) do style
            calendar_year = style.year
            native_weeks = filter(key -> year(key[2] + Day(3)) == calendar_year, weeks)
            midpoints = [start + Day(3) for (_, start, _) in native_weeks]
            running_gain = cumsum([comparison.scores[key] - baseline.scores[key] for key in native_weeks])
            check_endpoint(string(calendar_year), length(native_weeks), last(running_gain))
            return (; style, midpoints, running_gain)
        end
        check_endpoint("2018–2019", length(weeks), sum(last(row.running_gain) for row in series))
        return (; id, location, series)
    end
end

function write_temporal_accrual_svg(io, locations)
    ink, muted, grid = "#192d3b", "#48606e", "#dce5ea"
    label(x, y, value; size=13, anchor="start", weight=400, color=ink) = println(io,
        """<text x="$x" y="$y" font-size="$size" text-anchor="$anchor" font-weight="$weight" fill="$color">$value</text>""")
    println(io, """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1100 706" width="1100" height="706"
        role="img" aria-labelledby="title description" font-family="DejaVu Sans, sans-serif">
        <title id="title">When linear weather gained on harmonics in the held-out years</title>
        <desc id="description">Four plots show cumulative paired log-score differences at native week midpoints.
        Each year starts at zero. In Hokkaido the curves rise most in April through June. In both US regions
        they rise most in October through December. Okinawa ends 2018 below zero and 2019 above zero.</desc>
        <rect width="1100" height="706" fill="white"/>""")
    label(32, 37, "When linear weather gained on harmonics"; size=26, weight=700)
    label(32, 64, "Cumulative paired log score (linear weather − harmonics)"; size=15)
    for (i, style) in enumerate(ACCRUAL_YEARS)
        left = 32 + 105 * (i - 1)
        println(io, """<path d="M $left 91 h 30" stroke="$(style.color)" stroke-width="2.4"
            stroke-dasharray="$(style.dash)"/>""")
        label(left + 39, 96, style.year; weight=700, color=style.color)
    end
    label(1067, 96, "Each year starts at zero · positive favors linear weather"; anchor="end", color=muted)

    countries = (("Japan · NESID cases with sentinel exposure", 1:2, 50),
                 ("United States · NREVSS PCR positives conditional on tests", 3:4, 30))
    for (row, (country, columns, spacing)) in enumerate(countries)
        top = 177 + 277 * (row - 1)
        bottom = top + 180
        label(32, top - 39, country; size=17, weight=700)
        low, high = extrema(value for i in columns for s in locations[i].series for value in s.running_gain)
        ticks = (spacing * floor(Int, min(low, 0) / spacing)):spacing:(spacing * ceil(Int, max(high, spacing) / spacing))
        y(value) = bottom - (bottom - top) * (value - first(ticks)) / (last(ticks) - first(ticks))

        for (column, i) in enumerate(columns)
            location = locations[i]
            left = 72 + 530 * (column - 1)
            right = left + 378
            # Both evaluation years have 365 calendar days.
            x(day) = left + (right - left) * (dayofyear(day) - 1) / 365
            println(io, """<g aria-label="$(location.location)">""")
            label(left, top - 12, location.location; size=16, weight=700)
            for (month, name) in ((1, "Jan"), (4, "Apr"), (7, "Jul"), (10, "Oct"))
                tick = x(Date(2018, month))
                println(io, """<path d="M $tick $top V $bottom" stroke="$grid"/>""")
                label(tick, bottom + 20, name; anchor="middle", color=muted)
            end
            println(io, """<path d="M $right $top V $bottom" stroke="$grid"/>""")
            for tick in ticks
                tick_y = y(tick)
                color = iszero(tick) ? muted : grid
                println(io, """<path d="M $left $tick_y H $right" stroke="$color"/>""")
                label(left - 9, tick_y + 4, replace(string(tick), "-" => "−"); anchor="end", color=muted)
            end
            for (; style, midpoints, running_gain) in location.series
                commands = join(("H $(x(day)) V $(y(gain))" for (day, gain) in zip(midpoints, running_gain)), ' ')
                endpoint = signed_temporal_gain(last(running_gain))
                endpoint_y = y(last(running_gain))
                println(io, """<path class="accrual" d="M $left $(y(0)) $commands H $right" fill="none"
                    stroke="$(style.color)" stroke-width="2.35" stroke-dasharray="$(style.dash)" stroke-linejoin="round">
                    <title>$(location.location), $(style.year), $(length(midpoints)) weeks, $endpoint log units</title></path>
                    <circle cx="$right" cy="$endpoint_y" r="3" fill="$(style.color)"/>""")
                label(right + 10, endpoint_y + 4, endpoint; weight=700, color=style.color)
            end
            println(io, "</g>")
        end
    end
    label(550, 686, "Calendar date of native surveillance week midpoint"; anchor="middle", color=muted)
    println(io, "</svg>")
end

function write_temporal_accrual_caption(io, weeks)
    println(io, """
    **When linear weather gained on harmonics in the 2018–2019 temporal hold-out.** Each step adds the frozen linear-weather model’s log predictive mass minus the harmonic model’s log predictive mass for the same complete native week. The $weeks matched weeks are assigned to calendar dates by their midpoints. Each location’s sum starts at zero on 1 January of each year. Positive values favor linear weather, and endpoint labels give the annual net differences. Japan uses site-offset NB2 for NESID case counts. The United States uses beta-binomial log masses for NREVSS PCR positives conditional on reported tests. Locations within each country share a vertical scale.

    Hokkaido accumulated most of its gain in April–June in both years. Both US regions gained most in October–December, after little net gain or a loss in the first half of the year. Okinawa ended 2018 in favor of harmonics and 2019 in favor of linear weather, with gains through September 2019 partly reversed in the last quarter. These paths describe the timing of score differences in the retrospective evaluation with realized weather and recorded surveillance exposure. [Published temporal scores]($TEMPORAL_FIGURE_REPORT_PR)
    """)
end

function run_held_out_accrual_figure(temporal, output)
    destination = abspath(output)
    ispath(destination) && error("Choose a new output directory")
    started = now(UTC)
    root = dirname(@__DIR__)
    digest(path) = bytes2hex(open(sha256, path))
    report = read(joinpath(root, TEMPORAL_FIGURE_REPORT), String)
    baseline = read_accrual_role(temporal, "baseline")
    comparison = read_accrual_role(temporal, "comparison")
    locations = temporal_accrual(baseline, comparison, report)
    weeks = length(baseline.scores)
    project = Base.active_project()
    record = Dict(
        "commit" => readchomp(`git -C $root rev-parse HEAD`),
        "uncommitted_changes" => !isempty(readchomp(`git -C $root --no-optional-locks status --porcelain`)),
        "julia" => string(VERSION), "script_sha256" => digest(@__FILE__),
        "environment_project_sha256" => digest(project), "started_at_utc" => started,
        "synthetic" => false, "refit" => false, "rescore" => false, "source_pr" => TEMPORAL_FIGURE_REPORT_PR,
        "source_report_sha256" => bytes2hex(sha256(report)), "source_commit" => ACCRUAL_SOURCE_COMMIT,
        "baseline" => baseline.provenance, "comparison" => comparison.provenance, "weeks" => weeks,
        "contrast" => "linear weather minus harmonics", "lag_days" => 0, "held_out_years" => [2018, 2019],
        "japan_law" => "site-offset NB2", "us_law" => "beta-binomial PCR conditional on tests",
        "year_assignment" => "native week midpoint", "accumulation" => "resets on 1 January for each location",
    )
    manifest = joinpath(dirname(project), "Manifest.toml")
    isfile(manifest) && (record["environment_manifest_sha256"] = digest(manifest))
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "figure"))
        open(io -> write_temporal_accrual_svg(io, locations), joinpath(result, "figure.svg"), "w")
        open(io -> write_temporal_accrual_caption(io, weeks), joinpath(result, "caption.md"), "w")
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
    return destination
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 2 ||
        error("usage: julia --startup-file=no --project=. scripts/pilot_held_out_accrual_figure.jl TEMPORAL_SCORES_DIR NEW_OUTPUT_DIR")
    run_held_out_accrual_figure(ARGS...)
end
