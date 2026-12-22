module PilotSharedSeasonalResponseTests

using Test
include("../scripts/pilot_shared_seasonal_response.jl")

@testset "Shared seasonal response" begin
    dates = [Date(2013, 1, 1), Date(2013, 1, 2), Date(2013, 2, 1), Date(2014, 1, 1)]
    location = "JP-01"
    weather = [(0.5, 1.3), (-0.5, 1.3), (-0.5, 1.3), (0.5, 1.3)]
    linear = Dict((location, day) => (day, t, q, value) for (day, (t, q), value) in
                  zip(dates, weather, [2.0, 5.0, 8.0, -1.0]))
    neural = Dict((location, day) => (day, t, q, value) for (day, (t, q), value) in
                  reverse(collect(zip(dates, weather, [10.0, 4.0, 3.0, 5.0]))))
    support = Set([(0, 1)])
    jan, feb = seasonal_response_months(support, linear, neural, [location], dates)

    @test jan.month == 1
    @test (jan.days, jan.shared_days, jan.shared_fraction) == (3, 2, 2 / 3)
    @test (jan.linear_reference, jan.neural_reference) == (3.5, 5.5)
    @test jan.linear_mean == 2
    @test jan.linear_centered == -1.5
    @test jan.shared_linear_centered == -3
    @test jan.shared_neural_centered == 2
    @test feb.month == 2 && feb.days == 1 && feb.shared_days == 0
    @test feb.linear_centered == 4.5
    @test ismissing(feb.shared_linear_centered)
    @test ismissing(feb.shared_neural_centered)
    @test isapprox(jan.days * jan.neural_centered + feb.days * feb.neural_centered, 0; atol=1e-12)

    svg = sprint(io -> write_seasonal_curve(io, [jan, feb], :shared_linear_centered, "black", true, identity, identity))
    @test occursin("<circle", svg)
    @test !occursin("<path", svg)  # No segment to a month with no weather in shared cells.

    bad = copy(neural)
    bad[(location, first(dates))] = (first(dates), 0.6, 1.3, 10.0)
    @test_throws ErrorException seasonal_response_months(support, linear, bad, [location], dates)
    delete!(bad, (location, first(dates)))
    @test_throws ErrorException seasonal_response_months(support, linear, bad, [location], dates)
end

end
