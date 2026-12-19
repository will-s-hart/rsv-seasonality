# One log-odds multiplier on fixed beta-binomial predictions.

"""
    scale_beta_binomial_odds(model::BetaBinomialPositivity, log_multiplier)

Add `log_multiplier` to the predicted log odds and retain the concentration.
Supply an interior probability and a finite log multiplier. Use higher
precision if the scaled probability rounds to a boundary.
"""
function scale_beta_binomial_odds(model::BetaBinomialPositivity, log_multiplier::Real)
    (log_multiplier isa Bool || !isfinite(log_multiplier)) &&
        throw(ArgumentError("the log-odds multiplier must be finite"))
    p = model.p
    0 < p < 1 || throw(ArgumentError("odds calibration needs interior probabilities"))
    log_odds = log(p) - _log_complement(p) + log_multiplier
    odds = exp(-abs(log_odds))
    tail = odds / (1 + odds)
    # Form the small complement before subtracting from one.
    scaled = log_odds >= 0 ? 1 - tail : tail
    if log_odds >= 0 && 1 - 2tail < 1 && isone(1 - tail / 2)
        scaled = _beta_binomial_upper_probability(p, log_multiplier, tail)
    end
    0 < scaled < 1 ||
        throw(ArgumentError("the scaled probability rounded to a boundary; use higher precision"))
    return BetaBinomialPositivity(scaled, model.concentration)
end

function _beta_binomial_upper_probability(p, log_multiplier, tail)
    # Near the midpoint below one, recompute from the original odds.
    # Widen machine floats when the available precision can resolve the midpoint.
    T = tail isa Base.IEEEFloat && precision(BigFloat) > 2precision(tail) ?
        BigFloat : typeof(tail)
    probability = convert(T, p)
    # Split the exponential to keep the odds in range for tiny input probabilities.
    half_scale = exp(-convert(T, log_multiplier) / 2)
    odds = half_scale * (half_scale * (1 - probability) / probability)
    return oftype(tail, 1 - odds / (1 + odds))
end

function _beta_binomial_scale_score(observations, models, log_multiplier)
    score = slope = zero(log_multiplier)
    for (obs, fixed) in zip(observations, models)
        model = scale_beta_binomial_odds(fixed, log_multiplier)
        positives = obs.positives
        negatives = obs.denominator.tests - positives
        p = model.p
        q = 1 - p
        alpha, beta = model.concentration * p, model.concentration * q
        score += observation_loglikelihood(obs, model)

        # The first factors have slopes q and -p even if a shape underflows.
        if positives > 0
            slope += q * (1 + sum(i -> inv(1 + i / alpha), 1:(positives - 1); init=zero(p)))
        end
        if negatives > 0
            slope -= p * (1 + sum(i -> inv(1 + i / beta), 1:(negatives - 1); init=zero(p)))
        end
    end
    return score, slope
end

function _beta_binomial_quadratic_bound(weeks, left, right)
    return sum(weeks) do (log_odds, positive_bound, negative_bound)
        if log_odds + right <= 0
            return positive_bound
        elseif log_odds + left >= 0
            return negative_bound
        end
        return max(positive_bound, negative_bound)
    end
end

"""
    fit_beta_binomial_scale(observations, models; log_bounds, score_atol=1e-6)

Find one shared log-odds multiplier over the closed bounds for a single
target's tested calibration weeks. Supply fixed interior beta-binomial
predictions at the same concentration. The result gives `log_multiplier`,
`log_likelihood`, and `log_likelihood_upper_bound`. The difference between
the bounds is within `score_atol` in log units, subject to numerical
rounding. This controls objective accuracy, so distinct near-optimal
multipliers can still exist. Use the recorded training slice and choose
the interval before comparing scores.
"""
function fit_beta_binomial_scale(observations::AbstractVector{USObservation},
                                models::AbstractVector{<:BetaBinomialPositivity};
                                log_bounds::Tuple{Real,Real}, score_atol::Real=1e-6)
    length(observations) == length(models) ||
        throw(DimensionMismatch("need one fixed prediction per calibration week"))
    isempty(observations) && throw(ArgumentError("calibration needs at least one tested week"))
    all(obs -> lab_coverage(obs) == TestedWeek, observations) ||
        throw(ArgumentError("calibration needs tested weeks"))
    method = first(observations).method
    all(obs -> obs.method == method, observations) ||
        throw(ArgumentError("calibration needs one diagnostic method"))
    concentration = first(models).concentration
    all(model -> model.concentration == concentration, models) ||
        throw(ArgumentError("calibration needs one fixed concentration"))
    lower, upper = promote(_parameter_float(log_bounds[1]), _parameter_float(log_bounds[2]))
    (any(bound -> bound isa Bool, log_bounds) || !isfinite(upper - lower) || lower >= upper) &&
        throw(ArgumentError("calibration log bounds must be finite and increasing"))
    (score_atol isa Bool || !isfinite(score_atol) || score_atol <= 0) &&
        throw(ArgumentError("score_atol must be finite and positive"))

    left_score, _ = _beta_binomial_scale_score(observations, models, lower)
    right_score, _ = _beta_binomial_scale_score(observations, models, upper)
    best_log, best_score = left_score >= right_score ? (lower, left_score) : (upper, right_score)
    final_upper_bound = best_score
    pending = [(lower, upper)]

    # For a rising-factorial term with c = i / concentration and log odds z,
    # log(p + c) and log(1 - p + c) are each a shifted softplus (or affine
    # limit) minus softplus(z), plus a constant. Their second derivatives
    # are bounded above by 1/4. The c=0 terms are always concave. When z <= 0,
    # 1-p is concave in z, as is log(1-p + c). When z >= 0, the same
    # argument applies to log(p + c). If an interval crosses z=0, at each
    # point only one group can contribute positive curvature. Count those
    # terms before applying Taylor's inequality on each interval.
    eighth = inv(oftype(lower, 8))
    weeks = map(zip(observations, models)) do (obs, model)
        positives = obs.positives
        negatives = obs.denominator.tests - positives
        (log(model.p) - _log_complement(model.p),
         max(positives - 1, 0) * eighth, max(negatives - 1, 0) * eighth)
    end
    while !isempty(pending)
        left, right = pop!(pending)
        mid = left + (right - left) / 2
        score, slope = _beta_binomial_scale_score(observations, models, mid)
        if score > best_score
            best_log, best_score = mid, score
        end
        radius = max(mid - left, right - mid)
        quadratic = _beta_binomial_quadratic_bound(weeks, left, right)
        increase = radius * (abs(slope) + radius * quadratic)
        bound = min(zero(score), score + increase)
        if bound - best_score <= score_atol
            final_upper_bound = max(final_upper_bound, bound)
            continue
        end
        left < mid < right ||
            throw(ArgumentError("score tolerance requires a finer log-odds interval; use higher precision"))
        # A local slope orders the work only. Both halves must satisfy the bound.
        halves = ((left, mid), (mid, right))
        append!(pending, slope >= 0 ? halves : reverse(halves))
    end
    return (log_multiplier=best_log, log_likelihood=best_score,
            log_likelihood_upper_bound=max(best_score, final_upper_bound))
end
