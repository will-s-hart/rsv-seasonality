#!/usr/bin/env julia

using Dates
using SHA: sha256
using TOML
using RSVSeasonality: outbreak_years, seasonal_outbreaks,
    _outbreak_observed_activity, _outbreak_timing_summary,
    SEASONAL_OUTBREAK_WINDOW, SEASONAL_OUTBREAK_SEPARATION

include("read_m9_bundle.jl")
using .M9FittingInputs: read_weeks, weekly_observation
using .M9FittingInputs.M9BundleFormat: geography

const STUDY_YEARS = 2013:2017
const ORIGIN = Date(first(STUDY_YEARS), 1, 1)

day_index(date) = Dates.value(date - ORIGIN)
peak_date(peak) = ORIGIN + Day(peak.midpoint)
peak_date(::Union{Missing,Nothing}) = missing

write_csv_row(io, fields...) = println(io, join(map(value -> ismissing(value) ? "" : string(value), fields), ','))

function write_counts(annual, peaks, locations, weeks; min_trough_drop, min_relative_height)
    write_csv_row(annual, "location_id", "country_code", "year", "outbreak_count",
                  "first_peak_date", "second_peak_date", "second_to_first_height_ratio",
                  "season_start_date", "season_end_date")
    write_csv_row(peaks, "location_id", "country_code", "year", "peak_number",
                  "peak_date", "smoothed_height")
    for location in locations
        id, country_code = location["location_id"], location["country_code"]
        native_weeks = weeks[id]
        starts = [day_index(week.start_date) for week in native_weeks]
        activity = map(native_weeks) do week
            observation = weekly_observation(country_code, week)
            return ismissing(observation) ? missing : _outbreak_observed_activity(observation)
        end
        native_years = [year => day_index(native_weeks[i].start_date)
                        for (i, year) in enumerate(getproperty.(native_weeks, :source_week_year))
                        if i == 1 || native_weeks[i - 1].source_week_year != year]
        years = outbreak_years(starts, activity, native_years)
        rows = seasonal_outbreaks(starts, activity, years; min_trough_drop, min_relative_height)
        for (row, (_, days)) in zip(rows, years)
            summary = _outbreak_timing_summary(row)
            start_date, end_date = ismissing(days) ? (missing, missing) :
                                  (ORIGIN + Day(first(days)), ORIGIN + Day(last(days)))
            write_csv_row(annual, id, country_code, row.year, summary.count,
                          peak_date(summary.first_peak), peak_date(summary.second_peak),
                          summary.second_to_first, start_date, end_date)
            ismissing(row.peaks) && continue
            for (number, peak) in enumerate(row.peaks)
                write_csv_row(peaks, id, country_code, row.year, number, peak_date(peak), peak.height)
            end
        end
    end
end

function observed_outbreaks(bundle, output; min_trough_drop=1//4, min_relative_height=1//4)
    ispath(output) && error("Choose a new output directory")
    started_at = now(UTC)
    path(name) = joinpath(bundle, name)
    inputs = ("manifest.toml", "locations.csv", "hhs_members.csv", "weekly.csv")
    manifest = TOML.parsefile(path("manifest.toml"))
    get(manifest, "schema_version", nothing) === 1 || error("Expected M9 bundle schema version 1")
    g = geography(path("locations.csv"), path("hhs_members.csv"))
    weeks = read_weeks(path("weekly.csv"), g.ids, g.countries)

    root = dirname(@__DIR__)
    record = Dict(
        "commit" => readchomp(`git -C $root rev-parse HEAD`),
        "uncommitted_changes" => !isempty(readchomp(`git -C $root --no-optional-locks status --porcelain`)),
        "julia" => string(VERSION),
        "data_kind" => manifest["data_kind"],
        "input_sha256" => Dict(name => bytes2hex(open(sha256, path(name))) for name in inputs),
        "locations" => g.ids,
        "reported_years" => collect(STUDY_YEARS),
        "count_years" => collect(first(STUDY_YEARS):(last(STUDY_YEARS) - 1)),
        "japan_activity" => "reported cases per sentinel site",
        "us_activity" => "PCR positives per reported test",
        "year_assignment" => "quietest recurring native week",
        "peak_date" => "native week midpoint",
        "smooth_weeks" => 3,
        "trough_weeks" => SEASONAL_OUTBREAK_WINDOW,
        "min_separation_weeks" => SEASONAL_OUTBREAK_SEPARATION,
        "min_trough_drop" => Float64(min_trough_drop),
        "min_relative_height" => Float64(min_relative_height),
        "started_at_utc" => started_at,
    )
    environment_manifest = joinpath(dirname(Base.active_project()), "Manifest.toml")
    record["environment_manifest_sha256"] = isfile(environment_manifest) ?
        bytes2hex(open(sha256, environment_manifest)) : "no Manifest.toml"
    destination = abspath(output)
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "outbreaks"))
        open(joinpath(result, "annual-outbreaks.csv"), "w") do annual
            open(joinpath(result, "peaks.csv"), "w") do peaks
                write_counts(annual, peaks, g.locations, weeks; min_trough_drop, min_relative_height)
            end
        end
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    usage = "Usage: observed_outbreaks.jl M9_BUNDLE NEW_OUTPUT_DIR [HEIGHT_PERCENT TROUGH_DROP_PERCENT]"
    length(ARGS) in (2, 4) || error(usage)
    height, drop = length(ARGS) == 4 ? parse.(Int, ARGS[3:4]) : (25, 25)
    observed_outbreaks(ARGS[1], ARGS[2]; min_relative_height=height//100, min_trough_drop=drop//100)
end
