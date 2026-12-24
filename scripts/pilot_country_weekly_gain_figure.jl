#!/usr/bin/env julia
using Dates, Printf, SHA, TOML

module WeeklyGainCalendar
include("pilot_weather_directions.jl")
end
using .WeeklyGainCalendar: LOCATIONS, REFERENCE, training_starts, csv

const WEEKLY_GAIN_STYLES = (
    (name="Hokkaido", color="#12628a", dash="none"),
    (name="Okinawa", color="#08785f", dash="5 3"),
    (name="HHS Region 1", color="#76548d", dash="2 3"),
    (name="HHS Region 5", color="#a34b1d", dash="8 3"),
)
const WEEKLY_GAIN_YEARS = year(first(REFERENCE)):year(last(REFERENCE))

function read_weekly_gain_rows(io)
    readline(io) == "location_id,week_start,week_end,midpoint,season,unrestricted,equality,gain" ||
        error("Expected the #578 paired weekly score CSV")
    rows = map(readlines(io)) do line
        fields = split(line, ',')
        length(fields) == 8 || error("Expected eight fields per weekly score")
        id, start_text, end_text, midpoint_text, _, split_text, equal_text, gain_text = fields
        start, finish, midpoint = Date(start_text), Date(end_text), Date(midpoint_text)
        id in LOCATIONS && start in training_starts(id) &&
            finish == start + Day(6) && midpoint == start + Day(3) ||
            error("Invalid native training week for $id on $start")
        split_score, equal_score, gain = parse.(Float64, (split_text, equal_text, gain_text))
        isfinite(gain) && gain == split_score - equal_score ||
            error("Inconsistent paired training gain for $id on $start")
        (; id, start, midpoint, gain)
    end
    return map(LOCATIONS) do id
        local_rows = sort!(filter(row -> row.id == id, rows); by=row -> row.start)
        getproperty.(local_rows, :start) == collect(training_starts(id)) ||
            error("Expected each complete native training week exactly once for $id")
        local_rows
    end
end

function weekly_gain_rollup(rows, id, midpoint_year)
    gains = getproperty.(rows, :gain)
    return (; location_id=id, midpoint_year, weeks=length(gains), positive_weeks=count(>(0), gains),
            positive_gain=sum(max.(gains, 0)), negative_gain=sum(min.(gains, 0)), net_gain=sum(gains))
end

function weekly_gain_years(series, id, years=WEEKLY_GAIN_YEARS)
    return map(years) do calendar_year
        rows = filter(row -> year(row.midpoint) == calendar_year, series)
        weekly_gain_rollup(rows, id, calendar_year)
    end
end

function write_weekly_gain_svg(io, series, annual)
    left, right = 74, 849
    upper_top, upper_bottom = 121, 340
    lower_top, lower_bottom = 411, 522
    start, stop = first(REFERENCE), last(REFERENCE) + Day(1)
    x(day) = left + (right - left) * Dates.value(day - start) / length(REFERENCE)
    cumulative = map(rows -> cumsum(getproperty.(rows, :gain)), series)
    cum_min, cum_max = extrema(Iterators.flatten(cumulative))
    annual_min, annual_max = extrema(row.net_gain for rows in annual for row in rows)
    cumulative_ticks = (10 * floor(Int, min(cum_min, 0) / 10)):10:(10 * ceil(Int, max(cum_max, 10) / 10))
    annual_ticks = (5 * floor(Int, min(annual_min, 0) / 5)):5:(5 * ceil(Int, max(annual_max, 5) / 5))
    y(value, ticks, top, bottom) = bottom - (bottom - top) * (value - first(ticks)) / (last(ticks) - first(ticks))
    upper_y(value) = y(value, cumulative_ticks, upper_top, upper_bottom)
    lower_y(value) = y(value, annual_ticks, lower_top, lower_bottom)
    label(x, y, value; size=13, anchor="start", weight=400) = println(io,
        """<text x="$x" y="$y" font-size="$size" text-anchor="$anchor" font-weight="$weight">$value</text>""")

    println(io, """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 880 550" width="880" height="550"
        role="img" aria-labelledby="title description" font-family="DejaVu Sans, sans-serif" fill="#182a3b">
        <title id="title">When freeing the Japan–US coefficient improved training fit</title>
        <desc id="description">Four cumulative paths show unrestricted minus equality training log likelihood,
        with a step for each complete native week at its midpoint. The paths share a scale.
        Grouped bars show signed calendar-year totals using the same week midpoints.</desc>
        <rect width="880" height="550" fill="white"/>""")
    label(left, 34, "When freeing the Japan–US coefficient improved training fit"; size=23, weight=700)
    label(left, 57, "Unrestricted minus equality · saved fixed-feature fits · 2013–2016"; size=14)
    for (i, style) in enumerate(WEEKLY_GAIN_STYLES)
        legend_x = left + (i - 1) * 175
        println(io, """<path d="M $legend_x 79 h 27" stroke="$(style.color)" stroke-width="2.6"
            stroke-dasharray="$(style.dash)"/>""")
        label(legend_x + 34, 84, style.name)
    end
    label(left, 108, "A  Cumulative log-likelihood gain"; size=15, weight=700)
    label(left, 398, "B  Calendar-year gain in log likelihood"; size=15, weight=700)

    for calendar_year in WEEKLY_GAIN_YEARS, month in (1, 3, 6, 9, 12)
        tick_x = x(Date(calendar_year, month, 1))
        stroke = month == 1 ? "#a0acb6" : "#e6ebef"
        println(io, """<path d="M $tick_x $upper_top V $upper_bottom" stroke="$stroke"/>""")
    end
    for (ticks, position) in ((cumulative_ticks, upper_y), (annual_ticks, lower_y)), tick in ticks
        tick_y = position(tick)
        stroke = tick == 0 ? "#8d9aa6" : "#e6ebef"
        println(io, """<path d="M $left $tick_y H $right" stroke="$stroke"/>""")
        label(left - 10, tick_y + 4, replace(string(tick), "-" => "−"); anchor="end")
    end
    for calendar_year in WEEKLY_GAIN_YEARS
        year_x = (x(Date(calendar_year)) + x(Date(calendar_year + 1))) / 2
        label(year_x, 359, calendar_year; anchor="middle", weight=700)
        label(year_x, 541, calendar_year; anchor="middle", weight=700)
    end
    label(right, 378, "Season boundaries in March, June, September and December"; size=12, anchor="end")

    for (rows, totals, style) in zip(series, cumulative, WEEKLY_GAIN_STYLES)
        commands = join(("H $(x(row.midpoint)) V $(upper_y(total))" for (row, total) in zip(rows, totals)), ' ')
        println(io, """<path class="cumulative" d="M $left $(upper_y(0)) $commands H $(x(stop))" fill="none"
            stroke="$(style.color)" stroke-width="2.2" stroke-dasharray="$(style.dash)" stroke-linejoin="round">
            <title>$(style.name), $(length(rows)) weeks, $(@sprintf("%+.2f", last(totals))) log units</title></path>""")
    end
    for (i, (rows, style)) in enumerate(zip(annual, WEEKLY_GAIN_STYLES)), row in rows
        year_x = (x(Date(row.midpoint_year)) + x(Date(row.midpoint_year + 1))) / 2
        bar_x = year_x + 26 * (i - 2.5) - 11
        edge, zero = lower_y(row.net_gain), lower_y(0)
        println(io, """<rect class="annual" x="$bar_x" y="$(min(edge, zero))" width="22"
            height="$(abs(edge - zero))" fill="$(style.color)">
            <title>$(style.name), $(row.midpoint_year), $(row.weeks) weeks, $(@sprintf("%+.2f", row.net_gain)) log units</title></rect>""")
    end
    println(io, "</svg>")
end

function write_weekly_gain_caption(io, weeks)
    println(io, """
    **Accumulation of in-sample likelihood gains for the fixed-feature country contrast.**
    (A) Each step adds the unrestricted endpoint’s log likelihood minus the equality endpoint’s log likelihood on the same native surveillance week. Steps occur at the week midpoint. Thin vertical lines indicate season starts and darker lines mark calendar-year boundaries.
    (B) Signed subtotals assign each week to its midpoint’s calendar year. A negative total favours the equality endpoint in that location and year.
    The figure uses all $weeks complete 2013–2016 native weeks in the archived paired comparison. It retains each endpoint’s fitted opening states and observation parameters. The gains describe the fit to observed training weeks.
    """)
end

function run_weekly_gain_figure(source, output)
    destination = abspath(output)
    ispath(destination) && error("Choose a new output directory")
    started = now(UTC)
    source_run = read(joinpath(source, "run.toml"), String)
    producer = TOML.parse(source_run)
    profile = producer["source_profile"]
    producer["training_only"] === true && producer["synthetic"] === false && producer["source_pr"] == 550 &&
        profile["variant"] == "fixed_mixed" && profile["locations"] == collect(LOCATIONS) &&
        profile["training_bounds"] == string.([first(REFERENCE), last(REFERENCE)]) &&
        iszero(producer["endpoints"]["profile-3"]["us_minus_japan"]) ||
        error("Expected the empirical #578 fixed-mixed training comparison")

    input = read(joinpath(source, "weekly_gains.csv"))
    series = read_weekly_gain_rows(IOBuffer(input))
    annual = map(weekly_gain_years, series, LOCATIONS)
    overall = map((rows, id) -> weekly_gain_rollup(rows, id, "all"), series, LOCATIONS)
    root = dirname(@__DIR__)
    record = Dict(
        "commit" => readchomp(`git -C $root rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git -C $root --no-optional-locks status --porcelain --untracked-files=no`)),
        "julia" => string(VERSION), "script_sha256" => bytes2hex(open(sha256, @__FILE__)),
        "environment_project_sha256" => bytes2hex(open(sha256, Base.active_project())),
        "started_at_utc" => started, "synthetic" => false, "training_only" => true,
        "source_pr" => 578, "source_commit" => producer["commit"],
        "source_run_sha256" => bytes2hex(sha256(source_run)), "weekly_gains_sha256" => bytes2hex(sha256(input)),
        "settings" => Dict(key => profile[key] for key in
            ("variant", "locations", "training_bounds", "lag_days", "screen", "japan_law", "pcr_law")),
        "endpoint_order" => ["unrestricted", "profile-3"], "refit" => false,
        "calendar_assignment" => "fourth day of each native surveillance week",
        "season_boundary_months" => [3, 6, 9, 12],
        "weeks_by_location" => Dict(row.location_id => row.weeks for row in overall),
    )
    manifest = joinpath(dirname(Base.active_project()), "Manifest.toml")
    isfile(manifest) && (record["environment_sha256"] = bytes2hex(open(sha256, manifest)))
    return mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "figure"))
        open(io -> write_weekly_gain_svg(io, series, annual), joinpath(result, "figure.svg"), "w")
        open(io -> write_weekly_gain_caption(io, sum(row.weeks for row in overall)),
             joinpath(result, "caption.md"), "w")
        open(joinpath(result, "calendar_year_gains.csv"), "w") do io
            csv(io, keys(first(overall))...)
            for (years, total) in zip(annual, overall)
                foreach(row -> csv(io, values(row)...), years)
                csv(io, values(total)...)
            end
        end
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 2 || error("usage: pilot_country_weekly_gain_figure.jl WEEKLY_GAINS_DIR NEW_OUTPUT_DIR")
    run_weekly_gain_figure(ARGS...)
end
