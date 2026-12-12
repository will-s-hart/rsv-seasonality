#!/usr/bin/env julia
# Compare the two lag-zero fixed features on the baseline propagation calendar.
using TOML
include("pilot_weather_directions.jl")

const CELL_HEADER = "location_id,time_zone,latitude,longitude,allocated_residents,date,temperature_c,specific_humidity_g_kg"

function spatial_features(t, q, ref)
    x = (t - ref.centre[1]) / ref.scale[1]
    y = (q - ref.centre[2]) / ref.scale[2]
    # The common training-reference centring cancels in each difference.
    return tanh(x), tanh((x + y) / 2)
end

function spatial_gaps(stream, weather, ref, dates)
    readline(stream) == CELL_HEADER || error("Unexpected cell-day header")
    # Accumulate resident mass, temperature, humidity and both features by date.
    sums = Dict(id => zeros(5, length(days)) for (id, days) in dates)
    for line in eachline(stream)
        id, clock, lat, lon, population, day, temperature, humidity = split(line, ',')
        haskey(dates, id) || continue
        index = Dates.value(Date(day) - first(dates[id])) + 1
        1 <= index <= length(dates[id]) || continue
        residents = parse(Float64, population)
        t, q = parse(Float64, temperature), parse(Float64, humidity)
        x, z = spatial_features(t, q, ref)
        # Each input row carries its own clock-specific population, including
        # both rows at a shared Region 5 centre.
        totals = sums[id]
        for (i, value) in enumerate((1, t, q, x, z))
            totals[i, index] += residents * value
        end
    end

    rows = NamedTuple[]
    for id in sort(collect(keys(dates)))
        for (index, day) in enumerate(dates[id])
            mass, t_sum, q_sum, x_sum, z_sum = sums[id][:, index]
            mass > 0 || error("Missing residents for $id on $day")
            t, q = weather[id][day]
            max(abs(t_sum / mass - t), abs(q_sum / mass - q)) <= 1.01e-9 ||
                error("Cell means disagree with regional weather for $id on $day")
            x, z = spatial_features(t, q, ref)
            push!(rows, (; id, day, delta_x=x_sum / mass - x, delta_z=z_sum / mass - z))
        end
    end
    return rows
end

function write_spatial_gaps(io, regional, cells, target)
    ids = retained_locations(target)
    weather = read_weather(regional)
    ref = weather_reference(weather, ids)
    dates = Dict(id => opening(id):Day(1):(last(training_starts(id)) + Day(6)) for id in ids)
    manifest = TOML.parsefile(joinpath(@__DIR__, "..", "data", "analysis-inputs.toml"))
    pin = manifest["unresolved"]["climate"]["sha256"]["cell_daily.csv.gz"]
    bytes2hex(open(sha256, cells)) == pin || error("Cell-day archive digest mismatch")
    rows = open(`gzip -dc -- $(abspath(cells))`, "r") do stream
        spatial_gaps(stream, weather, ref, dates)
    end
    println(io, "target,location_id,date,delta_x,delta_z")
    for row in rows
        csv(io, target, row.id, row.day, row.delta_x, row.delta_z)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 3 || error("usage: pilot_spatial_feature_gaps.jl REGIONAL_CSV CELL_DAILY_GZ TARGET")
    write_spatial_gaps(stdout, ARGS...)
end
