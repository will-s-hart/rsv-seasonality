#!/usr/bin/env julia
# Baseline all-location weather scales for the two nested pooling comparisons.
include("pilot_weather_directions.jl")

# Maximum change in c'β for a unit within-location RMS change in Xβ.
# Equivalently, its reciprocal is the minimum RMS cost of a unit contrast.
function contrast_per_rms(matrix, contrast)
    factor = svd(matrix)
    tolerance = maximum(size(matrix)) * eps(eltype(factor.S)) * first(factor.S)
    count(>(tolerance), factor.S) == size(matrix, 2) ||
        throw(ArgumentError("Expected a full-rank all-location weather design"))
    return sqrt(size(matrix, 1)) * norm((factor.Vt * contrast) ./ factor.S)
end

function training_feature_blocks(weather)
    reference = weather_reference(weather, LOCATIONS)
    return map(LOCATIONS) do id
        last_day = last(training_starts(id)) + Day(6)
        feature_block(weather, id, opening(id):Day(1):last_day, reference)
    end
end

function write_pooling_grid(io, weather)
    blocks = training_feature_blocks(weather)

    csv(io, "design", "us_minus_japan_weight", "lag_days", "location_days",
        "signed_daily_rms", "coefficient_difference")
    for (design, weight, contrast) in ((:mixed, "joint", [0, -1, 1]),
                                      (:separate, "temperature", [-1, 0, 1, 0]))
        matrix = reduce(vcat, [design_block(b, is_japan(id), design)
                               for (id, b) in zip(LOCATIONS, blocks)])
        scale = contrast_per_rms(matrix, contrast)
        for rms in (-0.020, -0.010, 0.0, 0.010, 0.020)
            csv(io, design, weight, 0, size(matrix, 1), rms, scale * rms)
        end
    end
end

# A and B contain the two centred features at the first and second locations.
# Parameterise their weights as common - difference/2 and common + difference/2.
function within_country_directions(a, b)
    common = vcat(a, b)
    difference = vcat(-a, b) / 2
    fit = svd(common)
    tolerance = maximum(size(common)) * eps(eltype(fit.S)) * first(fit.S)
    basis = fit.U[:, fit.S .> tolerance]
    residual = difference - basis * (basis' * difference)
    directions = svd(residual)
    return (; directions, tolerance)
end

function write_within_country_grid(io, weather)
    blocks = training_feature_blocks(weather)
    total_days = sum(block -> size(block, 1), blocks)
    csv(io, "first_location", "second_location", "lag_days", "location_days",
        "direction", "temperature_component", "joint_component", "singular_value",
        "rank_tolerance", "supported", "daily_rms_per_unit", "step_for_0.010_rms")
    for (a, b) in ((1, 2), (3, 4))
        fit = within_country_directions(blocks[a], blocks[b])
        for (i, value) in enumerate(fit.directions.S)
            vector = fit.directions.V[:, i]
            vector[argmax(abs.(vector))] < 0 && (vector = -vector)
            supported = value > fit.tolerance
            rms = value / sqrt(total_days)
            csv(io, LOCATIONS[a], LOCATIONS[b], 0, total_days, i,
                vector[1], vector[2], value, fit.tolerance, supported, rms,
                supported ? 0.010 / rms : "")
        end
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    if length(ARGS) == 1
        write_pooling_grid(stdout, read_weather(only(ARGS)))
    elseif length(ARGS) == 2 && ARGS[2] == "--within-country"
        write_within_country_grid(stdout, read_weather(ARGS[1]))
    else
        error("usage: pilot_pooling_contrast_grid.jl REGIONAL_CSV [--within-country]")
    end
end
