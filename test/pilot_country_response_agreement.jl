module CountryResponseAgreementTests
using Test
using RSVSeasonality: climate_response
include("../scripts/pilot_country_response_agreement.jl")

@testset "Matched country response contrasts" begin
    centre, scale = [1.0, 5.0], [2.0, 0.5]
    anchor, point = (-0.5, 4.2), (3.2, 5.9)
    z = (hcat(collect(anchor), collect(point)) .- centre) ./ scale
    basis = climate_response([1 0 0 1; 0.5 0.5 0 0.25], z, z) -
            climate_response([1 0 0 1; 0.5 0.5 0 0.5], z, z)
    @test fixed_mixed_log_ratio(point..., anchor, centre, scale, -0.25) ≈ basis[2] - basis[1]
    @test iszero(fixed_mixed_log_ratio(anchor..., anchor, centre, scale, -0.25))

    fixed = Dict((-2, 4) => ([-1.0, -1.0], Float64[], [0.0], [0.0, 0.0, 0.0]),
                 (2, 5) => (Float64[], [1.0], [1.0], Float64[]),
                 (4, 6) => ([1.0], Float64[], Float64[], Float64[]))
    neural = Dict((-2, 4) => ((2, 0, 1, 3), -2.0), (2, 5) => ((0, 1, 1, 0), -1.0),
                  (4, 6) => ((1, 0, 0, 0), nothing))
    support = [split("-2,0,4,5,2,0,1,3,2,4,true", ','),
               split("2,4,5,6,0,1,1,0,1,1,true", ','),
               split("4,6,6,7,1,0,0,0,1,0,false", ',')]
    rows = compare_country_cells(fixed, neural, support)
    @test length(rows) == 2
    @test first(rows).fixed_ratio == -0.5 # Each country supplies half the weight.
    stats = country_agreement(rows)
    @test stats.same_sign == stats.both_negative == 1
    @test stats.fixed_positive_neural_negative == 1
    @test stats.fixed_median == 0.25
    @test stats.rms_difference ≈ sqrt((1.5^2 + 2.0^2) / 2)
    neural[(-2, 4)] = ((1, 1, 1, 3), -2.0)
    @test_throws ErrorException compare_country_cells(fixed, neural, support)
end
end
