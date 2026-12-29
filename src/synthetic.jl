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

include("synthetic_transmission.jl")
