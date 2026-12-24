#!/usr/bin/env julia
using TOML

module AgreementWeather
include("pilot_weather_directions.jl")
end

using .AgreementWeather: LOCATIONS, REFERENCE, csv
using Dates, SHA, Statistics

const AGREEMENT_INPUTS = (
    "training-weather-support.csv" => "7b55d6cbdcdf61a677e6033d14dd8b39d0c4129fc112c99796365d53f702d3bb",
    "linear-weather-response.csv" => "b3c6598ce857e621f44dcad62fe907fbfb339663d7d83723618c638e98a34b66",
    "shared-neural-weather-response.csv" => "aa77e225ec6fbf27ee945d33608a6a4b632b59ef7432c0b74b8cfbf8630b4445",
)

function agreement_rows(archive, filename, expected_sha)
    bytes = read(joinpath(archive, filename))
    bytes2hex(sha256(bytes)) == expected_sha || error("Unexpected digest for $filename")
    stream = IOBuffer(bytes)
    readline(stream)
    return (split(line, ',') for line in eachline(stream))
end

function agreement_responses(rows)
    return Dict((String(id), Date(date)) => (Date(weather), parse(Float64, t),
                 parse(Float64, q), parse(Float64, value))
                for (_, id, date, weather, t, q, value) in rows)
end

agreement_cell(t, q) = (2 * floor(Int, t / 2), floor(Int, q))

function agreement_metrics(differences, common_weather)
    # Subtracting the full-calendar mean difference is equivalent to separately
    # centring each model at its own mean over the same local reference days.
    local_offset = mean(differences)
    return map((differences, differences[common_weather])) do subset
        (; days=length(subset), fit_centred_rmse=sqrt(mean(abs2, subset)),
           shape_rmse=sqrt(mean(difference -> abs2(difference - local_offset), subset)))
    end
end

function agreement_pairs(support, linear, neural)
    shared_cells = Set((parse(Int, row[1]), parse(Int, row[3])) for row in support if parse(Bool, row[11]))
    expected_keys = Set((location, day) for location in LOCATIONS for day in REFERENCE)
    keys(linear) == keys(neural) == expected_keys || error("Expected complete paired training dates")
    return map(LOCATIONS) do location
        pairs = map(REFERENCE) do day
            weather_day, t, q, a = linear[(location, day)]
            neural_day, nt, nq, b = neural[(location, day)]
            (weather_day, t, q) == (neural_day, nt, nq) && weather_day == day ||
                error("Unmatched zero-lag weather for $location on $day")
            return (b - a, agreement_cell(t, q) in shared_cells)
        end
        (; location, differences=first.(pairs), common=last.(pairs))
    end
end

function write_response_agreement(io, support, linear, neural)
    csv(io, "location_id", "weather_subset", "paired_days", "fit_centred_rmse", "shape_rmse")
    for (; location, differences, common) in agreement_pairs(support, linear, neural)
        metrics = agreement_metrics(differences, common)
        for (subset, stats) in zip(("all", "both_countries"), metrics)
            csv(io, location, subset, stats.days, stats.fit_centred_rmse, stats.shape_rmse)
        end
    end
end

function summarize_response_agreement(archive, output)
    ispath(output) && error("Choose a new output directory")
    started_at = now(UTC)
    support, linear, neural = map(pair -> agreement_rows(archive, pair...), AGREEMENT_INPUTS)
    root = dirname(@__DIR__)
    record = Dict(
        "commit" => readchomp(`git -C $root rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git -C $root --no-optional-locks status --porcelain --untracked-files=no`)),
        "julia" => string(VERSION), "synthetic" => false,
        "input_sha256" => Dict(AGREEMENT_INPUTS), "locations" => collect(LOCATIONS),
        "reference_start" => first(REFERENCE), "reference_end" => last(REFERENCE),
        "variants" => ["linear", "shared_neural"], "hidden_units" => 4, "l2_penalty" => 0.1,
        "lag_days" => 0, "bin_widths_c_g_kg" => [2, 1],
        "bin_interval" => "zero-origin, lower inclusive, upper exclusive",
        "shape_reference" => "each model's mean across all training dates at the same location",
        "started_at_utc" => started_at,
    )
    manifest = joinpath(dirname(Base.active_project()), "Manifest.toml")
    isfile(manifest) && (record["environment_manifest_sha256"] = bytes2hex(open(sha256, manifest)))
    destination = abspath(output)
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "agreement"))
        open(joinpath(result, "agreement.csv"), "w") do io
            write_response_agreement(io, support, agreement_responses(linear), agreement_responses(neural))
        end
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 2 || error("usage: pilot_shared_response_agreement.jl TRAINING_EXPORT_ARCHIVE NEW_OUTPUT_DIR")
    summarize_response_agreement(ARGS...)
end
