using RSVSeasonality, Test
using Random: Xoshiro

include(joinpath(@__DIR__, "..", "scripts", "m12_second_outbreak_evidence.jl"))
using .M12SecondOutbreakEvidence: calibrated_cutoff, draw_gains, expected_pair, schedule_observation, weekly_gain

@testset "Weekly evidence for an added outbreak" begin
    starts = collect(-125:7:491)
    days = 1:365
    for (country, exposure, baseline, first_height, dispersion) in
        ((:JP, 140, 0.09, 1.4, 4), (:US, 300, 0.009, 0.15, 80))
        schedule = fill(schedule_observation(Val(country), exposure), length(starts))
        for ratio in (0.10, 0.25, 0.50)
            pair = expected_pair(starts, schedule, days, baseline, first_height, ratio, dispersion)
            first_week = searchsortedfirst(starts, first(days) - 3)
            @test pair.changed == (first_week + 25):(first_week + 33)
            @test isapprox(pair.expected_ratio, ratio; rtol=0.04)
            @test pair.extra_reports ≈ 5 * exposure * (ratio * first_height - baseline)
            @test all(i -> pair.one[i] == pair.two[i], setdiff(eachindex(starts), pair.changed))
            @test draw_gains(Xoshiro(12), schedule[end:end], pair.one[end:end], pair.two[end:end],
                             pair.one[end:end], 3) == zeros(3)
        end
        # Missing an exposure within the required calendar makes the annual count unavailable.
        keep = setdiff(eachindex(starts), [searchsortedfirst(starts, first(days))])
        @test_throws ErrorException expected_pair(starts[keep], schedule[keep], days, baseline,
                                                   first_height, 0.25, dispersion)
    end

    @test weekly_gain(schedule_observation(Val(:JP), 140), NB2(1, 1), NB2(2, 1)) ≈ log(2 / 3)
    @test weekly_gain(schedule_observation(Val(:US), 2), BetaBinomialPositivity(0.25, 2),
                      BetaBinomialPositivity(0.5, 2)) ≈ log(8 / 15)

    gains = reverse(collect(1:39))
    @test calibrated_cutoff(gains, 1 // 20) == 38
    @test gains[1] == 39
    @test_throws ArgumentError calibrated_cutoff([1.0], 1 // 20)
    @test_throws ArgumentError calibrated_cutoff([ones(18); Inf], 1 // 20)
end
