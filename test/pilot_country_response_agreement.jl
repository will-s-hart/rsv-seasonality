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

@testset "Four-location support preserves country weights" begin
    fixed = Dict((0, 0) => (fill(-1.0, 10), fill(1.0, 30), fill(0.0, 10), fill(0.0, 10)),
                 (2, 1) => (fill(-1.0, 9), fill(-1.0, 10), fill(-1.0, 10), fill(-1.0, 10)),
                 (4, 2) => (fill(-1.0, 20), Float64[], fill(-1.0, 10), fill(-1.0, 10)))
    neural = Dict((0, 0) => ((10, 30, 10, 10), 0.5), (2, 1) => ((9, 10, 10, 10), 0.5),
                  (4, 2) => ((20, 0, 10, 10), -0.5))
    support = [split("0,2,0,1,10,30,10,10", ','), split("2,4,1,2,9,10,10,10", ','),
               split("4,6,2,3,20,0,10,10", ',')]
    rows = compare_country_cells(fixed, neural, support)
    @test all(row -> row.min_days >= 10, rows)
    @test length(rows) == 3
    all_locations = location_agreement(rows, 1)
    @test all_locations.cells == 2
    @test all_locations.same_sign == 1
    @test all_locations.location_days == [19, 40, 20, 20]
    @test (all_locations.fixed_min, all_locations.fixed_max) == (-1.0, 0.25)
    dense = location_agreement(rows, 10)
    @test dense.cells == dense.both_positive == 1
    @test dense.location_days == [10, 30, 10, 10]
    @test dense.rms_difference == 0.25

    output = IOBuffer()
    write_location_agreement(output, rows, (1, 10))
    header, _, data = split(chomp(String(take!(output))), '\n')
    @test endswith(header, "JP-01_days,JP-47_days,hhs1_days,hhs5_days")
    @test endswith(data, ",10,30,10,10")
end
end
