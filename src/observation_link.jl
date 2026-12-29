# Link daily renewal infections to weekly surveillance likelihoods.

"""
    delayed_infections(trajectory, delay::DiscreteDelay)

Daily convolution `o_t = sum_l d_l i_{t-l}` of infections with an
infection-to-observation delay, for model days `1, ..., D`. The trajectory's
prehistory must cover the longest delay.
"""
delayed_infections(trajectory::RenewalTrajectory, delay::DiscreteDelay) =
    _delayed_infections(trajectory.infection_history, trajectory.prehistory_days, delay)

function _delayed_infections(history, P, delay)
    max_lag(delay) <= P ||
        throw(ArgumentError("the trajectory prehistory must cover the longest observation delay"))
    days = length(history) - P
    T = promote_type(eltype(history), eltype(delay.mass))
    delayed = Vector{T}(undef, days)
    for t in 1:days
        total = zero(T)
        for (k, m) in enumerate(delay.mass)
            total += m * history[P + t - (delay.first_lag + k - 1)]
        end
        delayed[t] = total
    end
    return delayed
end

"""
    weekly_totals(daily, weeks; ascertainment=1)

Expected weekly values `mu_w = sum_{t in weeks[w]} rho_t daily_t` for model-day
ranges `weeks`. The ascertainment `rho` is a nonnegative scalar or one value
per model day and is applied on the observation day.
"""
function weekly_totals(daily::AbstractVector{<:Real},
                       weeks::AbstractVector{<:AbstractUnitRange{<:Integer}};
                       ascertainment=1)
    days = length(daily)
    _check_daily_input(ascertainment, days, "ascertainment")
    T = promote_type(eltype(daily), eltype(ascertainment))
    totals = Vector{T}(undef, length(weeks))
    for (w, week) in enumerate(weeks)
        (!isempty(week) && first(week) >= 1 && last(week) <= days) ||
            throw(ArgumentError("observation week $(w) must be a nonempty range of model days"))
        total = zero(T)
        for t in week
            total += _daily_value(ascertainment, t) * daily[t]
        end
        totals[w] = total
    end
    return totals
end

"""
    expected_weekly_reports(trajectory, delay, weeks; ascertainment=1)

Expected reported counts `mu_w = sum_{t in w} rho_t sum_l d_l i_{t-l}` for a
count stream such as NESID sentinel reports. See [`delayed_infections`](@ref)
and [`weekly_totals`](@ref).
"""
expected_weekly_reports(trajectory::RenewalTrajectory, delay::DiscreteDelay, weeks;
                        ascertainment=1) =
    weekly_totals(delayed_infections(trajectory, delay), weeks; ascertainment=ascertainment)

"""
    conditional_test_positivity(rsv_mean, other_mean)

Test-positive probability `A / (A + B)` for expected RSV-positive tests `A`
and expected RSV-negative tests `B` in the same method and week.

If positive and negative tests are independent Poisson counts with these
means, the number of positives given the reported total `n` is exactly
binomial with this probability. `A` is typically an ascertainment-scaled
[`expected_weekly_reports`](@ref) and `B` a model for testing of other
illness. Only the ratio `A / B` is identified from conditional positivity.
"""
function conditional_test_positivity(rsv_mean::Real, other_mean::Real)
    (rsv_mean isa Bool || !isfinite(rsv_mean) || rsv_mean < 0) &&
        throw(ArgumentError("the expected RSV-positive tests must be finite and nonnegative"))
    (other_mean isa Bool || !isfinite(other_mean) || other_mean <= 0) &&
        throw(ArgumentError("the expected RSV-negative tests must be finite and positive"))
    if rsv_mean <= other_mean
        ratio = rsv_mean / other_mean
        return ratio / (1 + ratio)
    end
    return inv(1 + other_mean / rsv_mean)
end

function _check_observation_scale(scale::Real)
    (scale isa Bool || !isfinite(scale) || scale <= 0) &&
        throw(ArgumentError("the observation scale must be finite and positive"))
end

"""
    scale_observation(model, scale)

Multiply an NB2 mean or binomial odds by a positive scale. Preserve the
NB2 shape and keep zero means and binomial boundary probabilities unchanged.
Use higher precision if a scaled positive mean overflows or rounds to zero,
or if an interior probability rounds to a boundary.
"""
function scale_observation(model::NB2, scale::Real)
    _check_observation_scale(scale)
    mean = scale * model.mu
    (isfinite(mean) && (iszero(model.mu) || mean > 0)) ||
        throw(ArgumentError("scaled NB2 mean is outside the working precision. Use a higher-precision mean or scale"))
    return NB2(mean, model.phi)
end

function scale_observation(model::BinomialPositivity, scale::Real)
    _check_observation_scale(scale)
    p = model.p
    p == 1 && return model
    scaled = _scaled_binomial_probability(p, scale)
    return BinomialPositivity(_require_probability_support(p, scaled))
end

function _scaled_binomial_probability(p, scale)
    if isone(scale)
        # Preserve the input at unit scale and retain the scale derivative.
        return (scale * p) / (1 + (scale - 1) * p)
    end
    positives = scale * p
    negatives = 1 - p
    scaled = conditional_test_positivity(positives, negatives)
    if isone(scaled)
        # Form the small complement before subtracting from one.
        return 1 - conditional_test_positivity(negatives, positives)
    elseif iszero(scaled) && p > 0
        # Form the odds first if multiplying the positive signal underflowed.
        odds = scale * (p / negatives)
        return odds / (1 + odds)
    end
    return scaled
end

function _check_calibration_pair(obs::JapanObservation, model::NB2)
    (!ismissing(obs.cases) && model.mu > 0) ||
        throw(ArgumentError("NB2 calibration needs an observed count and a positive mean per week"))
end

function _check_calibration_pair(obs::USObservation, model::BinomialPositivity)
    (lab_coverage(obs) == TestedWeek && 0 < model.p < 1) ||
        throw(ArgumentError("binomial calibration needs tested weeks and probabilities inside (0, 1)"))
end

_check_calibration_pair(obs, model) =
    throw(ArgumentError("calibration supports Japan NB2 and US binomial observation pairs"))

function _observation_scale_score(obs::JapanObservation, model::NB2, scale)
    mean = scale * model.mu
    ratio = mean / model.phi
    isfinite(ratio) && return (obs.cases - mean) / (1 + ratio)

    # Factor the mean out of both terms when the mean-to-shape ratio overflows.
    if isfinite(mean)
        return model.phi * ((obs.cases - mean) / mean) / (1 + model.phi / mean)
    end
    relative_count = (obs.cases / scale) / model.mu
    reciprocal_ratio = (model.phi / scale) / model.mu
    return model.phi * (relative_count - 1) / (1 + reciprocal_ratio)
end

function _observation_scale_score(obs::USObservation, model::BinomialPositivity, scale)
    positives = scale * model.p
    negatives = 1 - model.p
    tests = obs.denominator.tests
    if positives > negatives
        # Use the smaller tail directly so rounding the positive probability
        # does not dominate scores from weeks close to all positive.
        q = conditional_test_positivity(negatives, positives)
        return tests * q - (tests - obs.positives)
    end
    p = _scaled_binomial_probability(model.p, scale)
    return obs.positives - tests * p
end

"""
    fit_observation_scale(observations, models; log_bounds)

Fit one multiplier to one location's observed calibration slice and its
corresponding fixed predictions. Pass the calibration weeks only. Use one
likelihood family (Japan NB2 or US binomial) and, for US observations, one
diagnostic method. The caller supplies a single location for all rows. Each
paired count and prediction must inform the scale. The returned multiplier
has a score root strictly inside the prespecified log-scale bounds. All
calibrated NB2 means remain finite and positive and all calibrated binomial
probabilities stay inside (0, 1) at that multiplier.
"""
function fit_observation_scale(observations::AbstractVector, models::AbstractVector;
                               log_bounds::Tuple{Real,Real})
    indices = eachindex(observations, models)
    isempty(indices) && throw(ArgumentError("calibration needs at least one observed week"))
    first_observation = observations[first(indices)]
    for i in indices
        observation = observations[i]
        _check_calibration_pair(observation, models[i])
        typeof(observation) === typeof(first_observation) ||
            throw(ArgumentError("calibration needs one likelihood family"))
        if observation isa USObservation
            observation.method == first_observation.method ||
                throw(ArgumentError("calibration needs one diagnostic method"))
        end
    end
    lower, upper = log_bounds
    lower < upper || throw(ArgumentError("calibration log bounds must be increasing"))
    _check_observation_scale(exp(lower))
    _check_observation_scale(exp(upper))
    function score(log_scale)
        scale = exp(log_scale)
        return sum(i -> _observation_scale_score(observations[i], models[i], scale), indices)
    end
    score(lower) > 0 > score(upper) ||
        throw(ArgumentError("the calibration score root lies outside the open log-scale bounds"))
    while upper - lower > 1e-10
        middle = (lower + upper) / 2
        lower < middle < upper || break
        if score(middle) > 0
            lower = middle
        else
            upper = middle
        end
    end
    multiplier = exp((lower + upper) / 2)
    foreach(model -> scale_observation(model, multiplier), models)
    return multiplier
end

"""
    total_loglikelihood(observations, models; week_weights=nothing, kwargs...)

Sum of [`observation_loglikelihood`](@ref) over paired observations and
likelihood models, skipping weeks without an observed response. Optional
nonnegative integer `week_weights` multiply the corresponding log-likelihood
terms. Zero-weight weeks are skipped before evaluating their likelihood.
Keyword arguments (e.g. `coverage_adjustment` for Japan) are passed through.
Returns zero when no observed week has positive weight.
"""
function total_loglikelihood(observations::AbstractVector, models::AbstractVector;
                             week_weights=nothing, kwargs...)
    length(observations) == length(models) ||
        throw(ArgumentError("need one likelihood model per observation"))
    weights = if isnothing(week_weights)
        Iterators.repeated(1, length(observations))
    else
        length(week_weights) == length(observations) &&
            all(w -> w isa Integer && !(w isa Bool) && w >= 0, week_weights) ||
            throw(ArgumentError("need one nonnegative integer weight per observation"))
        week_weights
    end
    total = 0.0
    for (observation, model, weight) in zip(observations, models, weights)
        iszero(weight) && continue
        value = observation_loglikelihood(observation, model; kwargs...)
        ismissing(value) || (total += weight * value)
    end
    return total
end
