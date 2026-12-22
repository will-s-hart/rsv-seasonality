module PilotSharedResponseSlopesTests
using Test
include("../scripts/pilot_shared_response_slopes.jl")

@testset "Shared response partial slopes" begin
    # Unequal physical scales catch a swapped derivative axis or missing chain-rule factor.
    units = [0.3 -0.7 0.2 0.8; 1.1 0.4 -0.2 -0.5]
    weather = [8.0 18.0 5.0; 3.0 14.0 4.0]
    centre, scale = [12.0, 8.0], [10.0, 4.0]
    reference = (weather .- centre) ./ scale
    response(x) = climate_response(units, (x .- centre) ./ scale, reference)
    slopes = neural_weather_slopes(units, weather, centre, scale)
    @test maximum(check_slope_differences(response, weather, slopes)) < 1e-9
    @test slopes ≈ neural_weather_slopes(big.(units), big.(weather), big.(centre), big.(scale))
    @test_throws ErrorException check_slope_differences(response, weather, reverse(slopes; dims=1))

    stats = slope_statistics(fill(-0.1, 4), [-0.4, SLOPE_ZERO, -SLOPE_ZERO, 0.1])
    @test (stats.same, stats.opposite, stats.any_zero) == (1, 1, 2)
    @test (stats.negative, stats.zero, stats.positive) == (1, 2, 1)
    @test stats.quantiles[2] == 0
end

end
