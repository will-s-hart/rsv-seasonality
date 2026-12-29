#!/usr/bin/env julia

using Dates
using SHA: sha256
using TOML
using RSVSeasonality: annual_outbreaks, _outbreak_observed_activity, _outbreak_timing_summary

include("read_m9_bundle.jl")
using .M9FittingInputs: read_weeks, weekly_observation
using .M9FittingInputs.M9BundleFormat: geography

const STUDY_YEARS = 2013:2017
const ORIGIN = Date(first(STUDY_YEARS), 1, 1)
const OUTBREAK_RULE = (smooth_weeks=3, trough_weeks=8, min_separation_weeks=8,
                       min_trough_drop=1//4)

day_index(date) = Dates.value(date - ORIGIN)
peak_date(peak) = ORIGIN + Day(peak.midpoint)
peak_date(::Union{Missing,Nothing}) = missing

write_csv_row(io, fields...) = println(io, join(map(value -> ismissing(value) ? "" : string(value), fields), ','))

function write_counts(annual, peaks, locations, weeks)
    write_csv_row(annual, "location_id", "country_code", "year", "outbreak_count",
                  "first_peak_date", "second_peak_date", "second_to_first_height_ratio")
    write_csv_row(peaks, "location_id", "country_code", "year", "peak_number",
                  "peak_date", "smoothed_height")
    years = [year => (day_index(Date(year, 1, 1)):day_index(Date(year, 12, 31)))
             for year in STUDY_YEARS]
    for location in locations
        id, country_code = location["location_id"], location["country_code"]
        native_weeks = weeks[id]
        starts = [day_index(week.start_date) for week in native_weeks]
        activity = map(native_weeks) do week
            observation = weekly_observation(country_code, week)
            return ismissing(observation) ? missing : _outbreak_observed_activity(observation)
        end
        for row in annual_outbreaks(starts, activity, years; OUTBREAK_RULE...)
            summary = _outbreak_timing_summary(row)
            write_csv_row(annual, id, country_code, row.year, summary.count,
                          peak_date(summary.first_peak), peak_date(summary.second_peak),
                          summary.second_to_first)
            ismissing(row.peaks) && continue
            for (number, peak) in enumerate(row.peaks)
                write_csv_row(peaks, id, country_code, row.year, number, peak_date(peak), peak.height)
            end
        end
    end
end

function observed_outbreaks(bundle, output)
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
        "years" => collect(STUDY_YEARS),
        "japan_activity" => "reported cases per sentinel site",
        "us_activity" => "PCR positives per reported test",
        "year_assignment" => "native week midpoint",
        "provisional_rule" => true,
        "smooth_weeks" => OUTBREAK_RULE.smooth_weeks,
        "trough_weeks" => OUTBREAK_RULE.trough_weeks,
        "min_separation_weeks" => OUTBREAK_RULE.min_separation_weeks,
        "min_trough_drop" => Float64(OUTBREAK_RULE.min_trough_drop),
        "required_context_weeks_each_side" =>
            OUTBREAK_RULE.smooth_weeks ÷ 2 + OUTBREAK_RULE.trough_weeks +
            OUTBREAK_RULE.min_separation_weeks - 1,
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
                write_counts(annual, peaks, g.locations, weeks)
            end
        end
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 2 || error("Usage: observed_outbreaks.jl M9_BUNDLE NEW_OUTPUT_DIR")
    observed_outbreaks(ARGS...)
end
