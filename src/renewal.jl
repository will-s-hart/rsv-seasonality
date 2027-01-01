# Daily renewal dynamics with susceptible, infected and recovered bookkeeping.
#
# All numerical routines are generic in the element type so that dual numbers
# from forward-mode automatic differentiation (and BigFloat) pass through. They
# fill preallocated arrays, which suits forward-mode and Enzyme-style AD; a
# reverse-mode AD that forbids mutation would need a custom rule.

"""
    DiscreteDelay(mass; first_lag=0)

Probability mass over whole-day lags `first_lag, first_lag + 1, ...`, with
`mass[k]` the probability of lag `first_lag + k - 1`. Masses must be finite,
nonnegative and sum to one within `1e-8`; they are renormalized exactly.

Use `first_lag = 1` for a generation interval or an infection-to-recovery
time, and `first_lag = 0` for an infection-to-report delay that can fall on
the day of infection.
"""
struct DiscreteDelay{T<:Real}
    first_lag::Int
    mass::Vector{T}

    function DiscreteDelay(mass::AbstractVector{<:Real}; first_lag::Integer=0)
        first_lag >= 0 || throw(ArgumentError("the first lag must be nonnegative"))
        isempty(mass) && throw(ArgumentError("a delay needs at least one lag"))
        for m in mass
            if m isa Bool || !isfinite(m) || m < 0
                throw(ArgumentError("delay masses must be finite and nonnegative"))
            end
        end
        total = sum(mass)
        abs(total - 1) <= 1e-8 ||
            throw(ArgumentError("delay masses must sum to one, got $(total)"))
        values = collect(float.(mass) ./ total)
        return new{eltype(values)}(Int(first_lag), values)
    end
end

"""
    max_lag(delay::DiscreteDelay)

Largest lag with stored mass.
"""
max_lag(delay::DiscreteDelay) = delay.first_lag + length(delay.mass) - 1

_last_positive_lag(delay::DiscreteDelay) = delay.first_lag + findlast(>(0), delay.mass) - 1

"""
    delay_mass(delay::DiscreteDelay, lag)

Probability of `lag` days, zero outside the stored support.
"""
function delay_mass(delay::DiscreteDelay, lag::Integer)
    k = lag - delay.first_lag + 1
    return 1 <= k <= length(delay.mass) ? delay.mass[k] : zero(eltype(delay.mass))
end

"""
    mean_delay(delay::DiscreteDelay)

Mean lag in days.
"""
mean_delay(delay::DiscreteDelay) =
    sum((delay.first_lag + k - 1) * m for (k, m) in enumerate(delay.mass))

# P(L >= a) for a = 1, ..., max_lag(delay); entry a is the survival at lag a.
function _survival(delay::DiscreteDelay)
    n = max_lag(delay)
    survival = Vector{eltype(delay.mass)}(undef, n)
    tail = zero(eltype(delay.mass))
    for a in n:-1:1
        tail += delay_mass(delay, a)
        survival[a] = tail
    end
    return survival
end

"""
    discretize_delay(cdf, max_lag; first_lag=0, max_truncated=1e-3)

Discretize a nonnegative continuous delay with distribution function `cdf`.
A continuous delay `x` maps to lag `first_lag + floor(x)`, so lag
`first_lag + k - 1` receives `cdf(k) - cdf(k - 1)` (the first lag receives
`cdf(1)`). Mass beyond `max_lag` is dropped and the rest renormalized; an
`ArgumentError` is raised if the dropped mass exceeds `max_truncated`.
"""
function discretize_delay(cdf, max_lag::Integer; first_lag::Integer=0, max_truncated::Real=1e-3)
    0 <= first_lag <= max_lag || throw(ArgumentError("need 0 <= first_lag <= max_lag"))
    n = max_lag - first_lag + 1
    edges = [cdf(k) for k in 1:n]
    previous = zero(eltype(edges))
    for value in edges
        (isfinite(value) && previous <= value <= 1) ||
            throw(ArgumentError("cdf values must be finite, nondecreasing and at most one"))
        previous = value
    end
    truncated = 1 - edges[end]
    truncated <= max_truncated ||
        throw(ArgumentError("delay mass beyond max_lag is $(truncated); increase max_lag"))
    mass = similar(edges)
    mass[1] = edges[1]
    for k in 2:n
        mass[k] = edges[k] - edges[k - 1]
    end
    return DiscreteDelay(mass ./ edges[end]; first_lag=first_lag)
end

"""
Map from the force of infection to new infections. See [`HazardIncidence`](@ref)
and [`LinearIncidence`](@ref).
"""
abstract type IncidenceLink end

"""
    HazardIncidence()

New infections `S * (1 - exp(-R * Lambda / N))`. Never exceeds the susceptible
pool and is smooth in all arguments. The default link.
"""
struct HazardIncidence <: IncidenceLink end

"""
    LinearIncidence()

New infections `min(S, S * R * Lambda / N)`, the linear renewal approximation
`E[i] = (S / N) R Lambda`, capped at the susceptible pool.
"""
struct LinearIncidence <: IncidenceLink end

_new_infections(::HazardIncidence, susceptible, population, reproduction, force) =
    susceptible * -expm1(-reproduction * force / population)
_new_infections(::LinearIncidence, susceptible, population, reproduction, force) =
    min(susceptible, susceptible * reproduction * force / population)

"""
    RenewalModel(generation, recovery; incidence=HazardIncidence())

Daily renewal dynamics with a generation interval and an infection-to-recovery
time, both `DiscreteDelay`s starting at lag one or later. Recovery here means
leaving the infected pool for the immune (recovered) pool. Infectiousness can
only occur while infected, so every lag with generation-interval mass must
have positive probability of not yet having recovered.
"""
struct RenewalModel{G<:DiscreteDelay, H<:DiscreteDelay, L<:IncidenceLink}
    generation::G
    recovery::H
    incidence::L

    function RenewalModel(generation::DiscreteDelay, recovery::DiscreteDelay;
                          incidence::IncidenceLink=HazardIncidence())
        generation.first_lag >= 1 ||
            throw(ArgumentError("the generation interval must start at lag one or later"))
        recovery.first_lag >= 1 ||
            throw(ArgumentError("recovery must occur at lag one or later"))
        survival = _survival(recovery)
        for k in eachindex(generation.mass)
            lag = generation.first_lag + k - 1
            if generation.mass[k] > 0 && (lag > length(survival) || !(survival[lag] > 0))
                throw(ArgumentError("generation-interval mass at lag $(lag) falls after recovery"))
            end
        end
        return new{typeof(generation), typeof(recovery), typeof(incidence)}(
            generation, recovery, incidence)
    end
end

"""
    Demography(population, births)

Resident population at the start of model days `1, ..., D + 1` and births on
days `1, ..., D`. Births enter the susceptible pool. The remaining change,
`population[t] + births[t] - population[t + 1]`, is the day's net exit (deaths
plus net emigration; negative for net immigration). Net exits are taken from
the susceptible and recovered pools in proportion to their sizes; the small
infected pool is exempt, so the compartments sum exactly to the population.
"""
struct Demography{T<:Real}
    population::Vector{T}
    births::Vector{T}

    function Demography(population::AbstractVector{<:Real}, births::AbstractVector{<:Real})
        length(population) == length(births) + 1 ||
            throw(ArgumentError("population needs one more entry (day starts) than births"))
        isempty(births) && throw(ArgumentError("demography must cover at least one day"))
        for n in population
            (n isa Bool || !isfinite(n) || n <= 0) &&
                throw(ArgumentError("population must be finite and positive"))
        end
        for b in births
            (b isa Bool || !isfinite(b) || b < 0) &&
                throw(ArgumentError("births must be finite and nonnegative"))
        end
        T = float(promote_type(eltype(population), eltype(births)))
        return new{T}(collect(T, population), collect(T, births))
    end
end

"""
    constant_demography(population, days; births_per_day=0)

Constant resident population with births balanced by equal exits each day.
"""
constant_demography(population::Real, days::Integer; births_per_day::Real=0) =
    Demography(fill(population, days + 1), fill(births_per_day, days))

"""
    model_days(demography::Demography)

Number of simulated days.
"""
model_days(demography::Demography) = length(demography.births)

"""
    InitialState(susceptible, prehistory)

Susceptible count at the start of day 1 and daily infections on days
`1 - P, ..., 0` (oldest first). The prehistory must cover all positive-probability
generation lags and all stored recovery lags. The initial infected pool
follows from the prehistory and the recovery time; the recovered pool is the
remainder of the day-1 population.
"""
struct InitialState{T<:Real}
    susceptible::T
    prehistory::Vector{T}

    function InitialState(susceptible::Real, prehistory::AbstractVector{<:Real})
        (susceptible isa Bool || !isfinite(susceptible) || susceptible < 0) &&
            throw(ArgumentError("initial susceptibles must be finite and nonnegative"))
        for i in prehistory
            (i isa Bool || !isfinite(i) || i < 0) &&
                throw(ArgumentError("prehistory infections must be finite and nonnegative"))
        end
        T = float(promote_type(typeof(susceptible), eltype(prehistory)))
        return new{T}(T(susceptible), collect(T, prehistory))
    end
end

"""
    RenewalTrajectory

Output of [`simulate_renewal`](@ref) for `D` model days and `P` prehistory days.

- `infection_history`: daily infections on days `1 - P, ..., D`
  (see [`daily_infections`](@ref) for days `1, ..., D`)
- `force`: force of infection `Lambda_t`, including importation, for days `1, ..., D`
- `susceptible`, `infected`, `recovered`: pools at the start of days `1, ..., D + 1`
- `recoveries`: daily moves from the infected to the recovered pool
"""
struct RenewalTrajectory{T<:Real}
    prehistory_days::Int
    infection_history::Vector{T}
    force::Vector{T}
    susceptible::Vector{T}
    infected::Vector{T}
    recovered::Vector{T}
    recoveries::Vector{T}
end

"""
    daily_infections(trajectory::RenewalTrajectory)

Infections on model days `1, ..., D`.
"""
daily_infections(trajectory::RenewalTrajectory) =
    trajectory.infection_history[(trajectory.prehistory_days + 1):end]

_daily_value(value::Real, t) = value
_daily_value(values::AbstractVector, t) = values[t]

function _renewal_pressure(generation, history, day, imported)
    pressure = convert(eltype(history), imported)
    # Any stored lags beyond the available prehistory have zero probability.
    last_index = min(length(generation.mass), day - generation.first_lag)
    for k in 1:last_index
        lag = generation.first_lag + k - 1
        pressure += generation.mass[k] * history[day - lag]
    end
    return pressure
end

function _check_daily_input(value::Real, days, name)
    (value isa Bool || !isfinite(value) || value < 0) &&
        throw(ArgumentError("$(name) must be finite and nonnegative"))
    return nothing
end

function _check_daily_input(values::AbstractVector{<:Real}, days, name)
    length(values) == days || throw(ArgumentError("$(name) needs one entry per model day"))
    for value in values
        _check_daily_input(value, days, name)
    end
    return nothing
end

"""
    simulate_renewal(model, log_reproduction, demography, initial;
                     waning=0, importation=0, reject_excess_exits=false)

Simulate daily infections for `D = model_days(demography)` days. On day `t`:

1. force of infection `Lambda_t = sum_a g_a i_{t-a} + eta_t`, with `eta`
   the `importation` pressure in incidence-equivalent units (scalar or vector);
2. reproduction potential `R_t = exp(log_reproduction[t])` in a fully
   susceptible population, and new infections from the incidence link;
3. recoveries `sum_a h_a i_{t-a}` from the recovery time `h`, and waning
   of a fraction `waning` (a daily probability in `[0, 1)`) of the recovered pool;
4. net demographic exits from the susceptible and recovered pools, then
   births into the susceptible pool (see [`Demography`](@ref)).

`log_reproduction` carries every transmission modifier, e.g.
`alpha_r + f(climate) + gamma' z`. Returns a [`RenewalTrajectory`](@ref).
With `reject_excess_exits=true`, return `nothing` if the trial trajectory
leaves too few susceptible and recovered people for the demographic exits.
All other input and model errors still throw.
"""
function simulate_renewal(model::RenewalModel, log_reproduction::AbstractVector{<:Real},
                          demography::Demography, initial::InitialState;
                          waning::Real=0, importation=0, reject_excess_exits::Bool=false)
    days = model_days(demography)
    length(log_reproduction) == days ||
        throw(ArgumentError("log_reproduction needs one entry per model day"))
    all(isfinite, log_reproduction) ||
        throw(ArgumentError("log_reproduction must be finite"))
    (waning isa Bool || !isfinite(waning) || !(0 <= waning < 1)) &&
        throw(ArgumentError("waning must be a daily probability in [0, 1)"))
    _check_daily_input(importation, days, "importation")

    generation, recovery = model.generation, model.recovery
    P = length(initial.prehistory)
    P >= max(_last_positive_lag(generation), max_lag(recovery)) ||
        throw(ArgumentError("prehistory must cover positive-probability generation lags and all stored recovery lags"))

    T = float(promote_type(eltype(log_reproduction), eltype(demography.population),
                           typeof(waning), eltype(importation), eltype(initial.prehistory),
                           eltype(generation.mass), eltype(recovery.mass)))
    population, births = demography.population, demography.births

    history = Vector{T}(undef, P + days)
    history[1:P] .= initial.prehistory
    force = Vector{T}(undef, days)
    recoveries = Vector{T}(undef, days)
    susceptible = Vector{T}(undef, days + 1)
    infected = Vector{T}(undef, days + 1)
    recovered = Vector{T}(undef, days + 1)

    survival = _survival(recovery)
    infected[1] = sum(survival[a] * history[P + 1 - a] for a in eachindex(survival))
    susceptible[1] = initial.susceptible
    remainder = population[1] - susceptible[1] - infected[1]
    if remainder < 0
        remainder >= -sqrt(eps(Float64)) * population[1] ||
            throw(ArgumentError("initial susceptibles and infected exceed the day-1 population"))
        remainder = zero(remainder)
    end
    recovered[1] = remainder

    for t in 1:days
        pressure = _renewal_pressure(generation, history, P + t, _daily_value(importation, t))
        recovering = zero(T)
        for (k, h) in enumerate(recovery.mass)
            recovering += h * history[P + t - (recovery.first_lag + k - 1)]
        end

        reproduction = exp(log_reproduction[t])
        isfinite(reproduction) ||
            throw(ArgumentError("reproduction on day $(t) must be finite"))
        new_infections = _new_infections(model.incidence, susceptible[t], population[t],
                                         reproduction, pressure)
        waned = waning * recovered[t]
        susceptible_after = susceptible[t] - new_infections + waned
        recovered_after = recovered[t] + recovering - waned

        pool = susceptible_after + recovered_after
        net_exits = population[t] + births[t] - population[t + 1]
        if !(net_exits <= pool)
            reject_excess_exits && return nothing
            throw(ArgumentError("net exits on day $(t) exceed the susceptible and recovered pools"))
        end
        remaining_fraction = iszero(pool) ? one(pool) : 1 - net_exits / pool
        # With no residents in either pool, net immigrants enter susceptible.
        susceptible_arrivals = iszero(pool) ? births[t] - net_exits : births[t]

        history[P + t] = new_infections
        force[t] = pressure
        recoveries[t] = recovering
        susceptible[t + 1] = susceptible_after * remaining_fraction + susceptible_arrivals
        recovered[t + 1] = recovered_after * remaining_fraction
        infected[t + 1] = infected[t] + new_infections - recovering
    end

    return RenewalTrajectory{T}(P, history, force, susceptible, infected, recovered, recoveries)
end

"""
    population_balance_error(trajectory, demography)

Largest relative discrepancy between the summed pools and the resident
population over all day starts.
"""
function population_balance_error(trajectory::RenewalTrajectory, demography::Demography)
    total = trajectory.susceptible .+ trajectory.infected .+ trajectory.recovered
    return maximum(abs.(total .- demography.population) ./ demography.population)
end

"""
    euler_lotka_growth_rate(generation, reproduction)

Daily exponential growth rate `r` solving `reproduction * sum_a g_a exp(-r a) = 1`
for a fully susceptible population under the linear link.
"""
function euler_lotka_growth_rate(generation::DiscreteDelay, reproduction::Real)
    (isfinite(reproduction) && reproduction > 0) ||
        throw(ArgumentError("reproduction must be finite and positive"))
    generation.first_lag >= 1 ||
        throw(ArgumentError("generation delays must start at lag one or later"))
    log_reproduction = log(reproduction)
    iszero(log_reproduction) && return zero(log_reproduction)
    last_lag = _last_positive_lag(generation)
    function excess(r)
        pivot = r < 0 ? last_lag : generation.first_lag
        scaled = sum(m * exp(-r * (generation.first_lag + k - 1 - pivot))
                     for (k, m) in enumerate(generation.mass) if !iszero(m))
        return log_reproduction - r * pivot + log(scaled)
    end
    # Every positive generation lag is at least first_lag.
    bound = log_reproduction / generation.first_lag
    lower, upper = minmax(zero(bound), bound)
    for _ in 1:200
        middle = (lower + upper) / 2
        excess(middle) > 0 ? (lower = middle) : (upper = middle)
        upper - lower <= 4eps(max(abs(lower), abs(upper), 1.0)) && break
    end
    return (lower + upper) / 2
end
