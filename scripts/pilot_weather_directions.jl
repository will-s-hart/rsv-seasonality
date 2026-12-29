#!/usr/bin/env julia
# Baseline retained-training weather geometry. See Reports/2026-12-08_2_torkel_codex.md at the pre-reset-archive tag.
using Dates
using LinearAlgebra
using SHA
using TOML
using Statistics
using RSVSeasonality: climate_response

const REGIONAL_SHA = "5db82de8f5196456b5637268e15afbfd7759804475458ec26b5754a5a81093c3"
# The historical export uses the same ordered subset as the pinned demography.
const LOCATIONS = let manifest = TOML.parsefile(joinpath(@__DIR__, "..", "data", "analysis-inputs.toml"))
    Tuple(sort!(collect(keys(manifest["pilot_demography"]["sha256"]))))
end
const REFERENCE = Date(2013, 1, 1):Day(1):Date(2016, 12, 31)
const COEFFICIENTS = (shared=("x", "z"), mixed=("x", "Jz", "Uz"),
                      separate=("Jx", "Jz", "Ux", "Uz"))

is_japan(id) = startswith(id, "JP-")
opening(id) = is_japan(id) ? Date(2012, 12, 31) : Date(2012, 12, 30)
function training_starts(id)
    last_start = last(REFERENCE) - Day(6)
    return opening(id) + Week(1):Week(1):last_start
end

function retained_locations(target)
    target == "none" && return LOCATIONS
    target == "japan" && return filter(!is_japan, LOCATIONS)
    target == "us" && return filter(is_japan, LOCATIONS)
    target in LOCATIONS || error("Unknown target: $target")
    return filter(!=(target), LOCATIONS)
end

function read_weather(path; expected_sha256=REGIONAL_SHA)
    bytes = read(path)
    bytes2hex(sha256(bytes)) == expected_sha256 || error("Regional CSV digest mismatch")
    stream = IOBuffer(bytes)
    readline(stream) == "location_id,date,temperature_c,specific_humidity_g_kg" ||
        error("Unexpected regional weather header")
    weather = Dict(id => Dict{Date,NTuple{2,Float64}}() for id in LOCATIONS)
    for line in eachline(stream)
        id, date, temperature, humidity = split(line, ',')
        day = Date(date)
        values = (parse(Float64, temperature), parse(Float64, humidity))
        all(isfinite, values) || error("Non-finite weather for $id on $day")
        haskey(weather[id], day) && error("Duplicate weather for $id on $day")
        weather[id][day] = values
    end
    return weather
end

weather_matrix(series, days) = [series[d][k] for k in 1:2, d in days]

function weather_reference(weather, ids)
    # Complete, equal-length series make the pooled mean location-balanced.
    reference = reduce(hcat, [weather_matrix(weather[id], REFERENCE) for id in ids])
    centre = mean(reference; dims=2)
    scale = std(reference; dims=2, corrected=false)
    all(>(0), scale) || error("Constant weather input in retained training dates")
    return (; centre, scale, standardised=(reference .- centre) ./ scale)
end

function feature_block(weather, id, days, ref)
    standardised = (weather_matrix(weather[id], days) .- ref.centre) ./ ref.scale
    x = climate_response([1 0 0 1], standardised, ref.standardised)
    z = climate_response([0.5 0.5 0 1], standardised, ref.standardised)
    block = hcat(x, z)
    return block .- mean(block; dims=1)
end

function design_block(block, japan, design)
    x, z = eachcol(block)
    j, u = japan, !japan
    design == :shared && return block
    design == :mixed && return hcat(x, j .* z, u .* z)
    design == :separate && return hcat(j .* x, j .* z, u .* x, u .* z)
    error("Unknown pooling design: $design")
end

csv(io, row...) = println(io, join(row, ','))

function write_fold(keys_io, support_io, directions_io, weather, target, lag)
    ids = retained_locations(target)
    ref = weather_reference(weather, ids)
    blocks = map(ids) do id
        weeks = training_starts(id)
        for start in weeks
            csv(keys_io, target, id, start, start + Day(6))
        end
        # One fixed lag maps each native model day to exactly one predictor day.
        days = (opening(id) - Day(lag)):Day(1):(last(weeks) + Day(6) - Day(lag))
        csv(support_io, target, id, lag, first(REFERENCE), last(REFERENCE),
            1 / (length(ids) * length(REFERENCE)), ref.centre[1], ref.centre[2],
            ref.scale[1], ref.scale[2], first(days), last(days), length(days))
        feature_block(weather, id, days, ref)
    end
    for (design, labels) in pairs(COEFFICIENTS)
        matrix = reduce(vcat, [design_block(b, is_japan(id), design) for (b, id) in zip(blocks, ids)])
        factor = svd(matrix)
        tolerance = maximum(size(matrix)) * eps(eltype(matrix)) * first(factor.S)
        rank = count(>(tolerance), factor.S)
        for (i, value) in enumerate(factor.S)
            vector = factor.V[:, i]
            # Choose one sign for display. Tied directions span a subspace.
            vector[argmax(abs.(vector))] < 0 && (vector = -vector)
            for (label, component) in zip(labels, vector)
                csv(directions_io, target, lag, design, rank, tolerance, i, value, label, component)
            end
        end
    end
end

function analyse_weather(path, output, lag)
    0 <= lag <= 7 || error("Use one fixed lag from 0 through 7 days")
    ispath(output) && error("Choose a new output directory")
    weather = read_weather(path)
    parent = dirname(abspath(output))
    mkpath(parent)
    mktempdir(parent) do temp
        scratch = mkdir(joinpath(temp, "diagnostic"))
        open(joinpath(scratch, "weeks.csv"), "w") do weeks
            open(joinpath(scratch, "support.csv"), "w") do support
                open(joinpath(scratch, "directions.csv"), "w") do directions
                    println(weeks, "target,location_id,week_start,week_end")
                    println(support, "target,location_id,lag_days,reference_start,reference_end,reference_day_weight,temperature_mean,humidity_mean,temperature_sd,humidity_sd,first_weather_day,last_weather_day,design_rows")
                    println(directions, "target,lag_days,design,rank,tolerance,direction,singular_value,coefficient,component")
                    for target in ("none", LOCATIONS..., "japan", "us")
                        write_fold(weeks, support, directions, weather, target, lag)
                    end
                end
            end
        end
        open(joinpath(scratch, "run.toml"), "w") do io
            println(io, "julia = \"$(VERSION)\"")
            println(io, "regional_sha256 = \"$REGIONAL_SHA\"")
            println(io, "diagnostic_sha256 = \"", bytes2hex(sha256(read(@__FILE__))), "\"")
            println(io, "lag_days = $lag")
        end
        mv(scratch, output)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 3 || error("usage: pilot_weather_directions.jl REGIONAL_CSV NEW_OUTPUT_DIR LAG_DAYS")
    analyse_weather(ARGS[1], ARGS[2], parse(Int, ARGS[3]))
end
