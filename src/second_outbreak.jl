"""
    RSVSeasonality.remove_hot_humid_rise(log_effect, temperature, humidity; reference)
    RSVSeasonality.remove_hot_humid_rise(log_effect, temperature, humidity, state_population; reference)

Cap the fitted log climate effect at `reference.log_effect` on days when both
temperature and specific humidity reach `reference.temperature` and
`reference.humidity`. The reference is an intermediate pair supported by the
weather data, and its fitted effect uses the original training centring. An
unavailable reference (`missing`) gives `missing`.

Pass daily vectors for a prefecture. For an HHS region, pass state-by-day
matrices using the same reference for its contributing states. Cap before
taking the daily population-weighted mean of the state log climate effects.
"""
function remove_hot_humid_rise(log_effect::AbstractVector{<:Real},
                               temperature::AbstractVector{<:Real},
                               humidity::AbstractVector{<:Real}; reference)
    return _cap_hot_humid(log_effect, temperature, humidity, reference)
end

function remove_hot_humid_rise(log_effect::AbstractMatrix{<:Real},
                               temperature::AbstractMatrix{<:Real},
                               humidity::AbstractMatrix{<:Real},
                               state_population::AbstractMatrix{<:Real}; reference)
    size(state_population) == size(log_effect) && size(state_population, 1) > 0 &&
        all(n -> isfinite(n) && n > 0, state_population) ||
        throw(ArgumentError("state populations must be positive and match the state-by-day effects"))
    capped = _cap_hot_humid(log_effect, temperature, humidity, reference)
    ismissing(capped) && return missing
    return vec(sum(capped .* state_population; dims=1) ./ sum(state_population; dims=1))
end

function _cap_hot_humid(effect, temperature, humidity, reference)
    axes(effect) == axes(temperature) == axes(humidity) ||
        throw(ArgumentError("climate effects, temperatures and humidities must cover the same days and places"))
    ismissing(reference) && return missing
    all(isfinite, effect) && all(isfinite, temperature) && all(isfinite, humidity) &&
        all(isfinite, (reference.temperature, reference.humidity, reference.log_effect)) ||
        throw(ArgumentError("climate effects, weather and the intermediate reference must be finite"))
    return map(effect, temperature, humidity) do f, t, q
        f, ceiling = promote(f, reference.log_effect)
        if t >= reference.temperature && q >= reference.humidity
            return min(f, ceiling)
        end
        return f
    end
end

function _scenario_output(log_reproduction, susceptible_fraction, history, P, delay, ascertainment)
    daily = _delayed_infections(history, P, delay)
    daily_reports = [_daily_value(ascertainment, t) * daily[t] for t in eachindex(daily)]
    effective_reproduction = susceptible_fraction .* exp.(log_reproduction)
    return (; log_reproduction, susceptible_fraction, effective_reproduction,
            daily_infections=history[(P + 1):end], daily_reports)
end

function _fixed_susceptibility_history!(history, model, log_reproduction, adjustment, population,
                                        fraction, importation, P, days)
    for t in 1:days
        pressure = _renewal_pressure(model.generation, history, P + t, _daily_value(importation, t))
        reproduction = exp(log_reproduction[t] + adjustment)
        isfinite(reproduction) || return false
        history[P + t] = _new_infections(model.incidence, fraction * population[t],
                                         population[t], reproduction, pressure)
        isfinite(history[P + t]) || return false
    end
    return true
end

function _fixed_susceptibility_adjustment(relative_change, original)
    iszero(relative_change(original)) && return original

    # More transmission cannot reduce future incidence with a prescribed susceptible pool.
    # These bounds multiply the original baseline by exp(-10) and exp(10).
    lower, upper = oftype(original, -10), oftype(original, 10)
    lower_change = relative_change(lower)
    iszero(lower_change) && return lower
    upper_change = relative_change(upper)
    iszero(upper_change) && return upper
    lower_change < 0 < upper_change || return missing
    for _ in 1:100
        middle = (lower + upper) / 2
        if !(lower < middle < upper)
            # The root lies between neighbouring values at the working precision.
            return abs(lower_change) <= abs(upper_change) ? lower : upper
        end
        change = relative_change(middle)
        isnan(change) && return missing
        abs(change) <= 1e-8 && return middle
        if change < 0
            lower, lower_change = middle, change
        else
            upper, upper_change = middle, change
        end
    end
    return missing
end

function _balance_fixed_susceptibility(model, log_reproduction, population, fraction, importation,
                                       prehistory, calibration_days, generation_lag)
    P = length(prehistory)
    days = length(log_reproduction)
    T = float(promote_type(eltype(log_reproduction), eltype(population), typeof(fraction),
                           eltype(importation), eltype(prehistory), eltype(model.generation.mass)))
    history = Vector{T}(undef, P + days)
    history[1:P] .= prehistory
    opening = sum(@view history[(P - generation_lag + 1):P])
    fraction > 0 && isfinite(opening) && opening > 0 || return missing
    closing = (P + calibration_days - generation_lag + 1):(P + calibration_days)
    function relative_change(adjustment)
        _fixed_susceptibility_history!(history, model, log_reproduction, adjustment,
                                       population, fraction, importation, P, calibration_days) ||
            return NaN
        return (sum(@view history[closing]) - opening) / opening
    end

    adjustment = _fixed_susceptibility_adjustment(relative_change, zero(fraction))
    ismissing(adjustment) && return missing
    _fixed_susceptibility_history!(history, model, log_reproduction, adjustment,
                                   population, fraction, importation, P, days) || return missing
    return (; adjustment, history)
end

"""
    RSVSeasonality.second_outbreak_scenarios(model, demography, initial, delay;
                              log_baseline, climate, monotonic_climate, capped_climate,
                              calibration_days, waning=0, importation=0, ascertainment=1)

Return daily trajectories for the fitted model and four changes. Supply the
fitted log baseline (scalar or daily vector) and daily log climate effects.
Centre the fitted and monotonic effects on the same training weather with the
same weights, each by its own training mean. The capped effect retains the
original centre from the fitted model and can be `missing` when the intermediate
reference is unsupported. Keep the fitted local baseline, opening state,
waning, importation, demography, and ascertainment for each climate change.
The monotonic comparison uses only the monotonic fit's climate effect and
can be `missing` when that fit is unavailable.

For fixed susceptibility, hold the susceptible proportion at its fitted daily
mean over days `1:calibration_days`. Use a whole number of seasonal years so
the endpoints are in the same phase of the seasonal cycle. Adjust the fitted
log baseline by one constant so mean infection incidence over the last
generation-history window of the period equals the mean over the same number
of prehistory days. Each window spans the last generation lag with positive
probability. This balances net growth over the calibration period. The
opening incidence must be positive and the search must find a solution with
a log adjustment in the closed interval [−10, 10]. Otherwise the
fixed-susceptibility result is `missing`. Use the original baseline when it
balances incidence exactly. Then check for exact equality at the lower and
upper bounds, in that order. Otherwise, bisect until the relative discrepancy
is at most 1e-8 or the root lies between neighbouring values at the working
precision, using the value with the smaller discrepancy in the latter case.
The calibration is for forward simulation. Differentiation through the
baseline adjustment is unsupported.

Each trajectory gives daily log reproduction potential, susceptible
proportion, their effective reproduction number (the potential multiplied by
the susceptible proportion), daily infections, and expected daily reports.
Use the fitted infection-to-observation delay and retain the scalar or daily
reporting multiplier `ascertainment`. The only compartment output of the
fixed-susceptibility trajectory is the prescribed susceptible proportion.
"""
function second_outbreak_scenarios(model::RenewalModel, demography::Demography,
                                   initial::InitialState, delay::DiscreteDelay;
                                   log_baseline, climate, monotonic_climate, capped_climate,
                                   calibration_days::Integer, waning::Real=0, importation=0,
                                   ascertainment=1)
    days = model_days(demography)
    generation_lag = _last_positive_lag(model.generation)
    generation_lag <= calibration_days <= days && !(calibration_days isa Bool) ||
        throw(ArgumentError("the calibration period must cover the positive-probability generation lags and lie within the simulation"))
    if log_baseline isa AbstractVector
        length(log_baseline) == days ||
            throw(ArgumentError("the log baseline needs one entry per model day"))
    end
    _check_daily_input(ascertainment, days, "ascertainment")

    run_climate(effect) = _second_outbreak_climate(model, demography, initial, delay,
        log_baseline, effect; waning, importation, ascertainment)

    fitted = run_climate(climate)
    no_climate = run_climate(zero.(climate))
    monotonic = ismissing(monotonic_climate) ? missing : run_climate(monotonic_climate)
    capped = ismissing(capped_climate) ? missing : run_climate(capped_climate)
    fixed_susceptibility = _second_outbreak_fixed(model, demography, initial, delay,
        fitted, calibration_days; importation, ascertainment)
    return (; fitted, no_climate, monotonic, capped, fixed_susceptibility)
end

function _second_outbreak_climate(model, demography, initial, delay, log_baseline, effect;
                                  waning, importation, ascertainment)
    days = model_days(demography)
    effect isa AbstractVector{<:Real} && length(effect) == days ||
        throw(ArgumentError("climate effects need one entry per model day"))
    log_reproduction = log_baseline .+ effect
    trajectory = simulate_renewal(model, log_reproduction, demography, initial; waning, importation)
    fraction = trajectory.susceptible[1:days] ./ view(demography.population, 1:days)
    return _scenario_output(log_reproduction, fraction, trajectory.infection_history,
                            trajectory.prehistory_days, delay, ascertainment)
end

function _second_outbreak_fixed(model, demography, initial, delay, fitted, calibration_days;
                                importation, ascertainment)
    generation_lag = _last_positive_lag(model.generation)
    days = model_days(demography)
    population = view(demography.population, 1:days)
    fraction = sum(view(fitted.susceptible_fraction, 1:calibration_days)) / calibration_days
    balanced = _balance_fixed_susceptibility(model, fitted.log_reproduction, population, fraction,
                                             importation, initial.prehistory, calibration_days,
                                             generation_lag)
    ismissing(balanced) && return missing
    run = _scenario_output(fitted.log_reproduction .+ balanced.adjustment, fill(fraction, days),
                           balanced.history, length(initial.prehistory), delay, ascertainment)
    return (; run..., log_baseline_adjustment=balanced.adjustment)
end

"""
    RSVSeasonality.second_outbreak_surveillance(scenarios, weeks, years;
                                                country_code, counter=annual_outbreaks, rule...)

Count and date outbreaks in the expected surveillance from
[`second_outbreak_scenarios`](@ref). For the adopted rule, pass
`counter=seasonal_outbreaks` and `years` derived from the matching reported
series with [`outbreak_years`](@ref).
Supply one calendar of `GeographicWeek` values for all scenarios, with
model-day indices on the same axis as the daily reports and seasonal-year bounds.
The default `counter=annual_outbreaks` reproduces historical comparisons
with the provisional rule and January–December bounds.

For `country_code="JP"`, sum the daily reports on each native Monday–Sunday
week. The fitted reporting scale already gives cases per sentinel, so positive
sentinel counts establish coverage. For `country_code="US"`, sum the expected
RSV-positive test intensity on each native Sunday–Saturday week and use that
week's PCR test count as the background in `conditional_test_positivity`.
Missing or zero exposure makes the week unavailable in every scenario.

Return one row per requested year, with `year` and the five scenario fields.
An available scenario contains an outbreak-count row, including a
missing count when the annual series has gaps or zero for a fully covered year
with no peaks. An unavailable scenario remains `missing`. The full row can be
used as a value for `summarize_paired_outbreak_refits`. For
`summarize_outbreak_refits`, use the annual row of the scenario of interest.
"""
function second_outbreak_surveillance(scenarios::NamedTuple, weeks::AbstractVector{<:GeographicWeek},
                                       years::AbstractVector{<:Pair};
                                       country_code::AbstractString, counter=annual_outbreaks, rule...)
    country_code in ("JP", "US") || throw(ArgumentError("unknown observation stream"))
    Base.require_one_based_indexing(weeks, years)
    starts = first.(getproperty.(weeks, :days))
    settings = counter === annual_outbreaks ? merge(PROVISIONAL_OUTBREAK_RULE, (; rule...)) : rule
    annual = map(scenarios) do scenario
        ismissing(scenario) && return missing
        activity = _second_outbreak_activity(scenario, weeks, country_code)
        return counter(starts, activity, years; settings...)
    end
    return map(eachindex(years)) do i
        rows = map(series -> ismissing(series) ? missing : series[i], annual)
        return (; year=first(years[i]), rows...)
    end
end

function _second_outbreak_activity(scenario, weeks, country_code)
    totals = weekly_totals(scenario.daily_reports, getproperty.(weeks, :days))
    return map(totals, weeks) do total, week
        _geographic_exposed(week) || return missing
        return country_code == "JP" ? total : conditional_test_positivity(total, week.denominator)
    end
end
