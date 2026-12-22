module PilotSharedResponseChangesTests
using Test
include("../scripts/pilot_shared_response_changes.jl")

@testset "Observed daily response changes" begin
    dates = Date(2016, 2, 28) .+ Day.([0, 1, 2, 3, 5])
    location = "JP-01"
    linear = Dict(
        (location, dates[1]) => (dates[1], -0.1, 1.9, 20.0),
        (location, dates[2]) => (dates[2], -0.1, 1.1, 21.0),
        (location, dates[3]) => (dates[3], 2.0, 1.1, 20.5),
        (location, dates[4]) => (dates[4], -0.1, 1.1, 20.0),
        (location, dates[5]) => (dates[5], -0.1, 1.1, 50.0),
    )
    neural = Dict(
        (location, day) => (linear[(location, day)][1:3]..., value)
        for (day, value) in zip(reverse(dates), [7.0, 8.0, 8.0, 9.0, 7.0])
    )

    changes = daily_response_changes(linear, neural, Set([(-2, 1)]), location, dates)
    @test changes == [
        (linear=1.0, neural=2.0, shared=true),
        (linear=-0.5, neural=-1.0, shared=false),
        (linear=-0.5, neural=0.0, shared=false),
    ]
    @test change_sign_counts(changes, 1e-7) == (same_sign=2, opposite_sign=0, ties=1)
    @test change_sign_counts(
        [(linear=-1e-7, neural=1.0), (linear=-0.01, neural=1.0), (linear=-0.02, neural=0.02)],
        0.01,
    ) == (same_sign=0, opposite_sign=1, ties=2)

    neural[(location, dates[2])] = (dates[2], -0.1, 1.2, 9.0)
    @test_throws ErrorException daily_response_changes(linear, neural, Set([(-2, 1)]), location, dates)
end

end
