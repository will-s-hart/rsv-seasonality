using Test
include(joinpath(@__DIR__, "..", "scripts", "seasonal_response_summary.jl"))

@testset "Seasonal controls in the neural renewal comparison" begin
    fixture = linear_fixture(2026121901)
    calendar = response_draw(fixture, "repeat", 2026122101)
    weather = response_draw(fixture, "daily", 2026122201)
    @test all(iszero, values(calendar.signal))
    @test all(x -> maximum(abs, x) > 0.01, values(weather.signal))
    @test response_models("joint") == RESPONSE_MODELS[1:4]
    @test response_models("local") == ("local_neural",)
    @test_throws ArgumentError response_models("unknown")
    @test_throws ArgumentError seasonal_inputs(first(calendar.panel), "unrecognised")
    @test_throws ArgumentError calendar_average(TUNING_PERIOD, ones(2, 365))
    @test_throws DimensionMismatch calendar_average(Geo.REFERENCE, ones(2, 365))

    for (row, other) in zip(calendar.panel, weather.panel)
        @test row.weeks == other.weeks
        @test row.standardised_weather == other.standardised_weather
        @test row.observations != other.observations
        @test length(row.weeks) == (Geo.is_japan(row.id) ? 207 : 208) + 52
        before = findall(<(Date(2017, 1, 1)), row.days)
        tune = findall(in(TUNING_PERIOD), row.days)
        repeated = seasonal_inputs(row, "repeat").standardised_weather
        switched = seasonal_inputs(row, "switch").standardised_weather
        @test switched[:, before] == row.standardised_weather[:, before]
        @test switched[:, tune] == repeated[:, tune]
        @test switched[:, tune] != row.standardised_weather[:, tune]
        index(d) = Dates.value(d - first(row.days)) + 1
        leap = index(Date(2016, 2, 29))
        @test repeated[:, leap] ≈ (repeated[:, leap-1] + repeated[:, leap+1]) / 2
        for d in (first(row.days), Date(2016, 3, 1), last(row.days))
            cols = [index(Date(y, month(d), day(d))) for y in 2013:2016]
            @test repeated[:, index(d)] ≈ vec(mean(row.standardised_weather[:, cols]; dims=2))
        end
        changed = copy(row.standardised_weather)
        changed[:, tune] .+= 100
        @test calendar_average(row.days, changed) == repeated
    end

    # Differentiate the joint two-network likelihood with a shared dispersion.
    # A change to the second readout must leave the first trajectory unchanged.
    for group in (weather.panel[1:2], weather.panel[3:4])
        rows = response_panel(recovery_training_row.(group), weather.reference, "local_neural")
        @test rows[1].weights == 1:16
        @test rows[2].weights == 17:32
        weights = repeat(vec(SEASONAL_TEACHER), 2)
        locals = [[log(1.8), 0.45, log(1e-5), -9.0] for _ in rows]
        parameters(w) = (; weights=w, locals, shape=15.0, concentration=350.0)
        objective_at(w) = training_objective(rows, parameters(w), true; l2_penalty=0.1)
        gradient = ForwardDiff.gradient(objective_at, weights)
        for j in (1, 14, 19, 31)
            delta = zeros(length(weights))
            delta[j] = 1e-6
            numerical = (objective_at(weights + delta) - objective_at(weights - delta)) / 2e-6
            @test gradient[j] ≈ numerical rtol=1e-5 atol=1e-4
        end
        dispersion = Geo.is_japan(first(rows).id) ? unbound(log(15.0), log.(JAPAN_SHAPE_BOUNDS)...) :
            unbound(log(350.0), log.(KAPPA_BOUNDS)...)
        saved = Dict("parameters" => vcat(weights, encode_local.(locals)..., dispersion))
        restored = restored_response(saved, rows)
        @test restored.weights == weights
        @test all(isapprox.(restored.locals, locals))
        @test Geo.is_japan(first(rows).id) ? restored.shape ≈ 15 : restored.concentration ≈ 350
        changed = copy(weights)
        changed[31] += 0.1
        means(i, w) = first(fit_expected_reports(rows[i], w, locals[i], true))
        @test means(1, weights) == means(1, changed)
        @test means(2, weights) != means(2, changed)
        @test objective_at(weights) ≈ sum(training_objective([r], (; parameters(weights)..., locals=[l]),
            true) for (r, l) in zip(rows, locals)) + 0.1sum(abs2, weights)
    end

    for model in ("linear", "shared_neural", "country_mixed_neural", "local_neural")
        group = weather.panel[1:2]
        model == "country_mixed_neural" && (group = weather.panel)
        full = response_panel(group, weather.reference, model)
        switched = response_panel(seasonal_inputs.(group, "switch"), weather.reference, model)
        w = model == "linear" ? LINEAR_TRUTH :
            model == "country_mixed_neural" ? vcat(vec(SEASONAL_TEACHER), zeros(4)) :
            model == "local_neural" ? repeat(vec(SEASONAL_TEACHER), 2) : vec(SEASONAL_TEACHER)
        fit = (; weights=w, shape=15.0, concentration=350.0)
        nuisance = [log(1.85), 0.45, log(1e-5), log(0.004 / 140)]
        row = full[2]
        effect = switch_scores(row, nuisance, fit, model, switched[2], weather.signal[row.id])
        means = first(fit_expected_reports(switched[2], w, nuisance, true))
        samples = [row.observations[end-51:end], row.observations[end-51:end]]
        totals = rescore_location(row, switched[2], (; fit..., locals=[nuisance, nuisance]), 2, model, samples)
        @test totals.input ≈ fill(effect.input_score, 2)
        @test totals.output ≈ fill(effect.output_score, 2)
        @test effect.input_score ≈ sum(exact_training_mass(row.observations[k], means[k], fit)
            for k in findall(r -> r["strict_period"] == "tune", row.rows))
        if model == "linear"
            @test effect.averaging_rms < 1e-12
            @test effect.output_score ≈ effect.input_score
        else
            @test effect.averaging_rms > 1e-4
            @test effect.anomaly_rmse < 1e-12
        end
    end
end
