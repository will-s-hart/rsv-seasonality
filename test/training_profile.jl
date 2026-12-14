module TrainingProfileTests
using Test
using RSVSeasonality
include("dual_number.jl")

@testset "Native training trajectory and nuisance gradients" begin
    model = RenewalModel(DiscreteDelay([0.4, 0.6]; first_lag=1),
                         DiscreteDelay([0.0, 0.3, 0.7]; first_lag=1))
    delay = DiscreteDelay([0.2, 0.5, 0.3])
    demo = constant_demography(100_000, 42; births_per_day=4)
    features = [sin(i / 9) * k + cos(i / 5) for k in 1:2, i in 1:42]
    parameters = [0.1, -0.2, 0.6, 0.5, -8.0, -4.0]
    function predict(p)
        training_reports(p[1:2], features, demo, model, delay;
                         intercept=p[3], susceptible_fraction=p[4],
                         prehistory_daily_fraction=exp(p[5]), log_reporting=p[6],
                         waning=0.003, importation_fraction=1e-6, prehistory_days=4)
    end
    full = predict(parameters)
    @test length(full.daily) == 42
    @test population_balance_error(full.trajectory, demo) < 1e-12
    @test full.trajectory.susceptible[1] == 50_000
    @test full.trajectory.infection_history[1:4] ≈ fill(exp(-8) * 100_000, 4)
    # Excluding a likelihood interval changes no later prediction or daily state.
    all_weeks = [1:7, 8:14, 15:21, 22:28, 29:35, 36:42]
    selected = [1:7, 29:35, 36:42]
    @test weekly_totals(full.daily, selected) == weekly_totals(full.daily, all_weeks)[[1, 5, 6]]
    for law in (:japan, :binomial, :beta_binomial)
        function score(p)
            means = weekly_totals(predict(p).daily, selected)
            sum(enumerate(means)) do (i, mean)
                if law == :japan
                    observation_loglikelihood(JapanObservation(10 + i, SentinelSites(30, ReportingUnknown)),
                                              NB2(mean, 15))
                else
                    obs = USObservation(PCR, 10 + i, ReportedTests(PCR, 150))
                    probability = conditional_test_positivity(mean, 150)
                    distribution = law == :binomial ? BinomialPositivity(probability) :
                                   BetaBinomialPositivity(probability, 350)
                    observation_loglikelihood(obs, distribution)
                end
            end
        end
        @test dual_gradient(score, parameters) ≈ central_difference_gradient(score, parameters) rtol=1e-5 atol=1e-6
    end
    @test_throws ArgumentError training_reports(parameters[1:2], features[:, 1:41], demo, model, delay;
        intercept=0, susceptible_fraction=0.5, prehistory_daily_fraction=1e-5,
        log_reporting=-4, waning=0, importation_fraction=0)
end
end
