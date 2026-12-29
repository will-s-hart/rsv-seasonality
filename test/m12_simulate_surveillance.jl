using Dates
using Random
using RSVSeasonality
using Test

include("../scripts/m12_simulate_surveillance.jl")
using .M12SurveillanceSimulation

@testset "M12 synthetic surveillance with independent reporting" begin
    first_day = Date(2017, 1, 1)  # Sunday
    days = 29
    renewal = RenewalModel(DiscreteDelay([1]; first_lag=1), DiscreteDelay([1]; first_lag=2))
    log_reproduction = log.([1.1 + 0.1 * sin(t / 5) for t in 1:days])
    demography = constant_demography(10_000, days; births_per_day=1)
    initial = InitialState(8_000, [20, 25])
    trajectory = simulate_renewal(renewal, log_reproduction, demography, initial;
                                  waning=1 / 300, importation=0.5)
    delay = DiscreteDelay([1]; first_lag=1)
    # With a one-day delay, model day 1 reports from the last day of prehistory.
    delayed = [initial.prehistory[end]; daily_infections(trajectory)[1:end-1]]
    rate = 0.1
    shifted_rate = [t <= 10 ? rate : 2 * rate for t in 1:days]
    dispersion = 12
    seed = 12

    @testset "Japan sentinel counts" begin
        weeks = [first_day + Day(1 + 7w) for w in 0:3]
        sites = [SentinelSites(n, ReportingUnknown) for n in (2, 5, missing, 4)]
        sites[end] = SentinelSites(4, ReportingIncomplete)
        baseline = simulate_surveillance(Xoshiro(seed), renewal, log_reproduction, demography,
                                         initial, first_day, weeks, sites;
                                         waning=1 / 300, importation=0.5, delay,
                                         reporting_rate=rate, dispersion)
        shifted_rng = Xoshiro(seed)
        shifted = simulate_surveillance(shifted_rng, trajectory, first_day, weeks, sites;
                                        delay, reporting_rate=shifted_rate, dispersion)
        @test baseline.first_day == first_day
        @test daily_infections(baseline.trajectory) == daily_infections(shifted.trajectory)
        @test getproperty.(shifted.weekly, :week_start) == weeks
        @test getproperty.(shifted.weekly, :week_end) == weeks .+ Day(6)
        @test getproperty.(shifted.weekly, :delayed_infections) ≈
              [sum(delayed[(2 + 7w):(8 + 7w)]) for w in 0:3]
        @test getproperty.(shifted.weekly, :delayed_infections) ==
              getproperty.(baseline.weekly, :delayed_infections)

        rng = Xoshiro(seed)
        for (w, row) in enumerate(shifted.weekly)
            @test row.observation.sites == sites[w]
            if ismissing(sites[w].network_sites)
                @test ismissing(row.expected_count)
                @test ismissing(row.observation.cases)
                @test ismissing(row.model)
            else
                days_in_week = (2 + 7(w - 1)):(8 + 7(w - 1))
                signal = sum(shifted_rate[days_in_week] .* delayed[days_in_week])
                mean = sites[w].network_sites * signal
                @test row.reporting_signal ≈ signal
                @test row.expected_count ≈ mean
                @test row.model.phi == dispersion
                @test row.observation.cases == sample_reports(rng, NB2(mean, dispersion))
                @test isfinite(observation_loglikelihood(row.observation, row.model))
            end
        end
        @test rand(shifted_rng) == rand(rng)
        @test shifted.weekly[1].expected_count == baseline.weekly[1].expected_count
        @test shifted.weekly[2].expected_count > baseline.weekly[2].expected_count
        @test shifted.weekly[4].expected_count ≈ 2 * baseline.weekly[4].expected_count

        observations = getproperty.(shifted.weekly, :observation)
        models = getproperty.(shifted.weekly, :model)
        usable = (1, 2, 4)
        @test total_loglikelihood(observations, models) ≈
              sum(w -> observation_loglikelihood(observations[w], models[w]), usable)
        models[1] = missing
        @test_throws ArgumentError total_loglikelihood(observations, models)

        zero_reporting = simulate_surveillance(Xoshiro(seed), trajectory, first_day, weeks, sites;
                                               delay, reporting_rate=0, dispersion)
        @test zero_reporting.weekly[1].observation.cases == zero_reporting.weekly[1].expected_count == 0
        @test_throws ArgumentError simulate_surveillance(Xoshiro(seed), trajectory, first_day,
                                                        weeks .- Day(1), sites;
                                                        delay, reporting_rate=rate, dispersion)
    end

    @testset "US PCR positives" begin
        weeks = [first_day + Day(7w) for w in 0:3]
        tests = [ReportedTests(PCR, n) for n in (150, missing, 0, 200)]
        baseline = simulate_surveillance(Xoshiro(seed), trajectory, first_day, weeks, tests;
                                         delay, reporting_rate=rate, dispersion)
        shifted_rng = Xoshiro(seed)
        shifted = simulate_surveillance(shifted_rng, trajectory, first_day, weeks, tests;
                                        delay, reporting_rate=shifted_rate, dispersion)
        indexed_weeks = [(1 + 7w):(7 + 7w) for w in 0:3]
        indexed = RSVSeasonality.simulate_weekly_surveillance(Xoshiro(seed), trajectory,
                                                            indexed_weeks, tests;
                                                            delay, reporting_rate=shifted_rate, dispersion)
        @test isequal(getproperty.(indexed, :expected_count), getproperty.(shifted.weekly, :expected_count))
        @test getproperty.(indexed, :observation) == getproperty.(shifted.weekly, :observation)
        @test baseline.trajectory === shifted.trajectory
        @test getproperty.(shifted.weekly, :week_start) == weeks
        @test getproperty.(shifted.weekly, :week_end) == weeks .+ Day(6)
        @test getproperty.(shifted.weekly, :delayed_infections) ≈
              [sum(delayed[(1 + 7w):(7 + 7w)]) for w in 0:3]
        @test getproperty.(shifted.weekly, :delayed_infections) ==
              getproperty.(baseline.weekly, :delayed_infections)

        rng = Xoshiro(seed)
        for w in (1, 4)
            row = shifted.weekly[w]
            n = tests[w].tests
            days_in_week = (1 + 7(w - 1)):(7w)
            signal = sum(shifted_rate[days_in_week] .* delayed[days_in_week])
            probability = signal / (signal + n)
            @test row.reporting_signal ≈ signal
            @test row.model.p ≈ probability
            @test row.model.concentration == dispersion
            @test row.expected_count ≈ n * probability
            @test row.observation.denominator == tests[w]
            model = BetaBinomialPositivity(probability, dispersion)
            @test row.observation.positives == sample_positives(rng, n, model)
            @test isfinite(observation_loglikelihood(row.observation, row.model))
        end
        absent, untested = shifted.weekly[2:3]
        @test lab_coverage(absent.observation) == AbsentWeek
        @test ismissing(absent.expected_count) && ismissing(absent.model)
        @test lab_coverage(untested.observation) == ZeroTestWeek
        @test untested.observation.positives == untested.expected_count == 0
        @test ismissing(untested.model)
        @test rand(shifted_rng) == rand(rng)
        @test shifted.weekly[1].expected_count == baseline.weekly[1].expected_count
        @test shifted.weekly[4].model.p / (1 - shifted.weekly[4].model.p) ≈
              2 * baseline.weekly[4].model.p / (1 - baseline.weekly[4].model.p)

        observations = getproperty.(shifted.weekly, :observation)
        models = getproperty.(shifted.weekly, :model)
        usable = (1, 4)
        @test total_loglikelihood(observations, models) ≈
              sum(w -> observation_loglikelihood(observations[w], models[w]), usable)
        models[1] = missing
        @test_throws ArgumentError total_loglikelihood(observations, models)

        @test_throws ArgumentError simulate_surveillance(Xoshiro(seed), trajectory, first_day,
                                                        weeks, tests[1:3];
                                                        delay, reporting_rate=rate, dispersion)
        @test_throws ArgumentError simulate_surveillance(Xoshiro(seed), trajectory, first_day,
                                                        weeks, tests;
                                                        delay, reporting_rate=shifted_rate[1:end-1], dispersion)
        @test_throws ArgumentError simulate_surveillance(Xoshiro(seed), trajectory, first_day,
                                                        weeks .+ Day(7), tests;
                                                        delay, reporting_rate=rate, dispersion)
        @test_throws ArgumentError simulate_surveillance(Xoshiro(seed), trajectory, first_day,
                                                        weeks, [ReportedTests(Antigen, 100) for _ in weeks];
                                                        delay, reporting_rate=rate, dispersion)
    end
end
