module PilotFixedHiddenCountryProfileTests

using Test
include("../scripts/pilot_fixed_hidden_country_profile.jl")

@testset "Country profile fixes the hidden layer and signed deviations" begin
    days = Date(2013, 1, 1):Day(1):Date(2013, 2, 11)
    demo = constant_demography(100_000.0, length(days); births_per_day=5)
    weeks = [i:i+6 for i in 1:7:length(days)]
    weather = [sin(i / (7 + 2k)) for k in 1:2, i in eachindex(days)]
    reference = hcat(weather, weather .+ [0.2, -0.4])
    ids = ("JP-01", "hhs1")
    raw = map(ids) do id
        japan = Geo.is_japan(id)
        observations = japan ?
            [JapanObservation(2i, SentinelSites(25 + i, ReportingUnknown)) for i in eachindex(weeks)] :
            [USObservation(PCR, 3i, ReportedTests(PCR, 100 + i)) for i in eachindex(weeks)]
        constants = japan ? zeros(length(weeks)) :
            [observation_loglikelihood(o, BinomialPositivity(0.5)) + o.denominator.tests * log(2)
             for o in observations]
        (; id, days, weeks, demo, standardised_weather=weather, observations, constants)
    end
    hidden = [0.3, -0.4, 0.2, 0.5, -0.1, 0.2]
    shared = [0.7, -0.2]
    deviation = [0.1, -0.25]
    weights = vcat(hidden, shared, deviation)
    fitted = training_fit_panel(raw, "country_mixed_neural"; hidden_units=2, reference)
    panel = fixed_hidden_country_panel(fitted, weights)
    locals = [[log(1.8), 0.55, log(1e-3), -6.0], [log(1.5), 0.45, log(1e-4), -4.0]]
    shape, concentration = 12.0, 150.0
    parameters = Dict("weights" => weights, "japan_nb2_shape" => shape,
                      "pcr_concentration" => concentration, "locations" => Dict(
        id => Dict("log_intercept" => loc[1], "opening_susceptible_fraction" => opening_susceptible_fraction(loc),
                   "daily_prehistory_fraction" => exp(loc[3]), "reporting_scale" => exp(loc[4]))
        for (id, loc) in zip(ids, locals)))
    initial = fixed_hidden_saved_seed(parameters, ids)
    @test initial[1:2] == shared
    @test length(initial) == 2 + 4length(ids) + 2

    for multiplier in FIXED_HIDDEN_MULTIPLIERS
        decode = fixed_hidden_country_decoder(weights, length(ids), multiplier)
        fit = decode(initial)
        @test fit.weights == vcat(hidden, shared, multiplier .* deviation)
        @test all(fit.locals[i] ≈ locals[i] for i in eachindex(ids))
        @test fit.shape ≈ shape
        @test fit.concentration ≈ concentration

        moved = initial .+ 0.01
        moved_fit = decode(moved)
        @test moved_fit.weights == vcat(hidden, shared .+ 0.01, multiplier .* deviation)
        @test all(all(moved_fit.locals[i] .> fit.locals[i]) for i in eachindex(ids))
        @test moved_fit.shape > fit.shape && moved_fit.concentration > fit.concentration
        for (row, original) in zip(panel, fitted)
            coefficients, features = model_features(moved_fit.weights, row.features)
            expected, weather_response = model_features(moved_fit.weights, original.features)
            @test features' * coefficients ≈ weather_response' * expected atol=1e-12
        end
        loss(z) = training_objective(panel, decode(z), true; l2_penalty=0.1, deviation_l2_penalty=0.4)
        @test loss(moved) ≈ training_objective(fitted, moved_fit, true;
                                               l2_penalty=0.1, deviation_l2_penalty=0.4) atol=1e-10
        scores = fixed_hidden_scores(panel, fit)
        penalty = 0.1 * sum(abs2, vcat(hidden, shared)) + 0.4 * sum(abs2, multiplier .* deviation)
        @test loss(initial) ≈ -sum(row.log_likelihood for row in scores) + penalty atol=1e-9
        fd = map(eachindex(initial)) do k
            step = zeros(length(initial))
            step[k] = 1e-5
            (loss(initial + step) - loss(initial - step)) / 2e-5
        end
        @test ForwardDiff.gradient(loss, initial) ≈ fd atol=2e-6 rtol=1e-5
    end

    decode = fixed_hidden_country_decoder(weights, length(ids), 1)
    fit = decode(initial)
    scores = fixed_hidden_scores(panel, fit)
    locations = [Dict("location_id" => row.id, "training_weeks" => string(row.weeks),
                      "log_likelihood" => string(row.log_likelihood)) for row in scores]
    source = Dict("log_likelihood" => sum(row.log_likelihood for row in scores), "objective" => 20.0)
    stationary(z) = 20.0 + sum(abs2, z .- initial)
    @test check_fixed_hidden_seed(panel, source, locations, initial, stationary, decode).gradient == 0
    wrong_locations = [merge(row, Dict("training_weeks" => "7")) for row in locations]
    @test_throws "could not reproduce the saved likelihood" check_fixed_hidden_seed(
        panel, source, wrong_locations, initial, stationary, decode)
    @test_throws "Could not reproduce a stationary saved fit" check_fixed_hidden_seed(
        panel, source, locations, initial, z -> stationary(z) + z[1] - initial[1], decode)
end

end
