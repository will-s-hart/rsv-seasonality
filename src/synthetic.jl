# Exact samplers for synthetic surveillance responses. They take any random
# number generator accepted by `rand(rng)` and avoid external dependencies.

# Marsaglia and Tsang (2000) for shape >= 1, boosted for shape < 1.
function _rand_gamma(rng, shape::Float64)
    (isfinite(shape) && shape >= 0) || throw(ArgumentError("gamma shape must be finite and nonnegative"))
    if shape < 1
        return _rand_gamma(rng, shape + 1) * rand(rng)^(1 / shape)
    end
    d = shape - 1 / 3
    c = 1 / (3sqrt(d))
    while true
        x = randn(rng)
        v = (1 + c * x)^3
        v <= 0 && continue
        u = rand(rng)
        log(u) < x^2 / 2 + d - d * v + d * log(v) && return d * v
    end
end

# Sequential inversion on chunks of mean at most 32, so exp(-mean) never underflows.
function _rand_poisson(rng, mean::Float64)
    0 <= mean <= 1e6 || throw(ArgumentError("Poisson sampling requires a mean between 0 and 1e6"))
    mean == 0 && return 0
    count = 0
    remaining = mean
    while remaining > 0
        chunk = min(remaining, 32.0)
        remaining -= chunk
        u = rand(rng)
        k = 0
        probability = exp(-chunk)
        cumulative = probability
        while u > cumulative
            k += 1
            probability *= chunk / k
            cumulative += probability
            # Guard against the floating-point tail stalling the search.
            probability == 0 && break
        end
        count += k
    end
    return count
end

# Count successes through geometric waiting times; work is proportional to
# n * min(p, 1 - p).
function _rand_binomial(rng, trials::Int, p::Float64)
    p <= 0 && return 0
    p >= 1 && return trials
    p > 0.5 && return trials - _rand_binomial(rng, trials, 1 - p)
    log_failure = log1p(-p)
    successes = 0
    position = 0
    while true
        # Compare in floating point: the waiting time can exceed typemax(Int).
        gap = floor(log(rand(rng)) / log_failure) + 1
        gap > trials - position && return successes
        position += Int(gap)
        successes += 1
    end
end

"""
    sample_poisson(rng, mean)

Draw a Poisson count with `mean` between 0 and 1e6. Inversion work
is proportional to the mean.
"""
function sample_poisson(rng, mean::Real)
    _nonnegative_mean(mean)
    return _rand_poisson(rng, Float64(mean))
end

"""
    sample_reports(rng, model::NB2)

Draw a reported count from `NB2(mu, phi)` as a gamma-Poisson mixture.
The Poisson component uses the same mean limit as [`sample_poisson`](@ref).
"""
function sample_reports(rng, model::NB2)
    mu, phi = Float64(model.mu), Float64(model.phi)
    mu == 0 && return 0
    return _rand_poisson(rng, (_rand_gamma(rng, phi) / phi) * mu)
end

"""
    sample_positives(rng, tests, model)

Draw positives among `tests` reported tests from `BinomialPositivity` or
`BetaBinomialPositivity`.
"""
function sample_positives(rng, tests::Integer, model::BinomialPositivity)
    n = _count(tests)
    return _rand_binomial(rng, n, Float64(model.p))
end

function sample_positives(rng, tests::Integer, model::BetaBinomialPositivity)
    n = _count(tests)
    p, concentration = Float64(model.p), Float64(model.concentration)
    (p == 0 || p == 1) && return _rand_binomial(rng, n, p)
    a = _rand_gamma(rng, p * concentration)
    b = _rand_gamma(rng, (1 - p) * concentration)
    # Both draws can underflow for tiny shapes, where the beta is nearly Bernoulli(p).
    a + b == 0 && return _rand_binomial(rng, n, rand(rng) < p ? 1.0 : 0.0)
    b == 0 && return n
    return _rand_binomial(rng, n, conditional_test_positivity(a, b))
end

function _draw_surveillance_week(rng, signal, sites::SentinelSites, dispersion)
    n = sites.network_sites
    if ismissing(n)
        return (; expected_count=missing, model=missing, observation=JapanObservation(missing, sites))
    end
    model = NB2(n * signal, dispersion)
    observation = JapanObservation(sample_reports(rng, model), sites)
    return (; expected_count=model.mu, model, observation)
end

function _draw_surveillance_week(rng, signal, tests::ReportedTests, dispersion)
    n = tests.tests
    if ismissing(n) || iszero(n)
        return (; expected_count=n, model=missing, observation=USObservation(PCR, n, tests))
    end
    model = BetaBinomialPositivity(conditional_test_positivity(signal, n), dispersion)
    observation = USObservation(PCR, sample_positives(rng, n, model), tests)
    return (; expected_count=n * model.p, model, observation)
end

"""
    RSVSeasonality.simulate_weekly_surveillance(rng, trajectory, weeks, exposure;
                                               delay, reporting_rate, dispersion)

Draw synthetic surveillance responses for one location from a supplied daily
renewal trajectory. Provide one seven-day model-day range and one exposure
per week. The weeks are in the location's native surveillance calendar.
The caller supplies and owns the random number generator.

`delay` is the infection-to-observation delay. Multiply delayed infections by
`reporting_rate` on the observation day before summing over each week. The
rate is a finite nonnegative scalar or one value per model day.

- Japan takes a vector of `SentinelSites`. Multiply the weekly reporting
  signal by the number of sites and draw from NB2 with shape `dispersion`.
  An unavailable site count gives a missing mean and response. A known
  network size is positive. The reporting-status field is retained, and
  the supplied rate accounts for any change in reporting.
- US takes a vector of PCR `ReportedTests`. With weekly signal `A` and
  reported tests `n > 0`, draw PCR positives among `n` tests from the
  beta-binomial with probability `A / (A + n)` and concentration `dispersion`.
  Absent test counts give missing positives and mean. A zero-test week has
  zero positives and expected positives. Both cases omit the probability.

Each row returns delayed infections before reporting, the reporting signal
before the exposure link, the expected count, the observation model (where
available) and the observation with its supplied exposure. Weeks without
exposure use no random draw. Japan draws inherit the NB2 sampler's Poisson
mean limit.
"""
function simulate_weekly_surveillance(rng, trajectory::RenewalTrajectory,
                                      weeks::AbstractVector{<:AbstractUnitRange{<:Integer}},
                                      exposure::Union{AbstractVector{SentinelSites},
                                                      AbstractVector{ReportedTests}};
                                      delay::DiscreteDelay, reporting_rate, dispersion::Real)
    length(weeks) == length(exposure) ||
        throw(ArgumentError("supply one exposure per observation week"))
    allunique(weeks) || throw(ArgumentError("observation weeks must be distinct"))
    all(week -> length(week) == 7, weeks) ||
        throw(ArgumentError("an observation week needs seven model days"))
    if exposure isa AbstractVector{ReportedTests}
        all(tests -> tests.method == PCR, exposure) ||
            throw(ArgumentError("the US stream requires PCR test counts"))
    end
    _positive_dispersion(dispersion)

    delayed = delayed_infections(trajectory, delay)
    weekly_delayed = weekly_totals(delayed, weeks)
    signal = weekly_totals(delayed, weeks; ascertainment=reporting_rate)
    return map(exposure, weekly_delayed, signal) do denominator, total, mean_signal
        return (; delayed_infections=total, reporting_signal=mean_signal,
                _draw_surveillance_week(rng, mean_signal, denominator, dispersion)...)
    end
end

include("synthetic_transmission.jl")
