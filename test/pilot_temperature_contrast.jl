using Test
include("../scripts/pilot_temperature_contrast.jl")

@testset "Nested fixed-feature temperature contrast" begin
    days = Date(2013, 1, 1):Day(1):Date(2013, 3, 11)
    demo = constant_demography(100_000.0, length(days); births_per_day=5)
    weeks = [i:i+6 for i in 1:7:length(days)]
    japan = [JapanObservation(3i, SentinelSites(25 + 4i, ReportingUnknown)) for i in eachindex(weeks)]
    pcr = [USObservation(PCR, 2i, ReportedTests(PCR, 100 + i)) for i in eachindex(weeks)]
    raw = map(enumerate(zip(("JP-47", "hhs5"), (japan, pcr)))) do (j, (id, observations))
        features = [sin(t / (8 + 2k) + j) for k in 1:2, t in eachindex(days)]
        constants = Geo.is_japan(id) ? zeros(length(weeks)) :
            [observation_loglikelihood(o, BinomialPositivity(0.5)) + o.denominator.tests * log(2) for o in pcr]
        (; id, days, weeks, demo, features, observations, constants)
    end
    mixed = training_fit_panel(raw, "fixed_mixed")
    separate = separate_temperature_panel(mixed)
    @test separate[1].weights == 1:2 && separate[2].weights == 3:4

    z = [0.2, -0.35, 0.14, -0.3, 0.25, -0.8, 0.5, 0.4, -0.7, -0.9, 0.6, -0.55, 0.35]
    decode_mixed = training_decoder(3, 2, true, true)
    mixed_fit = decode_mixed(z)
    mixed_loss(x) = training_objective(mixed, decode_mixed(x), true)
    separate_design = temperature_design(separate, :separate)
    mixed_design = temperature_design(mixed, :mixed)

    @test separate_design * separate_temperature_start(z, 0)[1:4] ≈ mixed_design * z[1:3]
    @test temperature_daily_waning(300) == WANING
    @test temperature_daily_waning(250) > WANING > temperature_daily_waning(375)
    for days in (0, -1, Inf, NaN, true)
        @test_throws ArgumentError temperature_daily_waning(days)
    end
    @test training_objective(mixed, mixed_fit, true; waning=WANING) == mixed_loss(z)
    for days in (250, 375)
        waning = temperature_daily_waning(days)
        @test training_objective(mixed, mixed_fit, true; waning) != mixed_loss(z)
        equality = temperature_profile_decoder(2, 0)(z)
        @test isnothing(check_temperature_equality(mixed, separate, mixed_fit, equality; waning))
    end
    for (difference, days) in ((0.0, 300), (-0.19, 250), (0.19, 375))
        waning = temperature_daily_waning(days)
        decode_profile = temperature_profile_decoder(2, difference)
        fit = decode_profile(z)
        @test dot(TEMPERATURE_CONTRAST, fit.weights) ≈ difference
        @test mixed_temperature_start(separate_temperature_start(z, difference)) ≈ z
        @test fit.locals == mixed_fit.locals
        @test fit.shape == mixed_fit.shape
        @test fit.concentration == mixed_fit.concentration

        loss(x) = training_objective(separate, decode_profile(x), true; waning)
        ad = ForwardDiff.gradient(loss, z)
        fd = map(eachindex(z)) do k
            step = zeros(length(z))
            step[k] = 1e-5
            (loss(z + step) - loss(z - step)) / 2e-5
        end
        @test ad ≈ fd atol=2e-6 rtol=1e-5
    end
    decode_equality = temperature_profile_decoder(2, 0)
    equality_loss(x) = training_objective(separate, decode_equality(x), true)
    @test isnothing(check_temperature_equality(mixed, separate, mixed_fit, decode_equality(z)))
    @test equality_loss(z) == mixed_loss(z)
    @test ForwardDiff.gradient(equality_loss, z) == ForwardDiff.gradient(mixed_loss, z)
end
