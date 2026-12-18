using Test
include(joinpath(@__DIR__, "..", "scripts", "synthetic_transfer_summary.jl"))

@testset "Synthetic same-country transfer on native weeks" begin
    sample = transfer_draw("mixed", 1)
    shared = transfer_draw("shared", 1)
    repeat_draw = transfer_draw("shared", 2)
    @test shared.generated == repeat_draw.generated
    @test shared.panel[4].observations != repeat_draw.panel[4].observations
    @test sample.weather_seed == shared.weather_seed
    @test sample.observation_seed != shared.observation_seed
    @test all(iszero, shared.weights[17:20])
    @test_throws ArgumentError transfer_draw("unknown", 1)
    for (i, id) in enumerate(IDS)
        fold = transfer_fold(sample.panel, id)
        row = fold.target
        @test row.id == id && fold.donor != id && Geo.is_japan(fold.donor) == Geo.is_japan(id)
        @test Tuple(r.id for r in fold.retained) == Geo.retained_locations(id)
        @test size(fold.reference) == (2, 4383)
        @test vec(mean(fold.reference; dims=2)) ≈ zeros(2) atol=1e-12
        @test vec(std(fold.reference; dims=2, corrected=false)) ≈ ones(2)
        @test last(row.days) == Date(2017, 12, 31)
        @test sum(length(recovery_training_row(r).weeks) for r in fold.retained) ==
              (Geo.is_japan(id) ? 623 : 622)
        @test length(reduce(vcat, row.weeks[end-51:end])) == 364
        @test all(w -> row.days[first(w)] in TUNING_PERIOD && row.days[last(w)] in TUNING_PERIOD,
                  row.weeks[end-51:end])
        changed = copy(sample.panel)
        changed[i] = (; sample.panel[i]..., standardised_weather=zero(sample.panel[i].standardised_weather))
        @test transfer_fold(changed, id).reference == fold.reference
        # Directly change the readout by country on the original scale.
        p = copy(TEACHER)
        p[:, 4] .+= (Geo.is_japan(id) ? 1 : -1) .* COUNTRY_SHIFT
        all_weather = reduce(hcat, [r.standardised_weather[:, findall(in(Geo.REFERENCE), r.days)]
                                    for r in sample.panel])
        @test climate_response(p, sample.panel[i].standardised_weather, all_weather) ≈ sample.generated[i].forcing
        @test sample.panel[i].standardised_weather == shared.panel[i].standardised_weather

        for model in TRANSFER_MODELS
            settings = transfer_settings(id, model)
            selected = model == "donor" ? filter(r -> r.id == fold.donor, fold.retained) : fold.retained
            full = training_fit_panel(selected, settings.variant; hidden_units=settings.width, reference=fold.reference)
            donor = only(filter(r -> r.id == fold.donor, full))
            weights = model == "harmonic" ? collect(1:12) ./ 100 :
                      model == "linear" ? LINEAR_TRUTH : model == "mixed" ? sample.weights : vec(TEACHER)
            fit = (; weights, shape=15.0, concentration=350.0)
            nuisance = [log(1.8), 0.45, log(1e-5), -9.0]
            result = (; donor, nuisance, fit, settings)
            pred = target_predictions(fold, result)
            expected = if model == "harmonic"
                donor.features' * weights[donor.weights]
            elseif model == "linear"
                row.standardised_weather' * weights
            else
                climate_response(model == "mixed" ? p : TEACHER, row.standardised_weather, fold.reference)
            end
            @test pred.forcing ≈ expected
            @test length(pred.models) == length(row.weeks)
            @test all(isfinite, pred.means) && all(>(0), pred.means)
            # Replace all target outcomes while retaining exposures.
            empty_counts = [synthetic_observation(o, 0) for o in row.observations]
            blank = (; row..., observations=empty_counts)
            @test target_predictions((; fold..., target=blank), result).means == pred.means
            if model == "mixed"
                # Differentiate the seasonal forcing through the weekly renewal predictions.
                f(x) = sum(log, target_predictions(fold, (; result..., fit=(; fit..., weights=x))).means)
                direction = collect(1:length(weights)) ./ length(weights)
                h = 1e-6
                central = (f(weights + h*direction) - f(weights - h*direction)) / (2h)
                @test dot(ForwardDiff.gradient(f, weights), direction) ≈ central rtol=1e-5 atol=1e-5
            end
        end
    end

    @testset "Calibration uses target training observations only" begin
        for i in (1, 3)
            row = sample.panel[i]
            means = sample.generated[i].means
            models = if Geo.is_japan(row.id)
                NB2.(means, 15.0)
            else
                tests = [o.denominator.tests for o in row.observations]
                BetaBinomialPositivity.(conditional_test_positivity.(means, tests), 350.0)
            end
            calibration = Dict("log_bounds" => [-4.0, 4.0], "score_atol" => 1e-6)
            original = target_scores(row, models, calibration)
            observations = copy(row.observations)
            for k in lastindex(observations)-51:lastindex(observations)
                observations[k] = synthetic_observation(observations[k], 0)
            end
            changed = target_scores((; row..., observations), models, calibration)
            @test changed.log_multiplier == original.log_multiplier
            @test changed.blind != original.blind && changed.calibrated != original.calibrated
            @test abs(original.log_multiplier) < 4
            if Geo.is_japan(row.id)
                outside = target_scores(row, NB2.(means .* 1e-8, 15.0), calibration)
                @test isfinite(outside.blind) && ismissing(outside.calibrated)
            end
        end
    end
end

@testset "Fixed-fit resampling uses paired native weeks" begin
    sample = transfer_draw("shared", 1)
    for i in (1, 3)
        weeks = sample.generated[i].design[end-51:end]
        draws = draw_pilot_recovery_observations(72, weeks; japan_shape=15, pcr_concentration=350, replicates=5)
        models = i == 1 ? [NB2(w.expected, 15) for w in weeks] :
                          [BetaBinomialPositivity(w.expected, 350) for w in weeks]
        push!(draws, first(draws))
        @test conditional_scores(draws, models) ≈
              [total_loglikelihood([w.observation for w in d], models) for d in draws]
        @test all(w -> w.strict_period == "tune", first(draws))
    end
end
