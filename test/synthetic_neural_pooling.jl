using Test
include(joinpath(@__DIR__, "..", "scripts", "synthetic_neural_pooling.jl"))

@testset "Neural response recovery on overlapping training weather" begin
    panel, ref = pooling_design(pooling_weather(POOL_WEATHER_SEED))
    @test collect(r.id for r in panel) == collect(IDS)
    @test size(ref.standardised) == (2, 4 * 1461)
    @test all(abs.(mean(ref.standardised; dims=2)) .< 1e-12)
    draw = pooling_draw(panel, ref.standardised, pooling_teacher("country"), 313)
    training = recovery_training_row.(draw)
    @test [length(r.weeks) for r in training] == [207, 207, 208, 208]
    @test all(all(last(r.days[r.weeks[i]]) in Geo.REFERENCE for i in eachindex(r.weeks)) for r in training)
    @test all(count(w -> w["strict_period"] == "tune", row.rows) == 52 for row in draw)
    @test all(all(first(row.days[w]) in period && last(row.days[w]) in period
                  for (w, week) in zip(row.weeks, row.rows)
                  for period in (week["strict_period"] == "train" ? Geo.REFERENCE : TUNING_PERIOD,))
              for row in draw)
    @test all(last(r.days) == last(TUNING_PERIOD) for r in draw)
    @test_throws ArgumentError pooling_teacher("unknown")
    @test_throws ArgumentError pooling_panel(training, ref.standardised, "unknown")

    # The disjoint local blocks must agree with two stand-alone predictions.
    # Sharing the dispersion within each country leaves no cross-country term.
    weights = reduce(vcat, pooling_teacher("local"))
    all_local = pooling_panel(training, ref.standardised, "local")
    params = (; weights, locals=pooling_nuisance.(1:4), shape=POOL_SHAPE, concentration=POOL_CONCENTRATION)
    objective_all = training_objective(all_local, params, true; l2_penalty=POOL_L2)
    split_objective = sum((1:2, 3:4)) do indices
        block = pooling_panel(training[indices], ref.standardised, "local")
        w = reduce(vcat, pooling_teacher("local")[indices])
        p = (; params..., weights=w, locals=params.locals[indices])
        training_objective(block, p, true; l2_penalty=POOL_L2)
    end
    @test split_objective ≈ objective_all atol=1e-8
    for i in 1:4
        @test pooling_network(all_local[i], weights) == pooling_teacher("local")[i]
    end

    # Differentiate both local blocks along a common test direction.
    block = pooling_panel(training[1:2], ref.standardised, "local")
    w = weights[1:32]
    direction = sin.(eachindex(w))
    loss(t) = training_objective(block, (; params..., weights=w .+ t .* direction,
                                 locals=params.locals[1:2]), true; l2_penalty=POOL_L2)
    @test ForwardDiff.derivative(loss, 0.0) ≈ (loss(1e-6) - loss(-1e-6)) / 2e-6 rtol=1e-5 atol=1e-5

    # Extracting signed country readouts preserves the actual daily curves.
    mixed = pooling_panel(training, ref.standardised, "country")
    mixed_weights = collect(range(-0.4, 0.5; length=20))
    for r in mixed
        w = pooling_network(r, mixed_weights)
        expected = weather_contribution(r, "country", mixed_weights, eachindex(r.days))
        @test climate_response(reshape(w, :, 4), r.standardised_weather, ref.standardised) ≈ expected
    end

    # Isolated weather and a matching tuning day cannot enter the overlap set.
    toy = [(; days=[Date(2013), Date(2014), Date(2015), Date(2017)],
             standardised_weather=[0.0 1.0 3.0i 3.0; 0.0 1.0 0.0 0.0]) for i in 1:4]
    overlap = pooling_support(toy, 0.1)
    @test overlap.counts == fill(2, 4)
    @test maximum(overlap.weather) == 1
    @test_throws ArgumentError pooling_support(toy, -0.1)
    support = pooling_support(panel, POOL_RADIUS)
    @test all(n -> 1 < n <= 1461, support.counts)
    @test sum(support.counts) == size(support.weather, 2)
    shared, country, local_truth = [pooling_contrasts(pooling_teacher(m), support.weather) for m in POOL_MODES]
    @test all(iszero, shared.country)
    @test all(iszero, country.japan) && all(iszero, country.us)
    @test maximum(abs, country.country) > 0.01
    @test maximum(abs, local_truth.country) < 1e-14
    @test local_truth.japan ≈ local_truth.us ≈ country.country
    @test contrast_metrics(country.country, shared.country).error_rms ≈ std(country.country; corrected=false)
    @test contrast_metrics(country.country, country.country).error_rms == 0
end
