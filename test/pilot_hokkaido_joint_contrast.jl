using Test
include("../scripts/pilot_hokkaido_joint_contrast.jl")

@testset "Fixed joint feature split for Hokkaido" begin
    days = Date(2013, 1, 1):Day(1):Date(2013, 3, 11)
    demo = constant_demography(100_000.0, length(days); births_per_day=5)
    weeks = [i:i+6 for i in 1:7:length(days)]
    japan = [JapanObservation(3i, SentinelSites(25 + 4i, ReportingUnknown)) for i in eachindex(weeks)]
    pcr = [USObservation(PCR, 2i, ReportedTests(PCR, 100 + i)) for i in eachindex(weeks)]
    raw = map(enumerate(IDS)) do (j, id)
        features = [sin(t / (8 + 2k) + j) for k in 1:2, t in eachindex(days)]
        observations = Geo.is_japan(id) ? japan : pcr
        constants = Geo.is_japan(id) ? zeros(length(weeks)) :
            [observation_loglikelihood(o, BinomialPositivity(0.5)) + o.denominator.tests * log(2) for o in pcr]
        (; id, days, weeks, demo, features, observations, constants)
    end
    country = training_fit_panel(raw, "fixed_mixed")
    hokkaido = hokkaido_split_panel(country)
    @test [row.weights for row in hokkaido] == [1:2, [1, 3], [1, 3], [1, 3]]
    @test hokkaido_split_panel(reverse(country)) == reverse(hokkaido)

    decode = training_decoder(3, length(IDS), true, true)
    z = vcat([0.2, -0.35, 0.14], repeat([-0.3, 0.25, -0.8, 0.5], 4), [-0.55, 0.35])
    fit = decode(z)
    for (country_row, hokkaido_row, nuisance) in zip(country, hokkaido, fit.locals)
        @test country_row.features === hokkaido_row.features
        @test country_row.observations === hokkaido_row.observations
        actual, _ = fit_expected_reports(hokkaido_row, fit.weights, nuisance, true)
        expected, _ = fit_expected_reports(country_row, fit.weights, nuisance, true)
        if country_row.id == "JP-47"
            expected, _ = fit_expected_reports(country_row, fit.weights[[1, 3, 3]], nuisance, true)
        end
        @test actual == expected
    end

    loss(x) = training_objective(hokkaido, decode(x), true)
    equality = copy(z)
    equality[3] = equality[2]
    @test loss(equality) == training_objective(country, decode(equality), true)
    finite = map(eachindex(z)) do i
        step = zeros(length(z))
        step[i] = 1e-5
        return (loss(z + step) - loss(z - step)) / 2e-5
    end
    @test ForwardDiff.gradient(loss, z) ≈ finite atol=2e-6 rtol=1e-5

    @test_throws ArgumentError hokkaido_split_panel(country; partner="JP-47")
    @testset "Balanced split with Hokkaido and $partner" for (partner, expected_weights) in (
        ("hhs1", [1:2, [1, 3], 1:2, [1, 3]]),
        ("hhs5", [1:2, [1, 3], [1, 3], 1:2]),
    )
        split = hokkaido_split_panel(country; partner)
        @test [row.weights for row in split] == expected_weights
        @test hokkaido_split_panel(reverse(country); partner) == reverse(split)
        balanced_loss(x) = training_objective(split, decode(x), true)
        @test balanced_loss(equality) == training_objective(country, decode(equality), true)
        finite_difference = map(eachindex(z)) do i
            step = zeros(length(z))
            step[i] = 1e-5
            return (balanced_loss(z + step) - balanced_loss(z - step)) / 2e-5
        end
        @test ForwardDiff.gradient(balanced_loss, z) ≈ finite_difference atol=2e-6 rtol=1e-5
    end
end
