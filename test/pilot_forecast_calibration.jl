module PilotForecastCalibrationTests
using Test, RSVSeasonality

include(joinpath(@__DIR__, "..", "scripts", "pilot_forecast_calibration.jl"))

@testset "Forecast calibration on synthetic counts" begin
    sites = SentinelSites(8, ReportingComplete)
    geometric = NB2(4/5, 1)
    obs = JapanObservation(1, sites)
    @test forecast_cdf(obs, geometric) ≈ [0, 5/9, 65/81, 665/729, 6305/6561]
    result = weekly_calibration(obs, geometric)
    @test result.covered50 && result.covered90  # y is the inclusive 50% upper endpoint.
    @test result.width50 == 1
    @test result.width90 == 3
    @test sum(result.pit) ≈ 1
    @test !weekly_calibration(JapanObservation(4, sites), geometric).covered90

    # A uniform beta mixture gives a uniform count on 0:n.
    tests = ReportedTests(PCR, 9)
    uniform = BetaBinomialPositivity(0.5, 2)
    obs = USObservation(PCR, 2, tests)
    @test forecast_cdf(obs, uniform) ≈ collect(0:10) ./ 10
    result = weekly_calibration(obs, uniform)
    @test result.covered50 && result.covered90  # y is the inclusive 50% lower endpoint.
    @test result.width50 == 5
    @test result.width90 == 9
    @test result.pit ≈ [0, 0, 1, 0, 0, 0, 0, 0, 0, 0]

    nonuniform = BetaBinomialPositivity(0.08, 175)
    tests = ReportedTests(PCR, 4000)
    obs = USObservation(PCR, 12, tests)
    cdf = forecast_cdf(obs, nonuniform)
    for k in (0, 12, 250, 400)
        mass = exp(observation_loglikelihood(USObservation(PCR, k, tests), nonuniform))
        @test cdf[k + 2] - cdf[k + 1] ≈ mass rtol=1e-10
    end

    @test pit_bin_weights(0.15, 0.35) ≈ [0, 0.25, 0.5, 0.25, 0, 0, 0, 0, 0, 0]
    @test pit_bin_weights(0.0, 1.0) ≈ fill(0.1, 10)
    @test pit_bin_weights(1.0, 1.0) == [zeros(9); 1]
    @test coverage_distance_90((covered90=89, n=100)) == coverage_distance_90((covered90=91, n=100))
end

end
