# Link daily renewal infections to weekly surveillance likelihoods.

"""
    delayed_infections(trajectory, delay::DiscreteDelay)

Daily convolution `o_t = sum_l d_l i_{t-l}` of infections with an
infection-to-observation delay, for model days `1, ..., D`. The trajectory's
prehistory must cover the longest delay.
"""
function delayed_infections(trajectory::RenewalTrajectory, delay::DiscreteDelay)
    P = trajectory.prehistory_days
    max_lag(delay) <= P ||
        throw(ArgumentError("the trajectory prehistory must cover the longest observation delay"))
    history = trajectory.infection_history
    days = length(trajectory.force)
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

"""
    total_loglikelihood(observations, models; kwargs...)

Sum of [`observation_loglikelihood`](@ref) over paired observations and
likelihood models, skipping weeks without an observed response. Keyword
arguments (e.g. `coverage_adjustment` for Japan) are passed through. Returns
zero when no week is observed.
"""
function total_loglikelihood(observations::AbstractVector, models::AbstractVector; kwargs...)
    length(observations) == length(models) ||
        throw(ArgumentError("need one likelihood model per observation"))
    total = 0.0
    for (observation, model) in zip(observations, models)
        value = observation_loglikelihood(observation, model; kwargs...)
        ismissing(value) || (total += value)
    end
    return total
end
