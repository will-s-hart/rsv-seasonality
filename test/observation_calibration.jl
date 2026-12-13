@testset "One-multiplier observation calibration on fixed predictions" begin
    sites = SentinelSites(35, ReportingUnknown)
    japan = [JapanObservation(cases, sites) for cases in (10, 30, 20, 1000)]
    japan_models = fill(NB2(10, 15), 4)
    us = [USObservation(PCR, positives, ReportedTests(PCR, 100))
          for positives in (20, 30, 50, 100)]
    us_models = fill(BinomialPositivity(0.2), 4)
    for (observations, models) in ((japan, japan_models), (us, us_models))
        calibration = view(observations, 1:3)
        fixed = view(models, 1:3)
        scale = fit_observation_scale(calibration, fixed; log_bounds=(-4.0, 4.0))
        @test scale ≈ 2.0 atol=1e-9
        @test total_loglikelihood(calibration, scale_observation.(fixed, scale)) >
              total_loglikelihood(calibration, fixed)
        @test_throws ArgumentError fit_observation_scale(calibration, fixed; log_bounds=(0.0, 0.5))
        @test_throws ArgumentError fit_observation_scale(calibration, fixed; log_bounds=(4.0, -4.0))
        @test_throws DimensionMismatch fit_observation_scale(calibration, models; log_bounds=(-4.0, 4.0))
    end

    @test scale_observation(NB2(10, 15), 2).mu == 20
    @test scale_observation(NB2(10, 15), 2).phi == 15
    @test iszero(scale_observation(NB2(0, 15), 2).mu)
    @test_throws ArgumentError scale_observation(NB2(1e308, 15), 2.0)
    @test_throws ArgumentError scale_observation(NB2(nextfloat(0.0), 15), 0.25)
    @test scale_observation(BinomialPositivity(0.2), 2).p ≈ 1 / 3
    @test scale_observation(BinomialPositivity(0), 2).p == 0
    @test scale_observation(BinomialPositivity(1), 2).p == 1
    @test_throws ArgumentError scale_observation(BinomialPositivity(1), 0)
    near_zero = BinomialPositivity(nextfloat(0.0))
    near_one = BinomialPositivity(prevfloat(1.0))
    for model in (near_zero, BinomialPositivity(0.2), near_one)
        @test scale_observation(model, 1.0).p === model.p
    end
    upper_scaled = scale_observation(near_one, 2.0)
    @test upper_scaled.p == near_one.p
    @test isfinite(observation_loglikelihood(USObservation(PCR, 99, ReportedTests(PCR, 100)),
                                              upper_scaled))
    @test_throws ArgumentError scale_observation(near_one, 3.0)
    @test_throws ArgumentError scale_observation(near_zero, 0.5)
    @test scale_observation(BinomialPositivity(0.49), near_zero.p).p == near_zero.p
    lower_scaled = scale_observation(BinomialPositivity(BigFloat(near_zero.p)), 0.5)
    @test 0 < lower_scaled.p < near_zero.p
    @test isfinite(observation_loglikelihood(USObservation(PCR, 1, ReportedTests(PCR, 100)),
                                              lower_scaled))
    # The score balances the tiny negative and positive tails across two weeks.
    one_test = ReportedTests(PCR, 1)
    opposite_counts = [USObservation(PCR, 1, one_test), USObservation(PCR, 0, one_test)]
    opposite_models = [near_one, BinomialPositivity(eps() / 4)]
    opposite_scale = fit_observation_scale(opposite_counts, opposite_models; log_bounds=(-1.0, 1.0))
    @test opposite_scale ≈ sqrt(2.0) atol=1e-10 rtol=0
    setprecision(BigFloat, 256) do
        precise_models = [BinomialPositivity(BigFloat(model.p)) for model in opposite_models]
        precise_scale = fit_observation_scale(opposite_counts, precise_models; log_bounds=(big"-1.0", big"1.0"))
        @test opposite_scale ≈ precise_scale atol=1e-10 rtol=0
    end
    @test all(model -> 0 < scale_observation(model, opposite_scale).p < 1, opposite_models)
    function opposite_score(log_scale)
        return sum(RSVSeasonality._observation_scale_score(obs, model, exp(log_scale[1]))
                   for (obs, model) in zip(opposite_counts, opposite_models))
    end
    root_log_scale = [log(opposite_scale)]
    @test dual_gradient(opposite_score, root_log_scale) ≈
          central_difference_gradient(opposite_score, root_log_scale) atol=1e-24 rtol=0
    @test fit_observation_scale(japan[3:3], japan_models[3:3]; log_bounds=(-4.0, 709.0)) ≈ 2.0 atol=1e-9
    @test fit_observation_scale(japan[3:3], [NB2(10, 1e-300)]; log_bounds=(-4.0, 75.0)) ≈ 2.0 atol=1e-9
    for (counts, models, expected_scale) in (
        ((0, 20), [NB2(1e308, 1e-300), NB2(10, 15)], 2.0),
        ((1, 0), [NB2(nextfloat(0.0), 15), NB2(8, 15)], 15 / 112),
    )
        observations = [JapanObservation(count, sites) for count in counts]
        @test_throws ArgumentError fit_observation_scale(observations, models; log_bounds=(-4.0, 4.0))
        setprecision(BigFloat, 256) do
            precise_models = [NB2(BigFloat(model.mu), BigFloat(model.phi)) for model in models]
            scale = fit_observation_scale(observations, precise_models; log_bounds=(big"-4.0", big"4.0"))
            @test scale ≈ expected_scale atol=1e-9 rtol=0
            calibrated = scale_observation.(precise_models, scale)
            @test all(model -> isfinite(model.mu) && model.mu > 0, calibrated)
            @test isfinite(total_loglikelihood(observations, calibrated))
        end
    end
    @test fit_observation_scale(us[1:3], us_models[1:3]; log_bounds=(-744.0, 709.0)) ≈ 2.0 atol=1e-9
    @test_throws ArgumentError fit_observation_scale(JapanObservation[], NB2[]; log_bounds=(-4.0, 4.0))
    @test_throws ArgumentError fit_observation_scale(
        [JapanObservation(missing, sites)], [NB2(10, 15)]; log_bounds=(-4.0, 4.0))
    @test_throws ArgumentError fit_observation_scale(
        [japan[1]], [NB2(0, 15)]; log_bounds=(-4.0, 4.0))
    @test_throws ArgumentError fit_observation_scale(
        [USObservation(PCR, 0, ReportedTests(PCR, 0))], [us_models[1]]; log_bounds=(-4.0, 4.0))
    @test_throws ArgumentError fit_observation_scale(
        [us[1]], [BetaBinomialPositivity(0.2, 15)]; log_bounds=(-4.0, 4.0))
    @test_throws ArgumentError fit_observation_scale(
        [japan[2], us[2]], [japan_models[2], us_models[2]]; log_bounds=(-4.0, 4.0))
    antigen = [USObservation(Antigen, row.positives, ReportedTests(Antigen, row.denominator.tests))
               for row in us[1:3]]
    @test_throws ArgumentError fit_observation_scale(
        [us[2], antigen[2]], us_models[1:2]; log_bounds=(-4.0, 4.0))
    @test fit_observation_scale(antigen, us_models[1:3]; log_bounds=(-4.0, 4.0)) ≈ 2.0 atol=1e-9
    compact_scale = fit_observation_scale(view(japan, 1:3), view(japan_models, 1:3);
                                          log_bounds=(Float16(-4), Float16(4)))
    @test compact_scale ≈ 2.0 atol=0.005

    function calibrated_score(log_scale)
        single_scale = exp(log_scale[1])
        return observation_loglikelihood(japan[3], scale_observation(japan_models[3], single_scale)) +
               observation_loglikelihood(us[3], scale_observation(us_models[3], single_scale))
    end
    for point in ([0.0], [0.4])
        @test dual_gradient(calibrated_score, point) ≈ central_difference_gradient(calibrated_score, point) atol=1e-7
    end
end
