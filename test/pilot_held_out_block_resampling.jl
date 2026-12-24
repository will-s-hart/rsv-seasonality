module PilotHeldOutBlockResamplingTests
using Test, Dates

include(joinpath(@__DIR__, "..", "scripts", "pilot_held_out_block_resampling.jl"))

@testset "Held-out block resampling on synthetic weekly differences" begin
    # The last US block is short. The 52nd scored week belongs to 2019 by its midpoint.
    starts = range(Date(2018, 1, 7); step=Week(1), length=103)
    weeks = [("hhs1", date, date + Day(6)) for date in starts]
    differences = vcat(fill(1, 91), fill(2, 12))
    draws = hcat(fill(1, 8), collect(1:8), fill(8, 8))
    result = summarize_block_differences(weeks, differences, draws)
    @test result.total == 115
    @test result.annual == (51, 64)
    @test all(isapprox.(result.resampling, (104.55, 188.15); atol=1e-12, rtol=0))
    @test result.leave_one_out == (78, 89)
    @test includes_zero((-1.0, 0.0))
    @test !includes_zero((-2.0, -1.0))
    @test !includes_zero((1.0, 2.0))
end

end
