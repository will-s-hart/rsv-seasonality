# Weekly calendar regression shared by the pilot and regional comparisons.
const CALENDAR_DISPERSION_BOUNDS = (0.05, 1e6)
const CALENDAR_STARTS = 8
const CALENDAR_JITTER = 0.2
const CALENDAR_ITERATIONS = 1000
const CALENDAR_GRADIENT_LIMIT = 1e-4

function calendar_basis(week_start)
    midpoint = week_start + Day(3)
    phase = (dayofyear(midpoint) - 0.5) / daysinyear(midpoint)
    return (1.0, sinpi(2phase), cospi(2phase), sinpi(4phase), cospi(4phase))
end

calendar_intercept(observations::AbstractVector{JapanObservation}) =
    log(sum(obs -> obs.cases, observations) / sum(obs -> obs.sites.network_sites, observations))

function calendar_intercept(observations::AbstractVector{USObservation})
    successes = sum(obs -> obs.positives, observations)
    failures = sum(obs -> obs.denominator.tests - obs.positives, observations)
    return log(successes / failures)
end

function calendar_initial_points(panel, initial_dispersion; starts=CALENDAR_STARTS, seed=SEED)
    starts > 0 || throw(ArgumentError("at least one calendar start is required"))
    first_coefficients = zeros(5length(panel))
    for (i, row) in enumerate(panel)
        first_coefficients[5i - 4] = calendar_intercept(row.observations)
    end
    all(isfinite, first_coefficients) || error("calendar regression needs finite empirical intercepts")
    dispersion = unbound(log(initial_dispersion), log.(CALENDAR_DISPERSION_BOUNDS)...)
    rng = Xoshiro(seed)
    return map(1:starts) do i
        coefficients = i == 1 ? first_coefficients :
                       first_coefficients + CALENDAR_JITTER * randn(rng, length(first_coefficients))
        return [coefficients; dispersion]
    end
end

calendar_mean(obs::JapanObservation, predictor) = exp(predictor + log(obs.sites.network_sites))

function calendar_fit_mass(obs::JapanObservation, predictor, constant, dispersion)
    return training_logmass(obs, calendar_mean(obs, predictor), constant, dispersion, nothing)
end

function calendar_fit_mass(obs::USObservation, predictor, constant, dispersion)
    alpha = dispersion * logistic(predictor)
    beta = dispersion * logistic(-predictor)
    (alpha > 0 && beta > 0) || return oftype(predictor, -Inf)
    return constant + logbeta(alpha + obs.positives, beta + obs.denominator.tests - obs.positives) -
           logbeta(alpha, beta)
end

calendar_logmass(obs::JapanObservation, predictor, dispersion) =
    observation_loglikelihood(obs, NB2(calendar_mean(obs, predictor), dispersion))
calendar_logmass(obs::USObservation, predictor, dispersion) =
    observation_loglikelihood(obs, BetaBinomialPositivity(logistic(predictor), dispersion))

function calendar_coefficients(z)
    return reshape(view(z, firstindex(z):lastindex(z)-1), 5, :)
end

function calendar_location_objective(row, weights, dispersion)
    return -sum(calendar_fit_mass(obs, dot(weights, basis), constant, dispersion)
                for (obs, basis, constant) in zip(row.observations, row.basis, row.constants))
end

function calendar_objective(panel, coefficients, dispersion)
    return sum(calendar_location_objective(row, weights, dispersion)
               for (row, weights) in zip(panel, eachcol(coefficients)))
end

calendar_dispersion(z) = exp(bounded(last(z), log.(CALENDAR_DISPERSION_BOUNDS)...))
calendar_decode(z) = (; coefficients=calendar_coefficients(z), dispersion=calendar_dispersion(z))

struct CalendarObjective{P}
    panel::P
end

function (f::CalendarObjective)(z)
    candidate = calendar_decode(z)
    return calendar_objective(f.panel, candidate.coefficients, candidate.dispersion)
end

# Each location uses five coefficients and the one country dispersion.
# Differentiate only those six values and accumulate the shared derivative.
function optimizer_gradient(f::CalendarObjective, start)
    point = similar(start, 6)
    derivatives = similar(point)
    function gradient!(storage, z)
        storage[end] = zero(eltype(storage))
        for (i, row) in enumerate(f.panel)
            columns = (5i - 4):5i
            point[1:5] .= view(z, columns)
            point[6] = last(z)
            objective(x) = calendar_location_objective(row, view(x, 1:5), calendar_dispersion(x))
            ForwardDiff.gradient!(derivatives, objective, point)
            storage[columns] .= view(derivatives, 1:5)
            storage[end] += last(derivatives)
        end
        return storage
    end
    return gradient!
end

function optimize_calendar_country(panel, initial_dispersion; starts=CALENDAR_STARTS, seed=SEED,
                                   iterations=CALENDAR_ITERATIONS, newton=true)
    initial = calendar_initial_points(panel, initial_dispersion; starts, seed)
    f = CalendarObjective(panel)
    fit, runs = fit_model(f, calendar_decode, initial; iterations, newton)

    # Also check the gradient before bounding the log dispersion.
    unbounded(z) = calendar_objective(panel, calendar_coefficients(z), exp(z[end]))
    natural_z = [vec(fit.coefficients); log(fit.dispersion)]
    natural_gradient = ForwardDiff.gradient(unbounded, natural_z)
    return (; fit, runs, natural_gradient)
end
