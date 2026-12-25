using Test
include("../scripts/pilot_c6_borrowed_slopes.jl")

@testset "Borrowed slopes stay fixed in the target likelihood" begin
    raw = [-0.02, 0.03]
    scale = [8.0, 3.0]
    weather = permutedims(hcat(6 .* sin.(1:28), 3 .* cos.(1:28)))
    features = weather ./ scale
    @test (raw .* scale)' * features ≈ raw' * weather

    for (id, is_japan) in (("JP-01", true), ("hhs1", false))
        observations = [is_japan ? JapanObservation(y, SentinelSites(10, ReportingUnknown)) :
                        USObservation(PCR, y, ReportedTests(PCR, 80)) for y in (4, 6, 3, 5)]
        constants = [obs isa JapanObservation ? 0.0 :
                     observation_loglikelihood(obs, BinomialPositivity(0.5)) +
                     obs.denominator.tests * log(2) for obs in observations]
        row = (; id, features, weights=1:2, demo=Demography(fill(100_000.0, 29), zeros(28)),
               weeks=[first:first+6 for first in 1:7:28], observations, constants)
        decode = c6_decoder(raw, scale, 1, is_japan)
        point = [0.1, -0.1, 0.2, 0.05, -0.2]
        @test decode(point).weights == raw .* scale
        @test decode(point .+ 0.1).weights == decode(point).weights
        @test (decode(point).shape !== nothing) == is_japan
        @test (decode(point).concentration !== nothing) == !is_japan

        objective(z) = training_objective([row], decode(z), is_japan)
        gradient = ForwardDiff.gradient(objective, point)
        finite_difference = map(eachindex(point)) do i
            plus, minus = copy(point), copy(point)
            plus[i] += 1e-5
            minus[i] -= 1e-5
            (objective(plus) - objective(minus)) / 2e-5
        end
        @test gradient ≈ finite_difference rtol=1e-5 atol=1e-7
    end
end
