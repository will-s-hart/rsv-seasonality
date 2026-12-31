using Test
include("../scripts/m12_immunity_profile.jl")

@testset "Refit the likelihood at fixed immunity durations" begin
    BLAS.set_num_threads(1)
    rows = monotonic_example(; locations=2, prefectures=1, through=Date(2014, 12, 31))
    network = ClimateNetwork(2; direction=:decreasing)
    settings = (; smoothing=1.0, ridge=0.1)
    profile = immunity_profile(rows, network, (400, 300); starts=2, settings...)
    @test [p.duration for p in profile] == [300, 400]
    @test all(p -> p.qualified, profile)
    @test length(profile[1].result.runs) == 2
    @test length(profile[2].result.runs) == 3
    @test profile[2].warm_start_days == 300
    @test minimum(p -> p.loss, profile) == 0
    @test profile[1].result.fit.locals != profile[2].result.fit.locals
    for p in profile
        problem = m10_problem(rows, network; immunity_days=p.duration, settings...)
        @test p.result.immunity_days ≈ p.duration
        @test p.result.fit.score ≈ -problem(p.result.fit.z) atol=1e-8 rtol=0
        @test p.result.fit.score < p.result.loglikelihood
        mass = sum(zip(rows, p.result.predictions)) do (row, predictions)
            @test length(predictions.expected) == length(row.weeks)
            shape = training_location_shape(p.result.fit.shape, row)
            sum(zip(row.observations, predictions.expected)) do (obs, mean)
                law = obs isa JapanObservation ? NB2(mean, shape) :
                      BetaBinomialPositivity(mean / obs.denominator.tests, p.result.fit.concentration)
                observation_loglikelihood(obs, law)
            end
        end
        @test p.result.loglikelihood ≈ mass atol=1e-8 rtol=0
    end
    for invalid in ((), (300, 300), (300, Inf), (0,), (true,))
        @test_throws ArgumentError immunity_profile(rows, network, invalid)
    end
end
