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

function write_pooling_grid(io, weather)
    reference = weather_reference(weather, LOCATIONS)
    blocks = map(LOCATIONS) do id
        last_day = last(training_starts(id)) + Day(6)
        feature_block(weather, id, opening(id):Day(1):last_day, reference)
    end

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

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 1 || error("usage: pilot_pooling_contrast_grid.jl REGIONAL_CSV")
    write_pooling_grid(stdout, read_weather(only(ARGS)))
end
