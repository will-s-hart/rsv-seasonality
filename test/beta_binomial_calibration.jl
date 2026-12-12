@testset "Bounded beta-binomial odds calibration" begin
    fit = fit_beta_binomial_scale
    counts = [USObservation(PCR, y, ReportedTests(PCR, 100)) for y in (49, 50)]
    predictions = [BetaBinomialPositivity(p, 350) for p in (0.05, 0.95)]
    bounds = (-3.0, 4.0)
    result = fit(counts, predictions; log_bounds=bounds, score_atol=1e-8)
    score(x) = total_loglikelihood(counts, scale_beta_binomial_odds.(predictions, x))
    # The two local peaks from a separate log-beta computation differ by
    # about 1.847 log units. A fit starting from the whole-bracket score root
    # can select the inferior positive-log-odds peak.
    @test result.log_multiplier < -1
    @test result.log_likelihood ≈ score(result.log_multiplier) atol=1e-12
    @test 0 <= result.log_likelihood_upper_bound - result.log_likelihood <= 1e-8
    @test result.log_likelihood ≈ -87.59416178508162 atol=1e-8
    @test result.log_likelihood - score(2.636618105853122) ≈ 1.846642685531884 atol=1e-8

    symmetric = [USObservation(PCR, 50, ReportedTests(PCR, 100)) for _ in 1:2]
    tied = fit(symmetric, predictions; log_bounds=bounds, score_atol=1e-8)
    score_tied = total_loglikelihood(symmetric,
        scale_beta_binomial_odds.(predictions, -tied.log_multiplier))
    @test tied.log_likelihood ≈ score_tied atol=1e-11
    @test abs(tied.log_multiplier) > 1

    for (y, endpoint) in ((0, first(bounds)), (100, last(bounds)))
        single = [USObservation(PCR, y, ReportedTests(PCR, 100))]
        result = fit(single, predictions[1:1]; log_bounds=bounds)
        @test result.log_multiplier == endpoint
        @test 0 <= result.log_likelihood_upper_bound - result.log_likelihood <= 1e-6
    end

    scaled = scale_beta_binomial_odds(BetaBinomialPositivity(0.2, 350), log(2))
    @test scaled.p ≈ 1 / 3
    @test scaled.concentration == 350
    model = BetaBinomialPositivity(0.5, 350)
    scaled_score(x) = observation_loglikelihood(counts[1], scale_beta_binomial_odds(model, x[1]))
    for log_multiplier in (-2.0, 0.0, 2.0)
        point = [log_multiplier]
        @test dual_gradient(scaled_score, point) ≈ central_difference_gradient(scaled_score, point) atol=1e-7
    end
    precise = fit(counts[1:1], [BetaBinomialPositivity(big"0.2", big"350")];
                  log_bounds=(big"-4.0", big"4.0"))
    @test precise.log_likelihood isa BigFloat
    @test 0 <= precise.log_likelihood_upper_bound - precise.log_likelihood <= 1e-6
    @test_throws ArgumentError scale_beta_binomial_odds(BetaBinomialPositivity(1, 350), 0)
    @test_throws ArgumentError scale_beta_binomial_odds(predictions[1], Inf)
    @test_throws ArgumentError fit(counts, predictions; log_bounds=(1, 1))
    @test_throws ArgumentError fit(counts, predictions; log_bounds=(-Inf, 1))
    @test_throws ArgumentError fit(counts, predictions; log_bounds=bounds, score_atol=-1)
    @test_throws DimensionMismatch fit(counts, predictions[1:1]; log_bounds=bounds)
    absent = [USObservation(PCR, missing, ReportedTests(PCR, missing))]
    @test_throws ArgumentError fit(absent, predictions[1:1]; log_bounds=bounds)
    mixed = [counts[1], USObservation(Antigen, 49, ReportedTests(Antigen, 100))]
    @test_throws ArgumentError fit(mixed, predictions; log_bounds=bounds)
    varied = [predictions[1], BetaBinomialPositivity(0.95, 20)]
    @test_throws ArgumentError fit(counts, varied; log_bounds=bounds)
end
