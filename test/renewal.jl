# Synthetic checks of the daily renewal model, the weekly observation link,
# the response samplers and gradients through the full likelihood.

using Random

include("dual_number.jl")

# Erlang distribution function with integer shape and given mean (closed form).
erlang_cdf(shape, mean) = x -> x <= 0 ? 0.0 :
    1 - exp(-shape * x / mean) * sum((shape * x / mean)^n / factorial(n) for n in 0:(shape - 1))

fixture_generation() = discretize_delay(erlang_cdf(8, 7.0), 21; first_lag=1)
fixture_recovery() = discretize_delay(erlang_cdf(4, 10.0), 35; first_lag=1)

@testset "Discrete delays" begin
    delay = DiscreteDelay([0.25, 0.5, 0.25]; first_lag=1)
    @test max_lag(delay) == 3
    @test delay_mass(delay, 0) == 0
    @test delay_mass(delay, 2) == 0.5
    @test delay_mass(delay, 4) == 0
    @test mean_delay(delay) == 2
    @test DiscreteDelay([1]).mass == [1.0]
    @test sum(DiscreteDelay([0.3, 0.7 + 1e-10]).mass) == 1

    @test_throws ArgumentError DiscreteDelay(Float64[])
    @test_throws ArgumentError DiscreteDelay([0.5, 0.4])
    @test_throws ArgumentError DiscreteDelay([1.2, -0.2])
    @test_throws ArgumentError DiscreteDelay([0.5, NaN])
    @test_throws ArgumentError DiscreteDelay([true])
    @test_throws ArgumentError DiscreteDelay([1.0]; first_lag=-1)

    # Exponential delays discretize to a truncated geometric distribution.
    rate = 0.5
    geometric = discretize_delay(x -> 1 - exp(-rate * x), 40; first_lag=1)
    expected = [(1 - exp(-rate)) * exp(-rate * (k - 1)) for k in 1:40]
    @test geometric.mass ≈ expected ./ sum(expected)
    @test geometric.first_lag == 1
    @test_throws ArgumentError discretize_delay(x -> 1 - exp(-rate * x), 5)
    @test_throws ArgumentError discretize_delay(x -> 1 - exp(-rate * x), 5; first_lag=6)
    @test_throws ArgumentError discretize_delay(x -> x <= 1 ? 0.6 : 0.5, 3; max_truncated=1)

    # Mapping x to first_lag + floor(x) adds about half a day to the mean.
    @test mean_delay(fixture_generation()) ≈ 7.5 atol=0.01
end

@testset "Renewal model construction and validation" begin
    generation, recovery = fixture_generation(), fixture_recovery()
    model = RenewalModel(generation, recovery)
    @test model.incidence isa HazardIncidence
    @test RenewalModel(generation, recovery; incidence=LinearIncidence()).incidence isa LinearIncidence
    @test_throws ArgumentError RenewalModel(DiscreteDelay([1.0]), recovery)
    @test_throws ArgumentError RenewalModel(generation, DiscreteDelay([1.0]))
    # Generation-interval mass after every infection has recovered.
    @test_throws ArgumentError RenewalModel(DiscreteDelay([0.5, 0.5]; first_lag=1),
                                            DiscreteDelay([1.0]; first_lag=1))
    @test RenewalModel(DiscreteDelay([0.5, 0.5]; first_lag=1),
                       DiscreteDelay([1.0]; first_lag=2)) isa RenewalModel

    @test_throws ArgumentError Demography([1.0, 1.0], [0.0, 0.0])
    @test_throws ArgumentError Demography([1.0], Float64[])
    @test_throws ArgumentError Demography([1.0, 0.0], [0.0])
    @test_throws ArgumentError Demography([1.0, 1.0], [-1.0])
    @test model_days(constant_demography(10.0, 5)) == 5
    @test_throws ArgumentError InitialState(-1.0, [1.0])
    @test_throws ArgumentError InitialState(1.0, [-1.0])

    days = 30
    demography = constant_demography(1000.0, days)
    initial = InitialState(500.0, fill(1.0, 35))
    log_reproduction = zeros(days)
    @test simulate_renewal(model, log_reproduction, demography, initial) isa RenewalTrajectory
    @test_throws ArgumentError simulate_renewal(model, zeros(days - 1), demography, initial)
    @test_throws ArgumentError simulate_renewal(model, fill(Inf, days), demography, initial)
    @test_throws ArgumentError simulate_renewal(model, log_reproduction, demography,
                                                InitialState(500.0, fill(1.0, 34)))
    @test_throws ArgumentError simulate_renewal(model, log_reproduction, demography,
                                                InitialState(1000.0, fill(1.0, 35)))
    for waning in (-0.1, 1.0, NaN, true)
        @test_throws ArgumentError simulate_renewal(model, log_reproduction, demography,
                                                    initial; waning=waning)
    end
    @test_throws ArgumentError simulate_renewal(model, log_reproduction, demography, initial;
                                                importation=-1)
    @test_throws ArgumentError simulate_renewal(model, log_reproduction, demography, initial;
                                                importation=zeros(days - 1))
    crash = Demography(vcat(1000.0, fill(1.0, days)), zeros(days))
    @test_throws ArgumentError simulate_renewal(model, log_reproduction, crash, initial)
    @test isnothing(simulate_renewal(model, log_reproduction, crash, initial; reject_excess_exits=true))
    @test_throws ArgumentError simulate_renewal(model, log_reproduction, crash, initial;
                                                waning=1, reject_excess_exits=true)
end

@testset "Exponential growth matches the Euler-Lotka rate" begin
    generation, recovery = fixture_generation(), fixture_recovery()
    model = RenewalModel(generation, recovery; incidence=LinearIncidence())
    reproduction = 1.6
    r = euler_lotka_growth_rate(generation, reproduction)
    @test reproduction * sum(m * exp(-r * k) for (k, m) in enumerate(generation.mass)) ≈ 1
    @test euler_lotka_growth_rate(generation, 1.0) ≈ 0 atol=1e-12
    @test euler_lotka_growth_rate(generation, 0.7) < 0
    @test_throws ArgumentError euler_lotka_growth_rate(DiscreteDelay([1.0]), 2.0)
    sparse_generation = DiscreteDelay([0.0, 1.0, 0.0]; first_lag=3)
    @test euler_lotka_growth_rate(sparse_generation, floatmin(Float64)) ≈ log(floatmin(Float64)) / 4
    @test euler_lotka_growth_rate(sparse_generation, floatmax(Float64)) ≈ log(floatmax(Float64)) / 4

    # Exponential prehistory at rate r in a population that stays almost
    # fully susceptible continues at rate r.
    days = 60
    population = 1e15
    prehistory = [exp(r * a) for a in -34:0]
    trajectory = simulate_renewal(model, fill(log(reproduction), days),
                                  constant_demography(population, days),
                                  InitialState(population - 1e6, prehistory))
    infections = daily_infections(trajectory)
    @test all(isapprox.(diff(log.(infections)), r; atol=1e-8))
end

@testset "Final size and the discrete hazard identity" begin
    generation, recovery = fixture_generation(), fixture_recovery()
    model = RenewalModel(generation, recovery)
    reproduction = 2.0
    population = 1e7
    days = 1500
    seed = vcat(zeros(34), 1.0)
    trajectory = simulate_renewal(model, fill(log(reproduction), days),
                                  constant_demography(population, days),
                                  InitialState(population - 1, seed))
    S = trajectory.susceptible
    # Each step multiplies susceptibles by exp(-R Lambda / N).
    @test log(S[end] / S[1]) ≈ -reproduction * sum(trajectory.force) / population rtol=1e-10
    attack = (S[1] - S[end]) / population
    @test attack ≈ 1 - exp(-reproduction * attack) atol=1e-5
    @test trajectory.infected[end] < 1e-6
    @test population_balance_error(trajectory, constant_demography(population, days)) < 1e-12
end

@testset "Endemic equilibrium with waning and demographic turnover" begin
    generation, recovery = fixture_generation(), fixture_recovery()
    model = RenewalModel(generation, recovery; incidence=LinearIncidence())
    reproduction = 2.5
    population = 1e6
    days = 6000
    demography = constant_demography(population, days; births_per_day=population / (50 * 365))
    trajectory = simulate_renewal(model, fill(log(reproduction), days), demography,
                                  InitialState(0.5population, fill(100.0, 35)); waning=1 / 30)
    # At equilibrium Lambda = i, so S / N = 1 / R under the linear link.
    @test trajectory.susceptible[end] / population ≈ 1 / reproduction rtol=1e-6
    infections = daily_infections(trajectory)
    @test infections[end] ≈ trajectory.force[end] rtol=1e-6
    # Inflow to the recovered pool balances waning and exits.
    exit_rate = (population / (50 * 365)) /
        (population - trajectory.infected[end])
    @test trajectory.recoveries[end] ≈ trajectory.recovered[end] *
        (1 / 30 + exit_rate * (1 - 1 / 30)) / (1 - exit_rate) rtol=1e-4
end

@testset "Population balance and nonnegativity" begin
    generation, recovery = fixture_generation(), fixture_recovery()
    days = 3 * 365
    t = 1:days
    population = [2e6 * (1 + 0.1 * sin(2pi * s / 900)) for s in 0:days]
    births = [2e6 * 0.01 / 365 * (1 + 0.3 * cos(2pi * s / 365)) for s in t]
    demography = Demography(population, births)
    for incidence in (HazardIncidence(), LinearIncidence())
        model = RenewalModel(generation, recovery; incidence=incidence)
        log_reproduction = log(2.0) .+ 0.4 .* cos.(2pi .* t ./ 365)
        trajectory = simulate_renewal(model, log_reproduction, demography,
                                      InitialState(6e5, fill(50.0, 40));
                                      waning=1 / 200, importation=0.2)
        @test population_balance_error(trajectory, demography) < 1e-12
        @test all(>=(0), trajectory.susceptible)
        @test all(>=(0), trajectory.recovered)
        @test all(>=(-1e-9), trajectory.infected)
        @test length(daily_infections(trajectory)) == days
        @test length(trajectory.infection_history) == days + 40
    end

    boundary_model = RenewalModel(DiscreteDelay([1.0]; first_lag=1),
                                  DiscreteDelay([1.0]; first_lag=2))
    for (initial_susceptible, first_population, last_population, expected_susceptible) in
        [(0, 5, 5, 0), (0, 5, 7, 2), (2, 7, 5, 0)]
        inputs = Demography([first_population, last_population], [0])
        result = simulate_renewal(boundary_model, [-1000.0], inputs,
                                  InitialState(initial_susceptible, [0.0, 5.0]))
        @test result.susceptible[end] ≈ expected_susceptible atol=1e-12
        @test population_balance_error(result, inputs) < 1e-12
    end
    @test_throws ArgumentError simulate_renewal(boundary_model, [1000.0],
        constant_demography(10, 1), InitialState(10, [0.0, 0.0]))

    # The hazard link cannot exceed the susceptible pool at extreme transmission.
    model = RenewalModel(generation, recovery)
    days = 200
    demography = constant_demography(1e4, days)
    trajectory = simulate_renewal(model, fill(8.0, days), demography,
                                  InitialState(9e3, fill(10.0, 35)))
    infections = daily_infections(trajectory)
    @test all(infections .<= trajectory.susceptible[1:days] .+ 1e-9)
    @test all(>=(0), trajectory.susceptible)
    @test population_balance_error(trajectory, demography) < 1e-12
end

@testset "Weekly observation link" begin
    generation = DiscreteDelay([1.0]; first_lag=1)
    recovery = DiscreteDelay([1.0]; first_lag=2)
    model = RenewalModel(generation, recovery)
    days = 14
    # With R_t = 0 the only infections are the prehistory and importation.
    trajectory = simulate_renewal(model, fill(-50.0, days), constant_demography(1e9, days),
                                  InitialState(1e8, [3.0, 5.0]))
    @test daily_infections(trajectory) ≈ zeros(days) atol=1e-12
    delay = DiscreteDelay([0.5, 0.25, 0.25])
    delayed = delayed_infections(trajectory, delay)
    @test delayed[1:3] ≈ [0.25 * 5 + 0.25 * 3, 0.25 * 5, 0.0] atol=1e-12
    @test_throws ArgumentError delayed_infections(trajectory, DiscreteDelay([0.5, 0.5]; first_lag=2))

    daily = collect(1.0:14.0)
    weeks = [1:7, 8:14]
    @test weekly_totals(daily, weeks) == [28.0, 77.0]
    @test weekly_totals(daily, weeks; ascertainment=0.5) == [14.0, 38.5]
    rho = vcat(fill(1.0, 7), fill(2.0, 7))
    @test weekly_totals(daily, weeks; ascertainment=rho) == [28.0, 154.0]
    @test_throws ArgumentError weekly_totals(daily, [0:6])
    @test_throws ArgumentError weekly_totals(daily, [10:15])
    @test_throws ArgumentError weekly_totals(daily, [5:4])
    @test_throws ArgumentError weekly_totals(daily, weeks; ascertainment=-1)
    @test_throws ArgumentError weekly_totals(daily, weeks; ascertainment=ones(13))
    @test expected_weekly_reports(trajectory, delay, [1:2]; ascertainment=2) ≈
          [2 * (delayed[1] + delayed[2])]

    @test conditional_test_positivity(1.0, 3.0) == 0.25
    @test conditional_test_positivity(0.0, 3.0) == 0
    @test conditional_test_positivity(floatmax(Float64), floatmax(Float64)) == 0.5
    @test conditional_test_positivity(typemax(Int), typemax(Int)) == 0.5
    @test_throws ArgumentError conditional_test_positivity(1.0, 0.0)
    @test_throws ArgumentError conditional_test_positivity(-1.0, 1.0)
    @test_throws ArgumentError conditional_test_positivity(Inf, 1.0)

    # Independent Poisson positives and negatives, conditioned on their total,
    # are binomial with the conditional positivity.
    A, B, n = 2.5, 6.0, 9
    poisson_logmass(k, mean) = k * log(mean) - mean - sum(log, 1:k; init=0.0)
    for k in 0:n
        joint = poisson_logmass(k, A) + poisson_logmass(n - k, B)
        total = poisson_logmass(n, A + B)
        obs = USObservation(PCR, k, ReportedTests(PCR, n))
        @test joint - total ≈
              observation_loglikelihood(obs, BinomialPositivity(conditional_test_positivity(A, B)))
    end

    sites = SentinelSites(5, ReportingUnknown)
    japan = [JapanObservation(3, sites), JapanObservation(missing, sites), JapanObservation(0, sites)]
    models = NB2.([2.0, 2.0, 1.0], 4.0)
    @test total_loglikelihood(japan, models) ≈
          observation_loglikelihood(japan[1], models[1]) + observation_loglikelihood(japan[3], models[3])
    halve = (obs, mu) -> mu / 2
    @test total_loglikelihood(japan, models; coverage_adjustment=halve) ≈
          observation_loglikelihood(japan[1], models[1]; coverage_adjustment=halve) +
          observation_loglikelihood(japan[3], models[3]; coverage_adjustment=halve)
    us = [USObservation(Antigen, missing, ReportedTests(Antigen, missing)),
          USObservation(Antigen, 0, ReportedTests(Antigen, 0))]
    @test total_loglikelihood(us, fill(BinomialPositivity(0.2), 2)) == 0
    @test_throws ArgumentError total_loglikelihood(japan, models[1:2])
end

@testset "Synthetic response samplers" begin
    rng = Xoshiro(20261130)
    draws = 40_000
    for (mu, phi) in ((3.0, 2.0), (250.0, 5.0), (2000.0, 0.7))
        samples = [sample_reports(rng, NB2(mu, phi)) for _ in 1:draws]
        sd = sqrt(mu + mu^2 / phi)
        @test abs(sum(samples) / draws - mu) < 5 * sd / sqrt(draws)
        sample_var = sum(abs2, samples .- mu) / draws
        @test sample_var ≈ mu + mu^2 / phi rtol=0.1
    end
    @test all(iszero, [sample_reports(rng, NB2(0, 1)) for _ in 1:10])
    for mean in (0.7, 40.0, 5000.0)
        samples = [sample_poisson(rng, mean) for _ in 1:draws]
        @test abs(sum(samples) / draws - mean) < 5 * sqrt(mean / draws)
        @test sum(abs2, samples .- mean) / draws ≈ mean rtol=0.1
    end
    @test sample_poisson(rng, 0) == 0
    @test_throws ArgumentError sample_poisson(rng, -1)
    @test_throws ArgumentError sample_poisson(rng, 1e30)
    @test_throws ArgumentError sample_reports(rng, NB2(1e30, 1.0))

    for (n, p) in ((20, 0.3), (5000, 0.02), (3000, 0.9))
        samples = [sample_positives(rng, n, BinomialPositivity(p)) for _ in 1:draws]
        @test all(0 .<= samples .<= n)
        @test abs(sum(samples) / draws - n * p) < 5 * sqrt(n * p * (1 - p) / draws)
        @test sum(abs2, samples .- n * p) / draws ≈ n * p * (1 - p) rtol=0.1
    end
    n, p, concentration = 400, 0.15, 30.0
    samples = [sample_positives(rng, n, BetaBinomialPositivity(p, concentration)) for _ in 1:draws]
    variance = n * p * (1 - p) * (1 + (n - 1) / (1 + concentration))
    @test abs(sum(samples) / draws - n * p) < 5 * sqrt(variance / draws)
    @test sum(abs2, samples .- n * p) / draws ≈ variance rtol=0.1
    @test sample_positives(rng, 7, BinomialPositivity(0)) == 0
    @test sample_positives(rng, 10_000, BinomialPositivity(1e-30)) == 0
    @test sample_positives(rng, 10_000, BinomialPositivity(1 - 1e-15)) == 10_000
    @test sample_positives(rng, 7, BetaBinomialPositivity(1, 2)) == 7
    @test all(s -> s in (0, 7), [sample_positives(rng, 7, BetaBinomialPositivity(0.5, 1e-300))
                                 for _ in 1:20])
    @test_throws ArgumentError sample_positives(rng, -1, BinomialPositivity(0.5))
end

@testset "Gradients through the renewal likelihood" begin
    # Regression: beta-binomial derivatives at zero positives were 0 / 0.
    zero_positive = USObservation(PCR, 0, ReportedTests(PCR, 10))
    beta_binomial(x) = observation_loglikelihood(zero_positive, BetaBinomialPositivity(x[1], x[2]))
    @test isfinite(beta_binomial([Dual(0.3, 1.0), Dual(4.0)]).deriv)
    @test dual_gradient(beta_binomial, [0.3, 4.0]) ≈
          central_difference_gradient(beta_binomial, [0.3, 4.0]) rtol=1e-6
    @test NB2(Dual(2.0, 1.0), 3.0).phi isa Dual
    @test BinomialPositivity(Dual(0.2, 1.0)).p isa Dual
    @test BetaBinomialPositivity(0.2, Dual(3.0, 1.0)).p isa Dual

    generation, recovery = fixture_generation(), fixture_recovery()
    reporting = discretize_delay(erlang_cdf(3, 6.0), 25)
    days = 3 * 365
    weeks = [(7w + 1):(7w + 7) for w in 0:(div(days, 7) - 1)]
    demography = constant_demography(5e5, days; births_per_day=5e5 * 0.01 / 365)
    model = RenewalModel(generation, recovery)
    sites = SentinelSites(40, ReportingUnknown)

    function simulate_means(theta)
        intercept, amplitude, log_waning_days, log_ascertainment, logit_s0 = theta[1:5]
        log_reproduction = [intercept + amplitude * cos(2pi * (t - 20) / 365) for t in 1:days]
        susceptible = 5e5 / (1 + exp(-logit_s0))
        trajectory = simulate_renewal(model, log_reproduction, demography,
                                      InitialState(susceptible, fill(20.0, 40));
                                      waning=1 / exp(log_waning_days), importation=0.1)
        return expected_weekly_reports(trajectory, reporting, weeks;
                                       ascertainment=exp(log_ascertainment))
    end

    truth = [log(1.8), 0.3, log(250.0), log(0.002), -0.5, log(8.0), log(0.05), log(50.0)]
    rng = Xoshiro(7)
    mu = simulate_means(truth)
    japan = [JapanObservation(sample_reports(rng, NB2(m, 8.0)), sites) for m in mu]
    tests = [200 + 20w for w in eachindex(weeks)]
    background = exp(truth[7]) .* tests
    us = [USObservation(PCR, sample_positives(rng, n,
              BetaBinomialPositivity(conditional_test_positivity(m, b), 50.0)), ReportedTests(PCR, n))
          for (m, b, n) in zip(mu, background, tests)]

    function joint_loglikelihood(theta)
        means = simulate_means(theta)
        phi, other_rate, concentration = exp(theta[6]), exp(theta[7]), exp(theta[8])
        japan_part = total_loglikelihood(japan, [NB2(m, phi) for m in means])
        us_part = total_loglikelihood(us,
            [BetaBinomialPositivity(conditional_test_positivity(m, other_rate * n), concentration)
             for (m, n) in zip(means, tests)])
        return japan_part + us_part
    end

    @test isfinite(joint_loglikelihood(truth))
    for theta in (truth, truth .+ [0.05, -0.1, 0.2, 0.3, 0.4, -0.2, 0.1, 0.3])
        ad = dual_gradient(joint_loglikelihood, theta)
        fd = central_difference_gradient(joint_loglikelihood, theta)
        @test all(isfinite, ad)
        @test ad ≈ fd rtol=1e-5
    end
end

include("m12_simulate_surveillance.jl")
include("simulation_transmission.jl")
