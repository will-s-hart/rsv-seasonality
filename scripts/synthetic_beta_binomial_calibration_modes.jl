#!/usr/bin/env julia

using RSVSeasonality

const FIXED_PROBABILITIES = (0.05, 0.95)
const CONCENTRATION = 350.0
const TESTS = 100
const LOG_BOUNDS = (-3.0, 4.0)

probability(p, log_scale) = conditional_test_positivity(exp(log_scale) * p, 1 - p)

function beta_derivatives(y, p)
    alpha = CONCENTRATION * p
    beta = CONCENTRATION * (1 - p)
    positive = 0:(y - 1)
    negative = 0:(TESTS - y - 1)
    slope = CONCENTRATION * (sum(i -> inv(alpha + i), positive) -
                             sum(i -> inv(beta + i), negative))
    curvature = -CONCENTRATION^2 * (sum(i -> inv(alpha + i)^2, positive) +
                                    sum(i -> inv(beta + i)^2, negative))
    return slope, curvature
end

function beta_log_scale_derivatives(counts, log_scale)
    slope = 0.0
    curvature = 0.0
    for (y, fixed) in zip(counts, FIXED_PROBABILITIES)
        p = probability(fixed, log_scale)
        probability_slope, probability_curvature = beta_derivatives(y, p)
        p_derivative = p * (1 - p)
        slope += probability_slope * p_derivative
        curvature += probability_curvature * p_derivative^2 +
                     probability_slope * p_derivative * (1 - 2p)
    end
    return slope, curvature
end

function bracketed_root(f, lower, upper)
    lower_positive = f(lower) > 0
    @assert lower_positive != (f(upper) > 0)
    while upper - lower > 1e-11
        middle = (lower + upper) / 2
        if (f(middle) > 0) == lower_positive
            lower = middle
        else
            upper = middle
        end
    end
    return (lower + upper) / 2
end

function interval_score_bound(observations, counts)
    # Each term is concave in p, so its tangent bounds the score across
    # that term's probability range. Sum the bounds over the two weeks.
    modes = map(counts) do y
        bracketed_root(p -> first(beta_derivatives(y, p)), 1e-8, 1 - 1e-8)
    end
    grid = range(LOG_BOUNDS...; length=8193)
    return maximum(zip(grid[1:end-1], grid[2:end])) do (left, right)
        sum(zip(observations, counts, FIXED_PROBABILITIES, modes)) do (obs, y, fixed, mode)
            p_low, p_high = probability(fixed, left), probability(fixed, right)
            p = clamp(mode, p_low, p_high)
            score = observation_loglikelihood(obs, BetaBinomialPositivity(p, CONCENTRATION))
            slope = first(beta_derivatives(y, p))
            return score + max(slope * (p_low - p), slope * (p_high - p))
        end
    end
end

function report_fixture(label, counts)
    observations = map(y -> USObservation(PCR, y, ReportedTests(PCR, TESTS)), counts)
    function beta_score(log_scale)
        return sum(zip(observations, FIXED_PROBABILITIES)) do (obs, fixed)
            model = BetaBinomialPositivity(probability(fixed, log_scale), CONCENTRATION)
            observation_loglikelihood(obs, model)
        end
    end
    slope(log_scale) = first(beta_log_scale_derivatives(counts, log_scale))
    binomial_slope(log_scale) = sum(y - TESTS * probability(p, log_scale)
                                    for (y, p) in zip(counts, FIXED_PROBABILITIES))

    left = bracketed_root(slope, -3.0, -1.0)
    middle = bracketed_root(slope, -1.0, 1.0)
    right = bracketed_root(slope, 1.0, 4.0)
    stationary = (left, middle, right)
    curvatures = map(x -> last(beta_log_scale_derivatives(counts, x)), stationary)
    @assert curvatures[1] < 0 < curvatures[2] && curvatures[3] < 0
    for x in stationary
        difference = (beta_score(x + 1e-4) - beta_score(x - 1e-4)) / 2e-4
        @assert isapprox(slope(x), difference; atol=3e-7)
    end

    scores = map(beta_score, stationary)
    score_bound = interval_score_bound(observations, counts)
    single_root = bracketed_root(slope, LOG_BOUNDS...)
    binomial_root = bracketed_root(binomial_slope, LOG_BOUNDS...)
    @assert 0 <= score_bound - maximum(scores) < 0.015
    println(join((label, "beta_binomial", "left_peak", left, scores[1], curvatures[1]), '\t'))
    println(join((label, "beta_binomial", "local_minimum", middle, scores[2], curvatures[2]), '\t'))
    println(join((label, "beta_binomial", "right_peak", right, scores[3], curvatures[3]), '\t'))
    println(join((label, "beta_binomial", "single_bisection", single_root, beta_score(single_root), ""), '\t'))
    println(join((label, "beta_binomial", "interval_upper_bound", "", score_bound, ""), '\t'))
    println(join((label, "binomial", "unique_peak", binomial_root, "", ""), '\t'))
    return scores, beta_score(single_root)
end

println("fixture\tlaw\tpoint\tlog_multiplier\tlog_likelihood\tcurvature")
symmetric, _ = report_fixture("symmetric", (50, 50))
asymmetric, single = report_fixture("asymmetric", (49, 50))
@assert isapprox(symmetric[1], symmetric[3]; atol=1e-10)
@assert asymmetric[1] - single > 1.8
