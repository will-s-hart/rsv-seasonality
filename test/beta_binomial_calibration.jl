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

    # The intervals can cross p=1/2 at different multipliers in each week.
    # These unequal count partitions give two local maxima; the higher
    # positive-log-odds peak is from an independent 60-digit beta integral.
    unequal_counts = [USObservation(PCR, y, ReportedTests(PCR, n))
                      for (n, y) in ((57, 47), (166, 125), (175, 38))]
    unequal_models = [BetaBinomialPositivity(p, 60) for p in (0.69, 0.11, 0.72)]
    asymmetric = fit(unequal_counts, unequal_models; log_bounds=(-4.0, 5.0), score_atol=1e-8)
    @test asymmetric.log_multiplier ≈ 1.980908950367409 atol=2e-4
    @test asymmetric.log_likelihood ≈ -74.55067142075535 atol=1e-8
    @test asymmetric.log_likelihood <= -74.55067142075535 + 1e-12
    @test asymmetric.log_likelihood_upper_bound >= -74.55067142075535 - 1e-12
    @test 0 <= asymmetric.log_likelihood_upper_bound - asymmetric.log_likelihood <= 1e-8

    for (y, endpoint) in ((0, first(bounds)), (100, last(bounds)))
        single = [USObservation(PCR, y, ReportedTests(PCR, 100))]
        result = fit(single, predictions[1:1]; log_bounds=bounds)
        @test result.log_multiplier == endpoint
        @test 0 <= result.log_likelihood_upper_bound - result.log_likelihood <= 1e-6
    end

    scaled = scale_beta_binomial_odds(BetaBinomialPositivity(0.2, 350), log(2))
    @test scaled.p ≈ 1 / 3
    @test scaled.concentration == 350

    near_one = BetaBinomialPositivity(prevfloat(1.0), 350)
    near_cutoff = BetaBinomialPositivity(prevfloat(1.0, 5), 350)
    cutoff_shift = 2.3025850929940463
    precision_error = ArgumentError("the scaled probability rounded to a boundary; use higher precision")
    for (fixed, log_multiplier, expected) in (
        (near_one, 0.0, near_one.p),
        (near_one, log(1.5), near_one.p),
        (near_one, log(2.0), near_one.p),
        (near_one, log(4.0), 1.0),
        (near_cutoff, prevfloat(cutoff_shift), near_one.p),
        (near_cutoff, cutoff_shift, 1.0),
    )
        reference = setprecision(BigFloat, 512) do
            p = BigFloat(fixed.p)
            odds = exp(BigFloat(log_multiplier)) * p / (1 - p)
            Float64(odds / (1 + odds))
        end
        @test reference == expected
        if isone(expected)
            @test_throws precision_error scale_beta_binomial_odds(fixed, log_multiplier)
        else
            @test scale_beta_binomial_odds(fixed, log_multiplier).p === expected
        end
    end
    dual_interior = scale_beta_binomial_odds(near_cutoff, Dual(prevfloat(cutoff_shift), 1.0))
    @test dual_interior.p isa Dual
    @test value(dual_interior.p) == near_one.p
    @test_throws precision_error scale_beta_binomial_odds(near_cutoff, Dual(cutoff_shift, 1.0))

    precision_cutoff = BetaBinomialPositivity(prevfloat(1.0, 127), 350)
    precision_shift = 5.537334267018551
    smallest = nextfloat(0.0)
    near_zero = BetaBinomialPositivity(smallest, 350)
    twice_smallest = BetaBinomialPositivity(2smallest, 350)
    # The fast log-odds path gives the same result for both adjacent shifts
    # in each lower pair. It rounds up for the first pair and down for the second.
    lower_interior = -0.6931471805599453
    second_lower_interior = -1.3862943611198906
    for (fixed, shift, expected) in (
        (precision_cutoff, prevfloat(precision_shift), near_one.p),
        (precision_cutoff, precision_shift, 1.0),
        (near_zero, prevfloat(lower_interior), 0.0),
        (near_zero, lower_interior, smallest),
        (twice_smallest, prevfloat(second_lower_interior), 0.0),
        (twice_smallest, second_lower_interior, smallest),
    )
        reference = setprecision(BigFloat, 512) do
            p = BigFloat(fixed.p)
            odds = exp(BigFloat(shift)) * p / (1 - p)
            Float64(odds / (1 + odds))
        end
        @test reference === expected
        for bits in (32, 53, 106, 107, 256)
            setprecision(BigFloat, bits) do
                if iszero(reference) || isone(reference)
                    @test_throws precision_error scale_beta_binomial_odds(fixed, shift)
                else
                    @test scale_beta_binomial_odds(fixed, shift).p === reference
                end
                @test precision(BigFloat) == bits
            end
        end
    end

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

@testset "Concurrent beta-binomial cutoff precision" begin
    # Exercise the threaded regression even when the package tests have one thread.
    probe = quote
        @testset "Cutoff precision across tasks" begin
            cases = (
                (BetaBinomialPositivity(prevfloat(1.0, 127), 350), prevfloat(5.537334267018551), prevfloat(1.0)),
                (BetaBinomialPositivity(nextfloat(0.0), 350), -0.6931471805599453, nextfloat(0.0)),
            )
            setprecision(BigFloat, 106) do
                for (model, shift, expected) in cases
                    @test scale_beta_binomial_odds(model, shift).p === expected
                end
                ready = Channel{Nothing}(4)
                start = Base.Event()
                observer = Threads.@spawn begin
                    bits = precision(BigFloat)
                    put!(ready, nothing)
                    wait(start)
                    all(1:10_000) do _
                        yield()
                        precision(BigFloat(1)) == bits
                    end
                end
                calibrators = map(1:3) do _
                    Threads.@spawn begin
                        bits = precision(BigFloat)
                        put!(ready, nothing)
                        wait(start)
                        all(1:1_000) do _
                            all(cases) do (model, shift, expected)
                                scale_beta_binomial_odds(model, shift).p === expected &&
                                    precision(BigFloat) == bits
                            end
                        end
                    end
                end
                foreach(_ -> take!(ready), 1:4)
                notify(start)
                @test all(fetch.(calibrators))
                @test fetch(observer)
                @test precision(BigFloat) == 106
            end
        end
    end
    script = "using Test, RSVSeasonality\n" * string(probe)
    julia = Base.julia_cmd()
    project = dirname(dirname(@__FILE__))
    @test success(pipeline(`$julia --startup-file=no --threads=4 --project=$project -e $script`;
                           stdout, stderr))
end
