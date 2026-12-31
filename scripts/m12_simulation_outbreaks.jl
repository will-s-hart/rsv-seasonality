#!/usr/bin/env julia

module M12SimulationOutbreaks

using Dates
using SHA: sha256
using TOML
using RSVSeasonality: outbreak_years, seasonal_outbreaks, _outbreak_observed_activity,
    SEASONAL_OUTBREAK_WINDOW, SEASONAL_OUTBREAK_SEPARATION

include("read_m9_bundle.jl")
using .M9FittingInputs: read_weeks, weekly_observation
using .M9FittingInputs.M9BundleFormat: geography, read_table, parse_measurement

const ORIGIN = Date(2013, 1, 1)
const TRUTH_COLUMNS = split("simulation_id,location_id,week_start,week_end,delayed_infections,reporting_signal,expected_count", ',')

day_number(date) = Dates.value(date - ORIGIN)
csv_row(io, fields...) = println(io, join(map(x -> ismissing(x) ? "" : string(x), fields), ','))

function read_expected_counts(path, simulation_id, weeks)
    locations = Dict(id => Dict(week.start_date => week.end_date for week in series)
                     for (id, series) in weeks)
    counts = Dict{Tuple{String,Date},Union{Missing,Float64}}()
    for row in read_table(path, TRUTH_COLUMNS)
        row["simulation_id"] == simulation_id || continue
        id = row["location_id"]
        start = Date(row["week_start"])
        haskey(locations, id) && haskey(locations[id], start) &&
            Date(row["week_end"]) == locations[id][start] ||
            error("$path: unmatched native week for $id on $start")
        key = (id, start)
        haskey(counts, key) && error("$path: duplicate native week for $id on $start")
        counts[key] = parse_measurement(Float64, row["expected_count"], path)
    end
    return counts
end

function expected_activity(expected_count, exposure)
    (ismissing(expected_count) || ismissing(exposure) || iszero(exposure)) && return missing
    return expected_count / exposure
end

function outbreak_counts(id, country, weeks, expected_counts)
    starts = [day_number(week.start_date) for week in weeks]
    native_years = [week.source_week_year => start for (i, (week, start)) in enumerate(zip(weeks, starts))
                    if i == 1 || weeks[i - 1].source_week_year != week.source_week_year]
    reported = map(weeks) do week
        observation = weekly_observation(country, week)
        return ismissing(observation) ? missing : _outbreak_observed_activity(observation)
    end
    expected = map(weeks) do week
        count = get(expected_counts, (id, week.start_date), missing)
        return expected_activity(count, week.denominator)
    end
    years = outbreak_years(starts, reported, native_years)
    return (; years, reported=seasonal_outbreaks(starts, reported, years),
              expected=seasonal_outbreaks(starts, expected, years))
end

function write_counts(annual, peaks, locations, weeks, expected_counts)
    csv_row(annual, "location_id", "country_code", "year", "season_start_date", "season_end_date",
            "reported_count", "expected_count")
    csv_row(peaks, "location_id", "country_code", "year", "series", "peak_number",
            "peak_date", "smoothed_height")
    for id in locations.ids
        country = locations.countries[id]
        rows = outbreak_counts(id, country, weeks[id], expected_counts)
        for ((year, days), reported, expected) in zip(rows.years, rows.reported, rows.expected)
            start, finish = ismissing(days) ? (missing, missing) :
                            (ORIGIN + Day(first(days)), ORIGIN + Day(last(days)))
            csv_row(annual, id, country, year, start, finish, reported.count, expected.count)
            for (series, row) in (("reported", reported), ("expected", expected))
                ismissing(row.peaks) && continue
                for (number, peak) in enumerate(row.peaks)
                    csv_row(peaks, id, country, year, series, number,
                            ORIGIN + Day(peak.midpoint), peak.height)
                end
            end
        end
    end
end

function simulation_outbreaks(panel, simulation_id, output)
    (ispath(output) || islink(output)) && error("Choose a new output directory")
    started = now(UTC)
    bundle = joinpath(panel, simulation_id)
    manifest = TOML.parsefile(joinpath(bundle, "manifest.toml"))
    manifest["schema_version"] == 1 && manifest["data_kind"] == "synthetic" &&
        manifest["simulation_id"] == simulation_id || error("Expected a matching synthetic M9 bundle")
    generated = TOML.parsefile(joinpath(panel, "run.toml"))
    draw = only(filter(draw -> draw["simulation_id"] == simulation_id, generated["draws"]))
    bundle_inputs = ("manifest.toml", "locations.csv", "hhs_members.csv", "weekly.csv")
    inputs = Dict(name => joinpath(bundle, name) for name in bundle_inputs)
    inputs["weekly_truth.csv"] = joinpath(panel, "weekly_truth.csv")
    inputs["simulation_run.toml"] = joinpath(panel, "run.toml")
    locations = geography(inputs["locations.csv"], inputs["hhs_members.csv"])
    weeks = read_weeks(inputs["weekly.csv"], locations.ids, locations.countries)
    truth = read_expected_counts(inputs["weekly_truth.csv"], simulation_id, weeks)
    root = dirname(@__DIR__)
    environment = joinpath(dirname(Base.active_project()), "Manifest.toml")
    digest(path) = bytes2hex(open(sha256, path))
    record = Dict(
        "commit" => readchomp(`git -C $root rev-parse HEAD`),
        "uncommitted_changes" => !isempty(readchomp(`git -C $root --no-optional-locks status --porcelain`)),
        "julia_version" => string(VERSION), "data_kind" => "synthetic",
        "environment_manifest_sha256" => isfile(environment) ? digest(environment) : "no Manifest.toml",
        "input_sha256" => Dict(name => digest(path) for (name, path) in inputs),
        "simulation_id" => simulation_id, "scenario" => generated["scenario"],
        "role" => generated["role"], "replicate_index" => generated["replicate_index"],
        "generating_seed" => draw["seed"], "reporting" => draw["reporting"],
        "locations" => locations.ids, "reported_years" => collect(2013:2017),
        "count_years" => collect(2013:2016), "fit_starts" => 0,
        "japan_activity" => "cases per sentinel site", "us_activity" => "PCR positives per reported test",
        "year_assignment" => "quietest recurring native week in sampled reports",
        "peak_date" => "native week midpoint", "smooth_weeks" => 3,
        "trough_weeks" => SEASONAL_OUTBREAK_WINDOW, "min_separation_weeks" => SEASONAL_OUTBREAK_SEPARATION,
        "min_trough_drop" => 0.25, "min_relative_height" => 0.25, "started_at_utc" => started,
    )
    destination = abspath(output)
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "outbreaks"))
        open(joinpath(result, "annual-outbreaks.csv"), "w") do annual
            open(joinpath(result, "peaks.csv"), "w") do peaks
                write_counts(annual, peaks, locations, weeks, truth)
            end
        end
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
end

end # module

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 3 || error("Usage: m12_simulation_outbreaks.jl PANEL_OUTPUT SIMULATION_ID NEW_OUTPUT_DIR")
    M12SimulationOutbreaks.simulation_outbreaks(ARGS...)
end
