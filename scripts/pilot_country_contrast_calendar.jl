#!/usr/bin/env julia
include("pilot_shared_response_agreement.jl")

const CALENDAR_CELLS_INPUT = "cells.csv" => "2e05a173fea19cf0260ec3871de1435cb5d0efb5f7422d9db176a401d926f91b"
const CALENDAR_MIN_COUNTRY_DAYS = 10
const CALENDAR_SEASONS = ("DJF", "MAM", "JJA", "SON")
const CALENDAR_CLASSES = (:no_shared_support, :low_shared_support, :both_negative,
                          :both_positive, :opposite_signs, :either_zero)

calendar_season(day) = CALENDAR_SEASONS[mod(month(day), 12) ÷ 3 + 1]

function calendar_contrast_class(cell)
    cell === nothing && return :no_shared_support
    min_days, fixed, neural = cell
    min_days < CALENDAR_MIN_COUNTRY_DAYS && return :low_shared_support
    (iszero(fixed) || iszero(neural)) && return :either_zero
    sign(fixed) != sign(neural) && return :opposite_signs
    return fixed < 0 ? :both_negative : :both_positive
end

function country_contrast_calendar(weather, cells, locations, days)
    rows = NamedTuple[]
    for id in locations
        counts = Dict((season, category) => 0 for season in CALENDAR_SEASONS for category in CALENDAR_CLASSES)
        for day in days
            predictor_day, t, q, _ = weather[(id, day)]
            predictor_day == day || error("Expected zero-lag weather for $id on $day")
            cell = get(cells, agreement_cell(t, q), nothing)
            counts[(calendar_season(day), calendar_contrast_class(cell))] += 1
        end
        for season in CALENDAR_SEASONS
            tally = NamedTuple{CALENDAR_CLASSES}(Tuple(counts[(season, category)] for category in CALENDAR_CLASSES))
            push!(rows, (; location_id=id, season, calendar_days=sum(tally), tally...))
        end
    end
    return rows
end

function run_country_contrast_calendar(weather_dir, contrast_dir, output)
    ispath(output) && error("Choose a new output directory")
    started_at = now(UTC)
    weather_input = AGREEMENT_INPUTS[2]
    weather = agreement_responses(agreement_rows(weather_dir, weather_input...))
    cells = Dict((parse(Int, t), parse(Int, q)) =>
                 (min(parse(Int, japan), parse(Int, us)), parse(Float64, fixed), parse(Float64, neural))
                 for (t, q, japan, us, fixed, neural) in agreement_rows(contrast_dir, CALENDAR_CELLS_INPUT...))
    rows = country_contrast_calendar(weather, cells, LOCATIONS, REFERENCE)
    root = dirname(@__DIR__)
    record = Dict(
        "commit" => readchomp(`git -C $root rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git -C $root --no-optional-locks status --porcelain --untracked-files=no`)),
        "julia" => string(VERSION), "synthetic" => false, "source_pr" => 556,
        "input_sha256" => Dict(weather_input, CALENDAR_CELLS_INPUT),
        "locations" => collect(LOCATIONS), "training_bounds" => string.([first(REFERENCE), last(REFERENCE)]),
        "lag_days" => 0, "weather_bin_widths_c_g_kg" => [2, 1],
        "minimum_days_per_country" => [1, CALENDAR_MIN_COUNTRY_DAYS],
        "season_months" => Dict("DJF" => [12, 1, 2], "MAM" => [3, 4, 5],
                                "JJA" => [6, 7, 8], "SON" => [9, 10, 11]),
        "weighting" => "one count per local calendar day, pooled within season across training years",
        "started_at_utc" => started_at,
    )
    manifest = joinpath(dirname(Base.active_project()), "Manifest.toml")
    isfile(manifest) && (record["environment_manifest_sha256"] = bytes2hex(open(sha256, manifest)))
    destination = abspath(output)
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "calendar"))
        open(joinpath(result, "seasonal_counts.csv"), "w") do io
            csv(io, keys(first(rows))...)
            foreach(row -> csv(io, values(row)...), rows)
        end
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
    return rows
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 3 || error("usage: pilot_country_contrast_calendar.jl WEATHER_EXPORT_DIR CONTRAST_DIR NEW_OUTPUT_DIR")
    run_country_contrast_calendar(ARGS...)
end
