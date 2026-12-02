# Daily demographic inputs for the renewal model from annual population
# estimates and births over calendar periods. Dates are handled by the caller
# as model-day indices, so the package keeps no calendar dependency.

"""
    interpolate_population(reference_days, reference_population, days;
                           before=:flat, after=:flat)

Resident population at the start of model days `1, ..., days + 1`, linear
between annual estimates. `reference_days` are strictly increasing model-day
indices of the estimates' reference dates (October 1 for the Japan panel,
July 1 for the US panels), which may fall outside the simulated span.

Outside the reference span, `:flat` holds the nearest estimate and `:linear`
extends the nearest segment (which must stay positive). Population before the
first audited estimate, such as a burn-in period, is a modelling assumption;
compare both options when it matters.
"""
function interpolate_population(reference_days::AbstractVector{<:Integer},
                                reference_population::AbstractVector{<:Real}, days::Integer;
                                before::Symbol=:flat, after::Symbol=:flat)
    n = length(reference_days)
    n == length(reference_population) ||
        throw(ArgumentError("need one population value per reference day"))
    n >= 1 || throw(ArgumentError("need at least one population estimate"))
    days >= 1 || throw(ArgumentError("need at least one model day"))
    all(>(0), diff(reference_days)) ||
        throw(ArgumentError("reference days must be strictly increasing"))
    for value in reference_population
        (value isa Bool || !isfinite(value) || value <= 0) &&
            throw(ArgumentError("population estimates must be finite and positive"))
    end
    for mode in (before, after)
        mode in (:flat, :linear) || throw(ArgumentError("extrapolation must be :flat or :linear"))
    end
    if n == 1 && (before == :linear || after == :linear)
        throw(ArgumentError("linear extrapolation needs at least two estimates"))
    end

    T = float(eltype(reference_population))
    population = Vector{T}(undef, days + 1)
    segment_value(k, t) = reference_population[k] +
        (reference_population[k + 1] - reference_population[k]) *
        (t - reference_days[k]) / (reference_days[k + 1] - reference_days[k])
    for t in 1:(days + 1)
        if t <= first(reference_days)
            population[t] = before == :flat ? reference_population[1] : segment_value(1, t)
        elseif t >= last(reference_days)
            population[t] = after == :flat ? reference_population[end] : segment_value(n - 1, t)
        else
            k = searchsortedlast(reference_days, t)
            population[t] = segment_value(k, t)
        end
    end
    all(>(0), population) ||
        throw(ArgumentError("linear extrapolation reaches a nonpositive population"))
    return population
end

"""
    spread_period_births(periods, period_births, days)

Daily births on model days `1, ..., days` from totals over day ranges such as
calendar months, spread uniformly within each range. The ranges must cover
every model day exactly once, so the daily series preserves every period
total.
"""
function spread_period_births(periods::AbstractVector{<:AbstractUnitRange{<:Integer}},
                              period_births::AbstractVector{<:Real}, days::Integer)
    length(periods) == length(period_births) ||
        throw(ArgumentError("need one birth total per period"))
    days >= 1 || throw(ArgumentError("need at least one model day"))
    T = float(eltype(period_births))
    births = zeros(T, days)
    covered = falses(days)
    for (period, total) in zip(periods, period_births)
        (total isa Bool || !isfinite(total) || total < 0) &&
            throw(ArgumentError("birth totals must be finite and nonnegative"))
        (!isempty(period) && first(period) >= 1 && last(period) <= days) ||
            throw(ArgumentError("each period must be a nonempty range of model days"))
        any(covered[period]) && throw(ArgumentError("birth periods overlap"))
        covered[period] .= true
        births[period] .= total / length(period)
    end
    all(covered) || throw(ArgumentError("birth periods must cover every model day"))
    return births
end

"""
    combine_demography(parts)

Sum the populations and births of component geographies, e.g. the states of
an HHS region.
"""
function combine_demography(parts::AbstractVector{<:Demography})
    isempty(parts) && throw(ArgumentError("need at least one component"))
    days = model_days(first(parts))
    all(part -> model_days(part) == days, parts) ||
        throw(ArgumentError("components must cover the same model days"))
    return Demography(sum(part.population for part in parts), sum(part.births for part in parts))
end
