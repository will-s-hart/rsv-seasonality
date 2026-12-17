using Test
include(joinpath(@__DIR__, "..", "scripts", "synthetic_country_transfer.jl"))

@testset "Country transfer on constructed training histories" begin
    weather = illustrative_weather(TRANSFER_SEED + 10)
    truth = transfer_truth(weather, "shared_neural")
    for target in ("japan", "us")
        fold = transfer_fold(weather, truth, target, 17)
        @test getproperty.(fold.source, :id) == collect(fold.donors)
        @test isempty(intersect(fold.donors, getproperty.(fold.targets, :id)))
        @test size(fold.ref.standardised) == (2, 2 * 1461)
        @test sum(length(r.weeks) for r in fold.source) == (target == "us" ? 414 : 416)
        @test all(all(w["strict_period"] == "train" for w in r.rows) for r in fold.source)
        # Changing target weather with the generating trajectories fixed
        # cannot affect standardisation or any donor observation.
        changed = deepcopy(weather)
        for row in fold.targets
            changed[row.id][first(Geo.REFERENCE)] = (90.0, 90.0)
        end
        restricted = Dict(id => truth[id] for id in fold.donors)
        replay = transfer_fold(changed, restricted, target, 17)
        @test fold.ref == replay.ref
        @test getproperty.(fold.source, :observations) == getproperty.(replay.source, :observations)
        @test getproperty.(fold.source, :standardised_weather) ==
              getproperty.(replay.source, :standardised_weather)
        @test first(fold.targets).standardised_weather != first(replay.targets).standardised_weather
        for row in fold.targets
            actual = truth[row.id]
            state = donor_state(actual.nuisance)
            @test first(row.days) == Geo.opening(row.id)
            @test last(row.days) == last(TUNING_PERIOD)
            tune = filter(w -> row.days[first(w)] in TUNING_PERIOD, row.weeks)
            @test length(tune) == 52
            @test row.days[first(first(tune))] == Date(2017, 1, Geo.is_japan(row.id) ? 2 : 1)
            @test all(w -> row.days[last(w)] in TUNING_PERIOD, tune)
            @test transfer_totals(row, actual.forcing, state) ≈ actual.totals
            control = transfer_comparisons(row, actual, fill(state, 2),
                                           fill(actual.forcing, 2), fold.donors)
            @test all(x -> x.shape_floor < 1e-12 && x.training_adjusted < 1e-12, control)
            a, b = target_forcing(row, "no_climate", collect(1:8), fold.ref)
            terms = only(training_fit_panel([row], "no_climate")).features
            @test (a + b) ./ 2 ≈ terms' * [3, 4, 5, 6]
            @test a != b
            for (model, weights) in (("linear", LINEAR_TRUTH), ("shared_neural", vec(TRANSFER_NETWORK)))
                curves = target_forcing(row, model, weights, fold.ref)
                @test curves[1] == curves[2]
                expected = model == "linear" ? row.standardised_weather' * weights :
                    climate_response(TRANSFER_NETWORK, row.standardised_weather, fold.ref.standardised)
                @test curves[1] ≈ expected
            end
        end
    end
    @test_throws ArgumentError transfer_fold(weather, truth, "none", 17)
    @test_throws ArgumentError transfer_truth(weather, "unrecognised")
end

@testset "Averaging physical states and profiling constant scale" begin
    params = [[0.3, 0.4, log(1e-5), -4.0], [0.5, 0.8, log(1e-3), -12.0]]
    avg = transfer_state(donor_state.(params))
    @test avg.intercept ≈ 0.4
    @test avg.susceptible_fraction ≈ mean(opening_susceptible_fraction.(params))
    @test avg.prehistory_daily_fraction ≈ 0.000505
    @test avg.susceptible_fraction != opening_susceptible_fraction(mean(params))
    @test avg == transfer_state(reverse(donor_state.(params)))
    y = [2.0, 3.0, 4.0, 5.0]
    constant = transfer_errors(5 .* y, y, 1:2, 3:4)
    @test constant.shape_floor < 1e-14 && constant.training_adjusted < 1e-14
    err = transfer_errors(y .* exp.([1, 1, 2, 4]), y, 1:2, 3:4)
    @test err.training_shift ≈ 1
    @test err.shape_floor ≈ 1
    @test err.training_adjusted ≈ sqrt(5)
    @test err.training_adjusted^2 ≈ err.shape_floor^2 + (err.tuning_shift - err.training_shift)^2
    # Differentiate through both the donor parameterisation and the target renewal.
    weather = illustrative_weather(TRANSFER_SEED)
    row = first(illustrative_panel(weather, Geo.weather_reference(weather, IDS)))
    forcing = row.standardised_weather' * LINEAR_TRUTH
    function log_total(x)
        states = [donor_state(x), donor_state(params[2])]
        return log(sum(transfer_totals(row, forcing, transfer_state(states))))
    end
    x = first(params)
    h = 1e-6
    fd = map(eachindex(x)) do i
        dx = h .* (eachindex(x) .== i)
        (log_total(x + dx) - log_total(x - dx)) / (2h)
    end
    @test ForwardDiff.gradient(log_total, x) ≈ fd rtol=1e-5 atol=1e-7
    @test iszero(fd[4]) # Donor reporting scales never cross observation streams.
end
