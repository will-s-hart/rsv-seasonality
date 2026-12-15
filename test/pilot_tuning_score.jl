using Test
include("../scripts/pilot_tuning_score.jl")

@testset "Fixed-fit native tuning scores" begin
    id = "JP-01"
    days = Geo.opening(id):Day(1):last(TUNING_PERIOD)
    demo = constant_demography(100_000.0, length(days); births_per_day=5)
    intervals = (Date(2016, 12, 19), Date(2017, 1, 2), Date(2017, 12, 25))
    rows = [Dict("week_start" => string(start), "week_end" => string(start + Day(6)),
                 "strict_period" => i == 1 ? "train" : "tune") for (i, start) in enumerate(intervals)]
    weeks = [let i = Dates.value(start - first(days)) + 1; i:i+6; end for start in intervals]
    observations = [JapanObservation(20 + i, SentinelSites(10i, ReportingUnknown)) for i in 1:3]
    features = zeros(2, length(days))
    row = (; id, days, demo, rows, weeks, observations, features)
    weights = [0.7, -0.3]
    nuisance = [log(1.5), 0.55, log(1e-4), -6.0]
    local_fit = Dict("weights" => weights, "log_intercept" => nuisance[1],
                     "opening_susceptible_fraction" => opening_susceptible_fraction(nuisance),
                     "daily_prehistory_fraction" => exp(nuisance[3]), "reporting_scale" => exp(nuisance[4]))
    parameters = Dict("locations" => Dict(id => local_fit), "japan_nb2_shape" => 7.0)
    record = Dict("japan_law" => "nb2_offset", "pcr_law" => "binomial")
    fit = fixed_fit_predictions(row, parameters, record)
    training_means, _ = local_predictions(row, weights, nuisance, features)
    @test fit.means ≈ training_means .* [obs.sites.network_sites for obs in observations]

    # Predictions on opposite sides of the split share one daily trajectory.
    gap_day = last(weeks[1]) + 1
    features[1, gap_day] = 2.0
    carried = fixed_fit_predictions(row, parameters, record)
    @test carried.means[1] == fit.means[1]
    @test carried.means[2] > fit.means[2]
    @test length(carried.daily) == length(days)

    score = only(tuning_score_rows([row], parameters, record))
    @test score.training_weeks == 1
    @test [week.week_start for week in score.tuning] == collect(intervals[2:3])
    @test last(score.tuning).week_end == Date(2017, 12, 31)
    @test score.training_log_likelihood ≈ observation_loglikelihood(observations[1], NB2(carried.means[1], 7.0))
    @test [week.log_score for week in score.tuning] ≈
          [observation_loglikelihood(observations[i], NB2(carried.means[i], 7.0)) for i in 2:3]

    record["japan_law"] = "nb2_legacy"
    parameters["japan_nb2_shape"] = JAPAN_SHAPE
    legacy = fixed_fit_predictions(row, parameters, record)
    @test legacy.means .* [obs.sites.network_sites for obs in observations] ≈ carried.means

    pcr = [USObservation(PCR, 2i, ReportedTests(PCR, 100 + i)) for i in 1:3]
    us = (; row..., id="hhs5", observations=pcr)
    parameters["locations"][us.id] = local_fit
    p = conditional_test_positivity(fixed_fit_predictions(us, parameters, record).means[2], pcr[2].denominator.tests)
    @test first(only(tuning_score_rows([us], parameters, record)).tuning).log_score ≈
          observation_loglikelihood(pcr[2], BinomialPositivity(p))
    record["pcr_law"] = "beta_binomial"
    parameters["pcr_concentration"] = 80.0
    @test first(only(tuning_score_rows([us], parameters, record)).tuning).log_score ≈
          observation_loglikelihood(pcr[2], BetaBinomialPositivity(p, 80.0))
end

@testset "Fixed neural fit predictions" begin
    days = Date(2016, 12, 19):Day(1):Date(2017, 1, 15)
    id = "JP-01"
    demo = constant_demography(100_000.0, length(days); births_per_day=5)
    weekly = [1:7, 15:21, 22:28]
    observations = [JapanObservation(3i, SentinelSites(10i, ReportingUnknown)) for i in 1:3]
    weather = [sin(t / (3 + 2k)) for k in 1:2, t in eachindex(days)]
    reference = weather[:, 1:13]
    raw = (; id, days, demo, weeks=weekly, observations, standardised_weather=weather)
    row = only(training_fit_panel([raw], "shared_neural"; hidden_units=2, reference))
    weights = [0.3, -0.4, 0.2, 0.5, -0.1, 0.2, 0.7, -0.2]
    nuisance = [log(1.5), 0.55, log(1e-4), -6.0]
    local_fit = Dict("weights" => weights, "log_intercept" => nuisance[1],
                     "opening_susceptible_fraction" => opening_susceptible_fraction(nuisance),
                     "daily_prehistory_fraction" => exp(nuisance[3]), "reporting_scale" => exp(nuisance[4]))
    parameters = Dict("locations" => Dict(id => local_fit))
    record = Dict("japan_law" => "nb2_offset")
    fixed = fixed_fit_predictions(row, parameters, record)
    response = climate_response(reshape(weights, 2, 4), weather, reference)
    @test mean(response[1:13]) ≈ 0 atol=1e-14
    expected, _ = local_predictions(row, [1], nuisance, reshape(response, 1, :))
    @test fixed.means ≈ expected .* [obs.sites.network_sites for obs in observations]

    pcr = [USObservation(PCR, 2i, ReportedTests(PCR, 100 + i)) for i in 1:3]
    us_raw = (; raw..., id="hhs5", observations=pcr)
    mixed = training_fit_panel([raw, us_raw], "country_mixed_neural"; hidden_units=2, reference)
    deviation = [0.2, -0.3]
    mixed_fit = merge(local_fit, Dict("weights" => vcat(weights, deviation)))
    parameters["locations"] = Dict(row.id => mixed_fit for row in mixed)
    for (mixed_row, sign) in zip(mixed, (1, -1))
        country_weights = vcat(weights[1:6], weights[7:8] .+ sign .* deviation)
        country_response = climate_response(reshape(country_weights, 2, 4), weather, reference)
        @test mean(country_response[1:13]) ≈ 0 atol=1e-14
        expected, _ = local_predictions(mixed_row, [1], nuisance, reshape(country_response, 1, :))
        if sign == 1
            expected .*= [obs.sites.network_sites for obs in observations]
        end
        @test fixed_fit_predictions(mixed_row, parameters, record).means ≈ expected
    end
end
