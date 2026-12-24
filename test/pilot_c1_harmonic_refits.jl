using Test
include("../scripts/pilot_c1_harmonic_refits.jl")

@testset "C1 target calibration record" begin
    config = Dict("log_bounds" => [-4.0, 4.0], "score_atol" => 1e-6)
    japan = [JapanObservation(count, SentinelSites(1, ReportingUnknown)) for count in [9, 10, 11]]
    result = c1_calibrate(config, japan, fill(NB2(5.0, 10.0), length(japan)))
    @test result["available"] === true
    @test result["log_multiplier"] ≈ log(2)
    @test c1_calibrate(config, japan, fill(NB2(1e-10, 10.0), length(japan)))["available"] === false

    us = [USObservation(PCR, count, ReportedTests(PCR, 20)) for count in [4, 5, 6]]
    result = c1_calibrate(config, us, fill(BetaBinomialPositivity(0.1, 50.0), length(us)))
    @test result["available"] === true
    @test result["log_multiplier"] > 0
    @test result["log_likelihood_upper_bound"] - result["log_likelihood"] <= config["score_atol"]
end
