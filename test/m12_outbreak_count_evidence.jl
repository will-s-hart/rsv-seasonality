using Test

include(joinpath(@__DIR__, "..", "scripts", "m12_outbreak_count_evidence.jl"))
using .M12OutbreakCountEvidence: one_two_order, count_evidence, country_summary

@testset "Evidence from matched annual outbreak counts" begin
    @test one_two_order((1, 2)) == (1, 2)
    @test one_two_order((2, 1)) == (2, 1)
    @test isnothing(one_two_order((2, 2)))
    @test isnothing(one_two_order((0, 2)))
    @test isnothing(one_two_order((missing, 2)))

    # A zero ties, as does a count unseen in either forecast. Each gets half
    # credit. Only the threshold at one distinguishes the two score estimates.
    forecast_one = Dict(0 => 1, 1 => 2, 3 => 1)
    forecast_two = Dict(0 => 1, 2 => 2, 3 => 1)
    observed = Dict(0 => 1, 1 => 2, 4 => 1)
    @test count_evidence(forecast_one, forecast_two, observed, 4) == (; correct=0.75, gain=0.25)
    @test count_evidence(forecast_two, forecast_one, observed, 4) == (; correct=0.25, gain=-0.25)

    summary = country_summary([
        (; decreasing_expected_count=0, nonmonotonic_expected_count=2, one_scenario=missing),
        (; decreasing_expected_count=missing, nonmonotonic_expected_count=missing, one_scenario=missing),
    ])
    @test summary.eligible == 1 && summary.unavailable == 1 && summary.matched == 0
    @test ismissing(summary.balanced_accuracy)
end
