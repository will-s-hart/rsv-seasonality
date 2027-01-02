using Test
include("../scripts/m12_nuisance_profiles.jl")
const Profiles = M12NuisanceProfiles

@testset "Opening susceptibility and reporting profiles" begin
    (; panel) = Profiles.simulated_panel(; nweeks=12)
    nweights = Profiles.training_weight_count(panel)
    decode = Profiles.training_decoder(nweights, length(panel), true, true)
    z = only(Profiles.training_starts(panel, nweights, true, true; starts=1, seed=Profiles.START_SEED))
    unrestricted = decode(z)
    target = 1
    id = panel[target].id
    for (parameter, value, local_index) in (("opening_fraction", 0.60, 2), ("log_reporting_scale", 0.0006, 4))
        (; drop, pin) = Profiles.nuisance_profile_coordinates(decode, nweights, target, parameter, value)
        free = drop(z)
        @test length(free) == length(z) - 1
        fit = pin(free)
        @test fit.weights == unrestricted.weights
        @test fit.locals[2] == unrestricted.locals[2]
        @test fit.shape == unrestricted.shape
        @test fit.concentration == unrestricted.concentration
        remaining = setdiff(1:4, [local_index])
        @test fit.locals[target][remaining] == unrestricted.locals[target][remaining]
        evaluate = parameter == "opening_fraction" ? Profiles.opening_susceptible_fraction : p -> exp(p[4])
        @test evaluate(fit.locals[target]) ≈ value
        restored = decode(Profiles.encode_profile_fit(fit))
        @test restored.locals[target] ≈ fit.locals[target]

        # Perturb all free coordinates, including the opening history.
        moved = pin(free .+ 0.2)
        @test moved.locals[target][3] != fit.locals[target][3]
        @test evaluate(moved.locals[target]) ≈ value

        loss(x) = Profiles.training_objective(panel, pin(x), true)
        gradient = Profiles.ForwardDiff.gradient(loss, free)
        finite = map(eachindex(free)) do i
            plus, minus = copy(free), copy(free)
            plus[i] += 1e-5
            minus[i] -= 1e-5
            (loss(plus) - loss(minus)) / 2e-5
        end
        @test gradient ≈ finite atol=3e-5 rtol=2e-5

        candidate = Profiles.profile_candidate(panel, (; fit..., score=-loss(free),
                                                        gradient_maximum=maximum(abs, gradient)),
                                               target, parameter, "test")
        @test candidate.likelihood ≈ -loss(free) atol=1e-6
        @test !candidate.qualified
        @test all(d -> (get(d, "location_id", ""), d["parameter"]) != (id, parameter), candidate.bounds)
        @test length(candidate.bounds) == 9
        @test sum(length(s.week_logmass) for s in candidate.series) == 24

        # The direct derivative at a history bound is taken at fixed S / N.
        history = only(d for d in candidate.bounds if get(d, "location_id", "") == id &&
                       d["parameter"] == "log_prehistory_rate")
        function likelihood(log_history)
            local_params = copy(fit.locals[target])
            local_params[3] = log_history
            if parameter == "opening_fraction"
                local_params[2] = value / (1 - exp(log_history) * Profiles.mean_delay(Profiles.MODEL.recovery))
            end
            return Profiles.training_location_loglikelihood(panel[target], fit.weights, local_params,
                                                             true, fit.shape, fit.concentration; waning=Profiles.WANING)
        end
        h = fit.locals[target][3]
        numerical_slope = (likelihood(h + 1e-5) - likelihood(h - 1e-5)) / 2e-5
        @test history["log_likelihood_derivative"] ≈ numerical_slope atol=1e-5 rtol=1e-5
    end
end

@testset "Optimisation checks keep higher-scoring alternatives" begin
    passing = (; qualified=true, likelihood=-12.0)
    higher = (; qualified=false, likelihood=-10.0)
    point = Profiles.select_profile_point("opening_fraction", 0.60, [passing, higher])
    @test point.selected == 1
    @test point.highest == 2
    @test point.candidates[point.highest] == higher
end

include("m13_regional_profiles.jl")
