module PilotSpatialFeatureGapTests
using Test
include("../scripts/pilot_spatial_feature_gaps.jl")

@testset "Resident weighting before and after the two climate features" begin
    day = Date(2013, 1, 1)
    dates = Dict("hhs5" => day:Day(1):day + Day(1))
    ref = (; centre=[0.0, 0.0], scale=[1.0, 1.0])
    weather = Dict("hhs5" => Dict(day => (1.5, 0.0), day + Day(1) => (2.0, 0.0)))
    # One centre, two local clocks and unequal allocated populations.
    cells = join([CELL_HEADER,
        "hhs5,America/Chicago,41,-86,1,2013-01-01,0,0",
        "hhs5,America/Chicago,41,-86,1,2013-01-02,2,0",
        "hhs5,America/New_York,41,-86,3,2013-01-01,2,0",
        "hhs5,America/New_York,41,-86,3,2013-01-02,2,0"], '\n')
    gaps = spatial_gaps(IOBuffer(cells), weather, ref, dates)
    @test [r.day for r in gaps] == [day, day + Day(1)]
    @test gaps[1].delta_x ≈ 3 * tanh(2) / 4 - tanh(1.5)
    @test gaps[1].delta_z ≈ 3 * tanh(1) / 4 - tanh(0.75)
    @test gaps[2].delta_x ≈ 0 atol=1e-15
    @test gaps[2].delta_z ≈ 0 atol=1e-15
    wrong_weights = replace(cells, "New_York,41,-86,3" => "New_York,41,-86,1")
    @test_throws ErrorException spatial_gaps(IOBuffer(wrong_weights), weather, ref, dates)
end
end
