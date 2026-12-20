#!/usr/bin/env julia
using TOML
include("pilot_weather_directions.jl")

function write_training_weather_support(io, weather, temperature_bin_c, specific_humidity_bin_g_kg)
    min(temperature_bin_c, specific_humidity_bin_g_kg) > 0 ||
        throw(ArgumentError("Use positive integer bin widths"))

    counts = Dict{Tuple{Int,Int},Vector{Int}}()
    for (index, id) in enumerate(LOCATIONS)
        series = weather[id]
        for date in REFERENCE
            temperature, humidity = get(series, date) do
                error("Missing training weather for $id on $date")
            end
            cell = (floor(Int, temperature / temperature_bin_c),
                    floor(Int, humidity / specific_humidity_bin_g_kg))
            days = get!(() -> zeros(Int, length(LOCATIONS)), counts, cell)
            days[index] += 1
        end
    end

    temperature_min, temperature_max = extrema(first, keys(counts))
    humidity_min, humidity_max = extrema(last, keys(counts))
    location_columns = map(id -> lowercase(replace(id, '-' => '_')) * "_days", LOCATIONS)
    csv(io, "temperature_lower_c", "temperature_upper_c",
        "specific_humidity_lower_g_kg", "specific_humidity_upper_g_kg",
        location_columns..., "japan_location_days", "us_location_days",
        "occupied_in_both_countries")
    empty_cell = zeros(Int, length(LOCATIONS))
    japan_indices = findall(is_japan, LOCATIONS)
    for t in temperature_min:temperature_max, q in humidity_min:humidity_max
        days = get(counts, (t, q), empty_cell)
        japan_days = sum(days[index] for index in japan_indices)
        us_days = sum(days) - japan_days
        csv(io, t * temperature_bin_c, (t + 1) * temperature_bin_c,
            q * specific_humidity_bin_g_kg, (q + 1) * specific_humidity_bin_g_kg,
            days..., japan_days, us_days, japan_days > 0 && us_days > 0)
    end
end

function map_training_weather_support(path, output, temperature_bin_c=2, specific_humidity_bin_g_kg=1)
    ispath(output) && error("Choose a new output directory")
    started_at = now(UTC)
    weather = read_weather(path)
    root = dirname(@__DIR__)
    record = Dict(
        "commit" => readchomp(Cmd(`git rev-parse HEAD`; dir=root)),
        "tracked_changes" => !isempty(readchomp(Cmd(`git --no-optional-locks status --porcelain --untracked-files=no`; dir=root))),
        "julia" => string(VERSION),
        "synthetic" => false,
        "regional_sha256" => REGIONAL_SHA,
        "locations" => collect(LOCATIONS),
        "reference_start" => first(REFERENCE),
        "reference_end" => last(REFERENCE),
        "lag_days" => 0,
        "temperature_bin_c" => temperature_bin_c,
        "specific_humidity_bin_g_kg" => specific_humidity_bin_g_kg,
        "bin_origin" => [0, 0],
        "bin_interval" => "lower inclusive, upper exclusive",
        "started_at_utc" => started_at,
    )
    manifest = joinpath(dirname(Base.active_project()), "Manifest.toml")
    isfile(manifest) && (record["environment_manifest_sha256"] = bytes2hex(open(sha256, manifest)))

    parent = dirname(abspath(output))
    mkpath(parent)
    mktempdir(parent) do temp
        scratch = mkdir(joinpath(temp, "support"))
        open(joinpath(scratch, "training_weather_support.csv"), "w") do io
            write_training_weather_support(io, weather, temperature_bin_c, specific_humidity_bin_g_kg)
        end
        record["finished_at_utc"] = now(UTC)
        open(joinpath(scratch, "run.toml"), "w") do io
            TOML.print(io, record; sorted=true)
        end
        mv(scratch, output)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) in (2, 4) ||
        error("usage: pilot_training_weather_support.jl REGIONAL_CSV NEW_OUTPUT_DIR [TEMPERATURE_BIN_C SPECIFIC_HUMIDITY_BIN_G_KG]")
    map_training_weather_support(ARGS[1], ARGS[2], parse.(Int, ARGS[3:end])...)
end
